import '../../settings/application/app_preferences_provider.dart';

import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:photo_view/photo_view.dart';
import 'package:photo_view/photo_view_gallery.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../../core/images/image_cache_service.dart';
import '../../../core/images/image_cache_service_provider.dart';
import '../../downloads/presentation/artwork_download_actions.dart';
import '../../content_control/application/content_control_providers.dart';
import '../../content_control/presentation/artwork_content_guard.dart';
import '../application/artwork_account_scope.dart';
import '../application/artwork_providers.dart';
import '../domain/artwork_detail.dart';
import '../domain/artwork.dart';
import '../../ugoira/presentation/ugoira_player_page.dart';
import '../domain/artwork_page.dart';
import 'artwork_image_source.dart';
import 'widgets/artwork_login_message.dart';

class ArtworkViewerPage extends ConsumerWidget {
  const ArtworkViewerPage({
    required this.artworkId,
    this.initialPage = 0,
    super.key,
  });

  final String artworkId;
  final int? initialPage;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final start = initialPage;
    if (artworkId.trim().isEmpty || start == null || start < 0) {
      return _ViewerStatus(
        artworkId: artworkId,
        message: context.l10n.artworkViewerPageMessage,
      );
    }
    final scope = ref.watch(artworkAccountScopeProvider);
    final detail = ref.watch(artworkProvider(artworkId));
    return detail.when(
      loading: () => _ViewerStatus(artworkId: artworkId, loading: true),
      error: (error, _) => _ViewerStatus(
        artworkId: artworkId,
        message: context.l10n.artworkDetailPageTitle3,
        requiresLogin: requiresArtworkLogin(error),
        onRetry: () => ref.invalidate(artworkProvider(artworkId)),
      ),
      data: (detail) {
        if (detail.artwork.kind == ArtworkKind.ugoira) {
          return UgoiraPlayerPage(artworkId: artworkId);
        }
        if (ref.watch(artworkContentGateProvider(detail.artwork)) != null) {
          return Scaffold(
            appBar: AppBar(title: Text(context.l10n.artworkViewerPageTitle)),
            body: ArtworkContentGuard(
              artwork: detail.artwork,
              child: const SizedBox.shrink(),
            ),
          );
        }
        final pages = {for (final page in detail.pages) page.index: page};
        if (pages.isEmpty) {
          pages[0] = ArtworkPage(
            index: 0,
            images: detail.artwork.images,
            size: detail.artwork.size,
          );
        }
        final availableCount = pages.keys.reduce(math.max) + 1;
        final count = math.max(detail.artwork.pageCount ?? 1, availableCount);
        if (start >= count) {
          return _ViewerStatus(
            artworkId: artworkId,
            message: context.l10n.artworkViewerPageMessage,
          );
        }
        return _ArtworkGallery(
          key: ValueKey((artworkId, scope, start, detail)),
          detail: detail,
          pages: pages,
          pageCount: count,
          initialPage: start,
        );
      },
    );
  }
}

class _ArtworkGallery extends ConsumerStatefulWidget {
  const _ArtworkGallery({
    required this.detail,
    required this.pages,
    required this.pageCount,
    required this.initialPage,
    super.key,
  });

  final ArtworkDetail detail;
  final Map<int, ArtworkPage> pages;
  final int pageCount;
  final int initialPage;

  @override
  ConsumerState<_ArtworkGallery> createState() => _ArtworkGalleryState();
}

class _ArtworkGalleryState extends ConsumerState<_ArtworkGallery> {
  late PageController _pageController;
  late int _page;
  final Set<int> _originalPages = {};
  bool _showControls = true;
  int _galleryVersion = 0;
  int? _prefetchedFrom;
  ImageCacheService? _prefetchService;
  final Set<int> _retryingPages = {};

  @override
  void initState() {
    super.initState();
    _page = widget.initialPage;
    _pageController = PageController(initialPage: _page);
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _toggleControls() => setState(() => _showControls = !_showControls);

  void _prefetchAdjacent(ImageCacheService? service) {
    if (!ref.read(allowImagePreloadProvider)) return;
    if (service == null ||
        (_prefetchedFrom == _page && identical(_prefetchService, service))) {
      return;
    }
    _prefetchedFrom = _page;
    _prefetchService = service;
    final nextIndex = _page + 1 < widget.pageCount ? _page + 1 : _page - 1;
    final next = widget.pages[nextIndex];
    if (next == null) return;
    final uri = selectArtworkImage(
      next.images,
      usage: ArtworkImageUsage.detail,
    );
    if (uri == null || uri.scheme != 'https') return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && !service.isClosed && ref.read(allowImagePreloadProvider)) {
        unawaited(service.prefetch(uri));
      }
    });
  }

  ImageProvider? _imageProvider(
    Uri uri,
    ArtworkPage page,
    ImageCacheService? service,
  ) {
    final target =
        (MediaQuery.sizeOf(context).width *
                MediaQuery.devicePixelRatioOf(context))
            .ceil();
    final width = _originalPages.contains(page.index)
        ? null
        : math.max(1, math.min(target, page.size?.width ?? target));
    if (uri.scheme == 'asset') {
      if (uri.host.isNotEmpty ||
          uri.hasQuery ||
          uri.hasFragment ||
          !uri.path.startsWith('/assets/')) {
        return null;
      }
      final asset = AssetImage(uri.path.replaceFirst(RegExp(r'^/'), ''));
      return width == null
          ? asset
          : ResizeImage(asset, width: width, allowUpscaling: false);
    }
    if (uri.scheme != 'https' || service == null) return null;
    try {
      return service.imageProvider(uri, decodeWidth: width);
    } catch (_) {
      return null;
    }
  }

  Future<void> _retryImage(
    int index,
    Uri uri,
    ImageProvider provider,
    ImageCacheService? service,
  ) async {
    if (!_retryingPages.add(index)) return;
    try {
      if (uri.scheme == 'asset') {
        await provider.evict();
      } else {
        await service?.evict(uri);
      }
      if (!mounted ||
          (uri.scheme == 'https' &&
              !identical(service, ref.read(imageCacheServiceProvider)))) {
        return;
      }
      _restartGallery();
    } catch (_) {
      // The failed page retains its local retry action.
    } finally {
      _retryingPages.remove(index);
    }
  }

  void _restartGallery() {
    final oldController = _pageController;
    setState(() {
      _galleryVersion++;
      _pageController = PageController(initialPage: _page);
    });
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => oldController.dispose(),
    );
  }

  PhotoViewGalleryPageOptions _pageOptions(
    BuildContext context,
    int index,
    ImageCacheService? service,
  ) {
    final page = widget.pages[index];
    final original = _originalPages.contains(index);
    final uri = page == null
        ? null
        : selectArtworkImage(
            page.images,
            usage: original
                ? ArtworkImageUsage.original
                : ArtworkImageUsage.detail,
          );
    final provider = uri == null || page == null
        ? null
        : _imageProvider(uri, page, service);
    if (provider == null) {
      final message = page == null
          ? context.l10n.artworkViewerPagePageOptions((index + 1).toString())
          : context.l10n.artworkViewerPagePageOptions2;
      return PhotoViewGalleryPageOptions.customChild(
        childSize: MediaQuery.sizeOf(context),
        child: Center(
          child: Text(message, style: const TextStyle(color: Colors.white70)),
        ),
        minScale: 1.0,
        maxScale: 1.0,
        initialScale: 1.0,
        onTapUp: (_, _, _) => _toggleControls(),
      );
    }
    return PhotoViewGalleryPageOptions(
      imageProvider: provider,
      semanticLabel: context.l10n.artworkViewerPageSemanticLabel(
        (widget.detail.artwork.title).toString(),
        (index + 1).toString(),
      ),
      minScale: PhotoViewComputedScale.contained,
      initialScale: PhotoViewComputedScale.contained,
      maxScale: PhotoViewComputedScale.covered * 3,
      onTapUp: (_, _, _) => _toggleControls(),
      errorBuilder: (_, _, _) => Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              context.l10n.artworkViewerPageChildren,
              style: TextStyle(color: Colors.white70),
            ),
            TextButton(
              onPressed: () => _retryImage(index, uri!, provider, service),
              child: Text(context.l10n.retryImage),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final service = ref.watch(imageCacheServiceProvider);
    if (ref.watch(allowImagePreloadProvider)) _prefetchAdjacent(service);
    final page = widget.pages[_page];
    final original = _originalPages.contains(_page);
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: Colors.black,
        body: Stack(
          fit: StackFit.expand,
          children: [
            PhotoViewGallery.builder(
              key: ValueKey((_galleryVersion, service)),
              pageController: _pageController,
              itemCount: widget.pageCount,
              builder: (context, index) =>
                  _pageOptions(context, index, service),
              backgroundDecoration: const BoxDecoration(color: Colors.black),
              onPageChanged: (index) => setState(() => _page = index),
              loadingBuilder: (context, event) {
                final total = event?.expectedTotalBytes;
                final progress = total == null || total <= 0
                    ? null
                    : (event!.cumulativeBytesLoaded / total).clamp(0.0, 1.0);
                return Center(
                  child: CircularProgressIndicator(
                    color: Colors.white70,
                    value: progress,
                  ),
                );
              },
            ),
            if (_showControls)
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                child: ColoredBox(
                  color: const Color(0x99000000),
                  child: SafeArea(
                    bottom: false,
                    child: Row(
                      children: [
                        IconButton(
                          tooltip: context.l10n.back,
                          color: Colors.white,
                          onPressed: () =>
                              _leaveViewer(context, widget.detail.artwork.id),
                          icon: const Icon(Icons.arrow_back),
                        ),
                        Expanded(
                          child: Text(
                            '${_page + 1} / ${widget.pageCount}'
                            '${widget.detail.snapshotSavedAt == null ? '' : context.l10n.artworkViewerPageChild}',
                            textAlign: TextAlign.center,
                            style: const TextStyle(color: Colors.white),
                          ),
                        ),
                        ArtworkSaveButton(
                          detail: widget.detail,
                          currentPage: _page,
                          overlay: true,
                        ),
                        if (widget.detail.snapshotSavedAt != null)
                          IconButton(
                            tooltip: context.l10n.artworkViewerPageTooltip,
                            color: Colors.white,
                            onPressed: () => ref.invalidate(
                              artworkProvider(widget.detail.artwork.id),
                            ),
                            icon: const Icon(Icons.refresh),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            if (_showControls && page != null)
              Positioned(
                bottom: 0,
                left: 0,
                right: 0,
                child: ColoredBox(
                  color: const Color(0x99000000),
                  child: SafeArea(
                    top: false,
                    child: Center(
                      child: page.images.original != null && !original
                          ? TextButton.icon(
                              style: TextButton.styleFrom(
                                foregroundColor: Colors.white,
                              ),
                              onPressed: () {
                                _originalPages.add(_page);
                                _restartGallery();
                              },
                              icon: const Icon(Icons.high_quality_outlined),
                              label: Text(context.l10n.artworkViewerPageLabel),
                            )
                          : Padding(
                              padding: const EdgeInsets.all(16),
                              child: Text(
                                original
                                    ? context.l10n.originalImage
                                    : context.l10n.artworkViewerPageChild2,
                                style: const TextStyle(color: Colors.white70),
                              ),
                            ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _ViewerStatus extends StatelessWidget {
  const _ViewerStatus({
    required this.artworkId,
    this.message,
    this.loading = false,
    this.onRetry,
    this.requiresLogin = false,
  });

  final String artworkId;
  final String? message;
  final bool loading;
  final VoidCallback? onRetry;
  final bool requiresLogin;

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: Colors.black,
    appBar: AppBar(
      backgroundColor: Colors.black,
      foregroundColor: Colors.white,
      leading: IconButton(
        tooltip: context.l10n.back,
        onPressed: () => _leaveViewer(context, artworkId),
        icon: const Icon(Icons.arrow_back),
      ),
    ),
    body: Center(
      child: loading
          ? const CircularProgressIndicator(color: Colors.white70)
          : requiresLogin
          ? const ArtworkLoginMessage(foregroundColor: Colors.white70)
          : Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(message!, style: const TextStyle(color: Colors.white70)),
                if (onRetry != null)
                  TextButton(
                    onPressed: onRetry,
                    child: Text(context.l10n.retry),
                  ),
              ],
            ),
    ),
  );
}

void _leaveViewer(BuildContext context, String artworkId) {
  if (context.canPop()) {
    context.pop();
  } else if (artworkId.trim().isNotEmpty) {
    context.go('/artworks/${Uri.encodeComponent(artworkId)}');
  } else {
    context.go('/home');
  }
}

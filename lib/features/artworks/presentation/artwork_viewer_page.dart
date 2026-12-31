import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:photo_view/photo_view.dart';
import 'package:photo_view/photo_view_gallery.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../../shared/theme/app_press.dart';
import '../../../core/config/demo_interactions.dart';
import '../../history/application/history_controller.dart';
import '../../../shared/widgets/app_image.dart';
import '../../../shared/widgets/app_image_action.dart';
import '../../../shared/widgets/app_glyph.dart';
import '../../settings/application/app_preferences_provider.dart';
import 'widgets/artwork_bookmark_control.dart';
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
        return _ArtworkGallery(
          key: ValueKey((artworkId, scope, start)),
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
  bool _fullScreen = false;
  bool _showThumbnails = true;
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

  @override
  void didUpdateWidget(covariant _ArtworkGallery oldWidget) {
    super.didUpdateWidget(oldWidget);
    _originalPages.removeWhere(
      (index) =>
          widget.pages[index]?.images.original !=
          oldWidget.pages[index]?.images.original,
    );
    if (_page >= widget.pageCount && _page < oldWidget.pageCount) {
      _page = widget.pageCount - 1;
      _restartGallery();
    }
  }

  void _selectPage(int index) {
    if (index < 0 || index >= widget.pageCount || index == _page) return;
    _pageController.jumpToPage(index);
  }

  void _toggleControls() => setState(() => _showControls = !_showControls);

  int _warmGeneration = 0;
  (int, int, Uri)? _warmRequest;
  int? _warmed;

  void _resetWarm() {
    _warmGeneration++;
    _warmRequest = null;
    _warmed = null;
  }

  void _sampleAdjacent() {
    final from = _page;
    final next = from + 1 < widget.pageCount ? from + 1 : from - 1;
    final uri = widget.pages[next]?.images.original;
    if (widget.pageCount < 2 ||
        uri == null ||
        uri.scheme != 'asset' ||
        uri.host.isNotEmpty ||
        !uri.path.startsWith('/assets/demo/') ||
        uri.hasQuery ||
        uri.hasFragment) {
      _resetWarm();
      return;
    }
    final request = (from, next, uri);
    if (_warmRequest == request) return;
    _warmRequest = request;
    _warmed = null;
    final generation = ++_warmGeneration;
    bool current() =>
        mounted &&
        generation == _warmGeneration &&
        _page == from &&
        widget.pages[next]?.images.original == uri &&
        ref.read(demoInteractionsProvider) &&
        ref.read(allowImagePreloadProvider) &&
        ModalRoute.isCurrentOf(context) == true;
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!current()) return;
      var failed = false;
      await precacheImage(
        AssetImage(uri.path.substring(1)),
        context,
        onError: (_, _) => failed = true,
      );
      if (!current()) return;
      if (failed) {
        _resetWarm();
      } else {
        setState(() => _warmed = next);
      }
    });
  }

  void _prefetchAdjacent(ImageCacheService? service) {
    if (!ref.read(allowImagePreloadProvider)) return;
    if (service == null ||
        (_prefetchedFrom == _page && identical(_prefetchService, service))) {
      return;
    }
    final requestedPage = _page;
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
      if (mounted &&
          _page == requestedPage &&
          !service.isClosed &&
          identical(service, ref.read(imageCacheServiceProvider)) &&
          ref.read(allowImagePreloadProvider)) {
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
    Size viewport,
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
        childSize: viewport,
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
              style: TextButton.styleFrom(foregroundColor: Colors.white)
                  .withoutPressOverlay(),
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
    if (_page >= widget.pageCount) {
      return _ViewerStatus(
        artworkId: widget.detail.artwork.id,
        message: context.l10n.artworkViewerPageMessage,
      );
    }
    final service = ref.watch(imageCacheServiceProvider);
    final sample = ref.watch(demoInteractionsProvider);
    final preload = ref.watch(allowImagePreloadProvider);
    if (sample && preload && ModalRoute.isCurrentOf(context) == true) {
      _sampleAdjacent();
    } else {
      if (_warmRequest != null) _resetWarm();
      if (!sample && preload) _prefetchAdjacent(service);
    }
    final page = widget.pages[_page];
    final original = _originalPages.contains(_page);
    final source = page?.images.original;
    final selectedAsset =
        sample && original && page != null && source?.scheme == 'asset'
        ? _imageProvider(source!, page, service)
        : null;
    final padding = MediaQuery.paddingOf(context);
    final actionHeight =
        35 + MediaQuery.textScalerOf(context).scale(9) * 13 / 9;
    final footerHeight = 48 + actionHeight + padding.bottom;
    final topHeight = math.max(
      56.0,
      MediaQuery.textScalerOf(context).scale(12) + 24,
    );
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light.copyWith(
        statusBarColor: Colors.transparent,
        systemNavigationBarColor: Colors.transparent,
        systemNavigationBarContrastEnforced: false,
      ),
      child: Theme(
        data: Theme.of(context).copyWith(
          snackBarTheme: Theme.of(context).snackBarTheme.copyWith(
            behavior: SnackBarBehavior.floating,
            insetPadding: EdgeInsets.fromLTRB(
              16,
              0,
              16,
              (_showControls ? footerHeight - padding.bottom : 0) + 16,
            ),
            backgroundColor: const Color(0xFF1F2430),
            contentTextStyle: const TextStyle(
              color: Colors.white,
              fontSize: 12,
              fontFamily: 'Noto Sans SC',
            ),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        ),
        child: Scaffold(
          backgroundColor: const Color(0xFF0B0C0E),
          body: Stack(
            fit: StackFit.expand,
            children: [
              Positioned(
                top: _fullScreen ? 0 : padding.top + topHeight,
                bottom: _fullScreen ? 0 : footerHeight - 10,
                left: 0,
                right: 0,
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    return PhotoViewGallery.builder(
                      key: ValueKey((_galleryVersion, service)),
                      pageController: _pageController,
                      itemCount: widget.pageCount,
                      builder: (context, index) => _pageOptions(
                        context,
                        index,
                        service,
                        constraints.biggest,
                      ),
                      backgroundDecoration: const BoxDecoration(
                        color: Color(0xFF0B0C0E),
                      ),
                      onPageChanged: (index) {
                        setState(() => _page = index);
                        if (sample &&
                            widget.pageCount > 1 &&
                            ModalRoute.isCurrentOf(context) == true) {
                          ref
                              .read(samplePagesProvider.notifier)
                              .remember(widget.detail.artwork.id, index);
                        }
                      },
                      loadingBuilder: (context, event) {
                        final total = event?.expectedTotalBytes;
                        return Center(
                          child: CircularProgressIndicator(
                            color: Colors.white70,
                            backgroundColor: const Color(0x38FFFFFF),
                            semanticsLabel: context.l10n.imageLoading,
                            value: total == null || total <= 0
                                ? null
                                : (event!.cumulativeBytesLoaded / total).clamp(
                                    0.0,
                                    1.0,
                                  ),
                          ),
                        );
                      },
                    );
                  },
                ),
              ),
              if (sample &&
                  _showControls &&
                  (selectedAsset != null ||
                      (!original &&
                          preload &&
                          _warmed != null &&
                          _warmed != _page)))
                Positioned(
                  top: padding.top + topHeight + 8,
                  right: 16,
                  left: 16,
                  child: IgnorePointer(
                    child: Align(
                      alignment: Alignment.centerRight,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: Colors.black54,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 5,
                          ),
                          child: DefaultTextStyle.merge(
                            key: const ValueKey('sample-viewer-status'),
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 11,
                            ),
                            child: selectedAsset == null
                                ? Text(
                                    '${context.l10n.samplePrefetch} · ${_warmed! + 1}',
                                  )
                                : Image(
                                    // Observe the gallery's cached asset stream. Never request
                                    // a second remote original just to display this status.
                                    key: ValueKey((
                                      _galleryVersion,
                                      _page,
                                      source,
                                    )),
                                    image: selectedAsset,
                                    frameBuilder: (context, _, frame, _) =>
                                        Text(
                                          frame == null
                                              ? context
                                                    .l10n
                                                    .sampleOriginalLoading
                                              : context
                                                    .l10n
                                                    .sampleOriginalReady,
                                        ),
                                    errorBuilder: (context, _, _) => Text(
                                      context.l10n.artworkViewerPageChildren,
                                    ),
                                  ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              if (_showControls && _fullScreen)
                Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  height: padding.top + topHeight + 24,
                  child: const IgnorePointer(
                    child: DecoratedBox(
                      key: ValueKey('viewer-top-scrim'),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            Color(0x99000000),
                            Color(0x80000000),
                            Colors.transparent,
                          ],
                          stops: [0, .68, 1],
                        ),
                      ),
                    ),
                  ),
                ),
              if (_showControls && _fullScreen)
                Positioned(
                  bottom: 0,
                  left: 0,
                  right: 0,
                  height: math.max(244, footerHeight + 80),
                  child: const IgnorePointer(
                    child: DecoratedBox(
                      key: ValueKey('viewer-bottom-scrim'),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [Colors.transparent, Color(0xCC000000)],
                        ),
                      ),
                    ),
                  ),
                ),
              if (_showControls)
                Positioned(
                  top: padding.top,
                  left: padding.left,
                  right: padding.right,
                  height: topHeight,
                  child: SizedBox(
                    key: const ValueKey('viewer-topbar'),
                    child: Row(
                      children: [
                        const SizedBox(width: 7),
                        IconButton(
                          highlightColor: Colors.transparent,
                          tooltip: context.l10n.back,
                          color: Colors.white,
                          onPressed: () =>
                              _leaveViewer(context, widget.detail.artwork.id),
                          icon: const AppGlyphIcon(
                            AppGlyph.chevronLeft,
                            size: 22,
                            color: Colors.white,
                          ),
                        ),
                        Expanded(
                          child: Text(
                            '${_page + 1} / ${widget.pageCount}'
                            '${widget.detail.snapshotSavedAt == null ? '' : context.l10n.artworkViewerPageChild}',
                            key: const ValueKey('viewer-page-counter'),
                            textAlign: TextAlign.center,
                            maxLines: 2,
                            style: const TextStyle(
                              color: Color(0xB3FFFFFF),
                              fontFamily: 'Inter',
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              height: 1.25,
                            ),
                          ),
                        ),
                        PopupMenuButton<_ViewerCommand>(
                          key: const ValueKey('viewer-more'),
                          tooltip: context.l10n.viewerMore,
                          icon: const AppGlyphIcon(
                            AppGlyph.more,
                            size: 22,
                            color: Colors.white,
                          ),
                          onSelected: (command) {
                            if (!mounted) return;
                            switch (command) {
                              case _ViewerCommand.fullScreen:
                                setState(() => _fullScreen = !_fullScreen);
                              case _ViewerCommand.thumbnails:
                                setState(
                                  () => _showThumbnails = !_showThumbnails,
                                );
                              case _ViewerCommand.refresh:
                                ref.invalidate(
                                  artworkProvider(widget.detail.artwork.id),
                                );
                              case _ViewerCommand.reader:
                                context.push(
                                  '/artworks/${Uri.encodeComponent(widget.detail.artwork.id)}/read?page=$_page',
                                );
                            }
                          },
                          itemBuilder: (context) => [
                            CheckedPopupMenuItem(
                              key: const ValueKey('viewer-menu-fullscreen'),
                              value: _ViewerCommand.fullScreen,
                              checked: _fullScreen,
                              child: Text(context.l10n.viewerFullScreen),
                            ),
                            CheckedPopupMenuItem(
                              key: const ValueKey('viewer-menu-thumbnails'),
                              value: _ViewerCommand.thumbnails,
                              checked: _showThumbnails,
                              enabled: widget.pageCount > 1,
                              child: Text(context.l10n.viewerThumbnails),
                            ),
                            if (widget.detail.artwork.kind ==
                                    ArtworkKind.manga ||
                                widget.pageCount > 1)
                              PopupMenuItem(
                                key: const ValueKey('viewer-menu-reader'),
                                value: _ViewerCommand.reader,
                                child: Text(context.l10n.viewerReader),
                              ),
                            if (widget.detail.snapshotSavedAt != null)
                              PopupMenuItem(
                                key: const ValueKey('viewer-menu-refresh'),
                                value: _ViewerCommand.refresh,
                                child: Text(
                                  context.l10n.artworkViewerPageTooltip,
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(width: 7),
                      ],
                    ),
                  ),
                ),
              if (_showControls)
                Positioned(
                  bottom: 0,
                  left: padding.left,
                  right: padding.right,
                  height: footerHeight,
                  child: Padding(
                    key: const ValueKey('viewer-controls'),
                    padding: EdgeInsets.only(bottom: padding.bottom),
                    child: Column(
                      children: [
                        SizedBox(
                          height: 48,
                          child: _showThumbnails && widget.pageCount > 1
                              ? _ViewerThumbnails(
                                  artwork: widget.detail.artwork,
                                  pages: widget.pages,
                                  count: widget.pageCount,
                                  current: _page,
                                  onSelected: _selectPage,
                                )
                              : null,
                        ),
                        SizedBox(
                          key: const ValueKey('viewer-actions'),
                          height: actionHeight,
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 10),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                ArtworkShareButton(
                                  detail: widget.detail,
                                  viewerStyle: true,
                                ),
                                ArtworkBookmarkControl(
                                  artwork: widget.detail.artwork,
                                  viewerStyle: true,
                                ),
                                AppImageAction(
                                  key: const ValueKey('viewer-original'),
                                  label: page?.images.original == null
                                      ? context.l10n.viewerNoOriginal
                                      : sample && original
                                      ? context.l10n.samplePreview
                                      : context.l10n.originalImage,
                                  tooltip: page?.images.original == null
                                      ? context.l10n.viewerNoOriginal
                                      : sample && original
                                      ? context.l10n.samplePreview
                                      : original
                                      ? context.l10n.viewerOriginalSelected
                                      : context.l10n.artworkViewerPageLabel,
                                  onPressed:
                                      page?.images.original == null ||
                                          (original && !sample)
                                      ? null
                                      : () {
                                          if (original) {
                                            _originalPages.remove(_page);
                                          } else {
                                            _originalPages.add(_page);
                                          }
                                          _restartGallery();
                                        },
                                  icon: Container(
                                    key: const ValueKey(
                                      'viewer-original-badge',
                                    ),
                                    alignment: Alignment.center,
                                    decoration: BoxDecoration(
                                      border: Border.all(color: Colors.white),
                                      borderRadius: BorderRadius.circular(4),
                                    ),
                                    child: Text(
                                      'HD',
                                      textScaler: TextScaler.noScaling,
                                      style: const TextStyle(
                                        fontFamily: 'Inter',
                                        fontSize: 7,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                ),
                                ArtworkSaveButton(
                                  detail: widget.detail,
                                  currentPage: _page,
                                  viewerStyle: true,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

enum _ViewerCommand { fullScreen, thumbnails, reader, refresh }

class _ViewerThumbnails extends StatefulWidget {
  const _ViewerThumbnails({
    required this.artwork,
    required this.pages,
    required this.count,
    required this.current,
    required this.onSelected,
  });
  final Artwork artwork;
  final Map<int, ArtworkPage> pages;
  final int count, current;
  final ValueChanged<int> onSelected;

  @override
  State<_ViewerThumbnails> createState() => _ViewerThumbnailsState();
}

class _ViewerThumbnailsState extends State<_ViewerThumbnails> {
  late final ScrollController _controller;
  @override
  void initState() {
    super.initState();
    _controller = ScrollController(
      initialScrollOffset: math.max(0, (widget.current - 2) * 44.0),
    );
  }

  @override
  void didUpdateWidget(covariant _ViewerThumbnails oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.current == widget.current &&
        oldWidget.count == widget.count) {
      return;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_controller.hasClients) return;
      final position = _controller.position;
      final target =
          (widget.current * 44 - (position.viewportDimension - 44) / 2).clamp(
            0.0,
            position.maxScrollExtent,
          );
      _controller.jumpTo(target);
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final viewportWidth = math.max(48.0, constraints.maxWidth - 48);
      return Center(
        child: SizedBox(
          key: const ValueKey('viewer-thumbnails'),
          width: viewportWidth,
          height: 48,
          child: ListView.builder(
            controller: _controller,
            scrollDirection: Axis.horizontal,
            padding: EdgeInsets.symmetric(
              horizontal: math.max(
                0.0,
                (viewportWidth - widget.count * 44.0) / 2,
              ),
            ),
            itemExtent: 44,
            scrollCacheExtent: const ScrollCacheExtent.pixels(44),
            itemCount: widget.count,
            itemBuilder: (context, index) {
              final page = widget.pages[index];
              final selected = index == widget.current;
              return SizedBox(
                width: 44,
                height: 48,
                child: OverflowBox(
                  minWidth: 48,
                  maxWidth: 48,
                  minHeight: 48,
                  maxHeight: 48,
                  child: Semantics(
                    button: true,
                    selected: selected,
                    label: context.l10n.artworkViewerPageSemanticLabel(
                      widget.artwork.title,
                      '${index + 1}',
                    ),
                    value: page == null ? context.l10n.imageUnavailable : null,
                    child: InkWell(
                      key: ValueKey('viewer-thumb-$index'),
                      onTap: () => widget.onSelected(index),
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(6, 10, 6, 2),
                        child: Container(
                          key: ValueKey('viewer-thumb-image-$index'),
                          foregroundDecoration: BoxDecoration(
                            border: selected
                                ? Border.all(color: Colors.white, width: 2)
                                : null,
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(4),
                            child: IgnorePointer(
                              child: Opacity(
                                opacity: selected ? 1 : .5,
                                child: AppImage(
                                  uri: page == null
                                      ? null
                                      : selectArtworkImage(page.images),
                                  sourceWidth: page?.size?.width,
                                  stateBuilder: (context, child, phase, _) =>
                                      phase == AppImagePhase.missing ||
                                          phase == AppImagePhase.failed
                                      ? const ColoredBox(
                                          color: Color(0xFF2B323E),
                                          child: Center(
                                            child: AppGlyphIcon(
                                              AppGlyph.imageOutline,
                                              size: 16,
                                              color: Colors.white70,
                                            ),
                                          ),
                                        )
                                      : child,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      );
    },
  );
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
        highlightColor: Colors.transparent,
        tooltip: context.l10n.back,
        color: Colors.white,
        onPressed: () => _leaveViewer(context, artworkId),
        icon: const Icon(Icons.arrow_back),
      ),
    ),
    body: Center(
      child: loading
          ? const CircularProgressIndicator(
              color: Colors.white70,
              backgroundColor: Color(0x38FFFFFF),
            )
          : requiresLogin
          ? const ArtworkLoginMessage(foregroundColor: Colors.white70)
          : Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(message!, style: const TextStyle(color: Colors.white70)),
                if (onRetry != null)
                  TextButton(
                    style: TextButton.styleFrom(foregroundColor: Colors.white)
                        .withoutPressOverlay(),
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

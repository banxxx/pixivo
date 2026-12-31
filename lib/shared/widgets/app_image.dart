import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../core/images/image_cache_service.dart';
import '../../core/images/image_cache_service_provider.dart';
import 'app_glyph.dart';
import 'app_image_placeholder.dart';
import 'app_loading.dart';
import 'decoded_image_transition.dart';

enum AppImagePhase { loading, ready, missing, failed, retrying }

enum AppImagePlaceholderKind { image, avatar }

typedef AppImageStateBuilder = Widget Function(
  BuildContext context,
  Widget child,
  AppImagePhase phase,
  VoidCallback? retry,
);

/// Shared rendering for bundle assets and scoped, cached network images.
class AppImage extends ConsumerStatefulWidget {
  const AppImage({
    required this.uri,
    this.sourceWidth,
    this.minDecodeWidth = 1,
    this.filterQuality = FilterQuality.medium,
    this.fit = BoxFit.cover,
    this.foreground,
    this.stateBuilder,
    this.placeholderKind = AppImagePlaceholderKind.image,
    super.key,
  });

  final Uri? uri;
  final int? sourceWidth;

  /// Physical pixels. Small cover crops may require more than the box width.
  final int minDecodeWidth;
  final FilterQuality filterQuality;
  final BoxFit fit;

  /// Painted only after a frame decodes; loading, retry and safety controls
  /// must never be covered by presentation overlays.
  final Widget? foreground;
  final AppImageStateBuilder? stateBuilder;
  final AppImagePlaceholderKind placeholderKind;

  @override
  ConsumerState<AppImage> createState() => _AppImageState();
}

class _AppImageState extends ConsumerState<AppImage> {
  Widget _placeholder({bool animate = true}) =>
      widget.placeholderKind == AppImagePlaceholderKind.avatar
      ? const _AvatarPlaceholder()
      : AppImagePlaceholder(animate: animate);

  Widget _present(
    BuildContext context,
    Widget child,
    AppImagePhase phase, [
    VoidCallback? retry,
  ]) => widget.stateBuilder?.call(context, child, phase, retry) ?? child;
  Object? _currentIdentity;
  bool _retrying = false;
  int _reload = 0;

  void _bind(Object? identity) {
    if (identity == _currentIdentity) return;
    _currentIdentity = identity;
    _retrying = false;
    _reload++;
  }

  Widget _missing(BuildContext context) {
    _bind(null);
    return _present(
      context,
      widget.placeholderKind == AppImagePlaceholderKind.avatar
          ? const _AvatarPlaceholder(missing: true)
          : const _MissingImage(),
      AppImagePhase.missing,
    );
  }

  Future<void> _retry(
    int attempt,
    ImageProvider provider,
    Uri uri,
    ImageCacheService? service,
  ) async {
    if (!mounted || _retrying || attempt != _reload) return;
    setState(() => _retrying = true);
    try {
      if (service != null) {
        await service.evict(uri);
      } else {
        await provider.evict(
          configuration: createLocalImageConfiguration(context),
        );
      }
    } catch (_) {
      // A subsequent image attempt reports any remaining cache/read failure.
    }
    if (!mounted || attempt != _reload) return;
    setState(() {
      _retrying = false;
      _reload++;
    });
  }

  @override
  Widget build(BuildContext context) {
    final uri = widget.uri;
    if (uri == null) return _missing(context);
    final isAsset =
        uri.scheme == 'asset' &&
        uri.host.isEmpty &&
        !uri.hasQuery &&
        !uri.hasFragment &&
        uri.path.startsWith('/assets/');
    final service = isAsset ? null : ref.watch(imageCacheServiceProvider);
    if (!isAsset &&
        (uri.scheme != 'https' || service == null || service.isClosed)) {
      return _missing(context);
    }
    return LayoutBuilder(
      builder: (context, constraints) {
        final logicalWidth = constraints.hasBoundedWidth
            ? constraints.maxWidth
            : MediaQuery.sizeOf(context).width;
        final targetWidth = math.max(
          widget.minDecodeWidth,
          (logicalWidth * MediaQuery.devicePixelRatioOf(context)).ceil(),
        );
        final sourceWidth = widget.sourceWidth;
        final decodeWidth = sourceWidth != null && sourceWidth > 0
            ? math.min(targetWidth, sourceWidth)
            : targetWidth;
        final identity = (uri, service, decodeWidth);
        final ImageProvider provider;
        try {
          provider = isAsset
              ? ResizeImage(
                  AssetImage(uri.path.substring(1)),
                  width: decodeWidth,
                  allowUpscaling: false,
                )
              : service!.imageProvider(uri, decodeWidth: decodeWidth);
        } catch (_) {
          return _missing(context);
        }
        _bind(identity);
        final attempt = _reload;
        void retry() => _retry(attempt, provider, uri, service);
        return Image(
          key: ValueKey((identity, _reload)),
          image: provider,
          width: double.infinity,
          height: double.infinity,
          fit: widget.fit,
          filterQuality: widget.filterQuality,
          gaplessPlayback: false,
          excludeFromSemantics: true,
          frameBuilder: (context, child, frame, wasSynchronouslyLoaded) =>
              frame != null || wasSynchronouslyLoaded
              ? _present(
                  context,
                  DecodedImageTransition(
                    synchronous: wasSynchronouslyLoaded,
                    placeholder: ExcludeSemantics(
                      child: _placeholder(animate: false),
                    ),
                    child: widget.foreground == null
                        ? child
                        : Stack(
                            fit: StackFit.expand,
                            children: [child, widget.foreground!],
                          ),
                  ),
                  AppImagePhase.ready,
                )
              : _present(context, _placeholder(), AppImagePhase.loading),
          errorBuilder: (context, error, stackTrace) {
            final colors = Theme.of(context).colorScheme;
            final size = math.min(20.0, constraints.biggest.shortestSide * .6);
            return _present(
              context,
              ColoredBox(
                color: colors.surfaceContainerHighest,
                child: Center(
                  child: _retrying
                      ? Semantics(
                          label: context.l10n.imageLoading,
                          child: AppInlineProgress(size: size),
                        )
                      : IconButton(
                          tooltip: context.l10n.retryImage,
                          onPressed: retry,
                          style: IconButton.styleFrom(
                            padding: EdgeInsets.zero,
                            minimumSize: const Size.square(48),
                            foregroundColor: colors.primary,
                            backgroundColor: colors.surface,
                          ),
                          icon: AppGlyphIcon(AppGlyph.refresh, size: size),
                        ),
                ),
              ),
              _retrying ? AppImagePhase.retrying : AppImagePhase.failed,
              _retrying ? null : retry,
            );
          },
        );
      },
    );
  }
}

class _MissingImage extends StatelessWidget {
  const _MissingImage();

  @override
  Widget build(BuildContext context) => Semantics(
    image: true,
    label: context.l10n.imageUnavailable,
    child: ColoredBox(
      color: Theme.of(context).colorScheme.surfaceContainerHighest,
      child: const Center(
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Icon(Icons.broken_image_outlined),
        ),
      ),
    ),
  );
}

class _AvatarPlaceholder extends StatelessWidget {
  const _AvatarPlaceholder({this.missing = false});
  final bool missing;

  @override
  Widget build(BuildContext context) => Semantics(
    image: true,
    label: missing ? context.l10n.imageUnavailable : context.l10n.imageLoading,
    child: ColoredBox(
      color: Theme.of(context).colorScheme.surfaceContainerHighest,
      child: const Center(child: Icon(Icons.person_outline)),
    ),
  );
}

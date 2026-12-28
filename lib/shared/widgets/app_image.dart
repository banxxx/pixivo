import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../core/images/image_cache_service.dart';
import '../../core/images/image_cache_service_provider.dart';
import 'app_image_placeholder.dart';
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
  Object? _pendingRetry;
  int _reload = 0;

  Future<void> _retry(
    Object identity,
    ImageProvider provider,
    Uri uri,
    ImageCacheService? service,
  ) async {
    if (_pendingRetry == identity) return;
    setState(() => _pendingRetry = identity);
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
    if (!mounted) return;
    if (_currentIdentity != identity) {
      if (_pendingRetry == identity) _pendingRetry = null;
      return;
    }
    setState(() {
      _pendingRetry = null;
      _reload++;
    });
  }

  @override
  Widget build(BuildContext context) {
    final uri = widget.uri;
    if (uri == null) {
      _currentIdentity = null;
      return _present(context, const _MissingImage(), AppImagePhase.missing);
    }
    final isAsset =
        uri.scheme == 'asset' &&
        uri.host.isEmpty &&
        !uri.hasQuery &&
        !uri.hasFragment &&
        uri.path.startsWith('/assets/');
    final service = isAsset ? null : ref.watch(imageCacheServiceProvider);
    if (!isAsset &&
        (uri.scheme != 'https' || service == null || service.isClosed)) {
      _currentIdentity = null;
      return _present(context, const _MissingImage(), AppImagePhase.missing);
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
        _currentIdentity = identity;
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
          return _present(
            context,
            const _MissingImage(),
            AppImagePhase.missing,
          );
        }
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
          errorBuilder: (context, error, stackTrace) => _present(
            context,
            ColoredBox(
              color: Theme.of(context).colorScheme.surfaceContainerHighest,
              child: Center(
                child: _pendingRetry == identity
                    ? const SizedBox.square(
                        dimension: 24,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : IconButton(
                        tooltip: context.l10n.retryImage,
                        onPressed: () =>
                            _retry(identity, provider, uri, service),
                        icon: const Icon(Icons.broken_image_outlined),
                      ),
              ),
            ),
            _pendingRetry == identity
                ? AppImagePhase.retrying
                : AppImagePhase.failed,
            _pendingRetry == identity
                ? null
                : () => _retry(identity, provider, uri, service),
          ),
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
      child: const Center(child: Icon(Icons.broken_image_outlined)),
    ),
  );
}

class _AvatarPlaceholder extends StatelessWidget {
  const _AvatarPlaceholder();

  @override
  Widget build(BuildContext context) => Semantics(
    image: true,
    label: context.l10n.imageLoading,
    child: ColoredBox(
      color: Theme.of(context).colorScheme.surfaceContainerHighest,
      child: const Center(child: Icon(Icons.person_outline)),
    ),
  );
}

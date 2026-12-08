import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../core/images/image_cache_service.dart';
import '../../core/images/image_cache_service_provider.dart';

enum AppImagePhase { loading, ready, missing, failed, retrying }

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
    this.fit = BoxFit.cover,
    this.foreground,
    this.stateBuilder,
    super.key,
  });

  final Uri? uri;
  final int? sourceWidth;
  final BoxFit fit;

  /// Painted only after a frame decodes; loading, retry and safety controls
  /// must never be covered by presentation overlays.
  final Widget? foreground;
  final AppImageStateBuilder? stateBuilder;

  @override
  ConsumerState<AppImage> createState() => _AppImageState();
}

class _AppImageState extends ConsumerState<AppImage> {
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
          1,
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
          gaplessPlayback: false,
          excludeFromSemantics: true,
          frameBuilder: (context, child, frame, wasSynchronouslyLoaded) =>
              frame != null || wasSynchronouslyLoaded
              ? _present(
                  context,
                  widget.foreground == null
                      ? child
                      : Stack(
                          fit: StackFit.expand,
                          children: [child, widget.foreground!],
                        ),
                  AppImagePhase.ready,
                )
              : _present(
                  context,
                  const _ImagePlaceholder(),
                  AppImagePhase.loading,
                ),
          loadingBuilder: (context, child, progress) => progress == null
              ? child
              : _present(
                  context,
                  _ImagePlaceholder(
                    progress:
                        progress.expectedTotalBytes != null &&
                            progress.expectedTotalBytes! > 0
                        ? (progress.cumulativeBytesLoaded /
                                  progress.expectedTotalBytes!)
                              .clamp(0.0, 1.0)
                        : null,
                  ),
                  AppImagePhase.loading,
                ),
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

class _ImagePlaceholder extends StatelessWidget {
  const _ImagePlaceholder({this.progress});

  final double? progress;

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: Theme.of(context).colorScheme.surfaceContainerHighest,
    child: Center(
      child: SizedBox.square(
        dimension: 24,
        child: CircularProgressIndicator(
          value: progress,
          strokeWidth: 2,
          semanticsLabel: context.l10n.imageLoading,
        ),
      ),
    ),
  );
}

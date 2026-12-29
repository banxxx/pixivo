import 'dart:math' show min;
import 'dart:ui' as ui show ClipOp, Gradient, MaskFilter;

import 'package:material_ui/material_ui.dart';

import '../theme/app_layout.dart';
import '../theme/app_surfaces.dart';

/// A foreground decoration for translucent surfaces. Only the outside of the
/// unshifted silhouette receives ink, even when the shadow falls below it.
class AppSurfaceShadow extends Decoration {
  const AppSurfaceShadow({
    required this.color,
    required this.borderRadius,
    required this.dy,
    required this.blur,
    this.dither = false,
  }) : assert(blur > 0);

  factory AppSurfaceShadow.card(BuildContext context) =>
      AppSurfaceShadow.panel(context, borderRadius: BorderRadius.circular(16));

  factory AppSurfaceShadow.panel(
    BuildContext context, {
    required BorderRadius borderRadius,
    bool emphasized = false,
    Color? color,
  }) {
    final surfaces = AppSurfaces.of(context);
    final brightness = Theme.of(context).brightness;
    // A small offset keeps the light shadow close to all four edges.
    final (dy, blur) = switch ((brightness, emphasized)) {
      (Brightness.light, false) => (2.0, 16.0),
      (Brightness.light, true) => (3.0, 20.0),
      (Brightness.dark, false) => (7.0, 22.0),
      (Brightness.dark, true) => (9.0, 26.0),
    };
    return AppSurfaceShadow(
      color: color ?? (emphasized ? surfaces.heroShadow : surfaces.panelShadow),
      borderRadius: borderRadius,
      dy: dy,
      blur: blur,
      dither: brightness == Brightness.light,
    );
  }

  AppSurfaceShadow.compact(BuildContext context)
    : dither = false,
      borderRadius = BorderRadius.circular(AppLayout.of(context).panelRadius),
      color = Theme.of(context).brightness == Brightness.dark
          ? AppSurfaces.darkRaisedShadow
          : const Color(0x0A29313D),
      dy = 3,
      blur = 12;

  const AppSurfaceShadow.navigation({required this.color})
    : dither = false,
      borderRadius = BorderRadius.zero,
      dy = -3,
      blur = 18;

  final Color color;
  final BorderRadius borderRadius;
  final double dy, blur;
  final bool dither;

  @override
  BoxPainter createBoxPainter([VoidCallback? onChanged]) =>
      _ShadowPainter(this);

  @override
  bool hitTest(Size size, Offset position, {TextDirection? textDirection}) =>
      false;
}

class _ShadowPainter extends BoxPainter {
  _ShadowPainter(this.shadow);
  final AppSurfaceShadow shadow;
  late final _paint = Paint()
    ..color = shadow.dither ? Colors.white : shadow.color
    ..maskFilter = ui.MaskFilter.blur(BlurStyle.normal, shadow.blur / 2);
  double? _pixelRatio;

  void _updateDither(double pixelRatio) {
    if (_pixelRatio == pixelRatio) return;
    _pixelRatio = pixelRatio;
    // The light shadow has just a few 8-bit levels. Vary its opacity slightly
    // at pixel scale so the Gaussian tail doesn't round to a flat grey band.
    final color = shadow.color;
    final step = min(2 / 255, min(color.a, 1 - color.a));
    _paint.shader?.dispose();
    _paint.shader = ui.Gradient.linear(
      Offset.zero,
      // A short, oblique repeat keeps adjacent rows and columns out of phase.
      const Offset(.844, .637) / pixelRatio,
      [
        color.withValues(alpha: color.a - step),
        color.withValues(alpha: color.a + step),
      ],
      null,
      TileMode.repeated,
    );
  }

  @override
  void dispose() {
    if (_pixelRatio != null) _paint.shader?.dispose();
    super.dispose();
  }

  @override
  void paint(Canvas canvas, Offset offset, ImageConfiguration configuration) {
    if (debugDisableShadows || shadow.color.a == 0) return;
    final rect = offset & configuration.size!;
    if (rect.isEmpty) return;
    final outline = shadow.borderRadius.toRRect(rect);
    final sigma = shadow.blur / 2;
    if (shadow.dither) {
      _updateDither(configuration.devicePixelRatio ?? 1);
    }
    canvas.save();
    if (shadow.borderRadius == BorderRadius.zero) {
      canvas.clipRect(rect, clipOp: ui.ClipOp.difference);
    } else {
      canvas.clipPath(
        Path()
          ..fillType = PathFillType.evenOdd
          ..addRect(rect.inflate(4 * sigma + shadow.dy.abs()))
          ..addRRect(outline),
      );
    }
    canvas.drawRRect(outline.shift(Offset(0, shadow.dy)), _paint);
    canvas.restore();
  }
}

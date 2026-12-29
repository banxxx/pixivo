import 'dart:ui' show ClipOp, MaskFilter;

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
  }) : assert(blur > 0);

  AppSurfaceShadow.card(BuildContext context)
    : this.panel(
        color: AppSurfaces.of(context).panelShadow,
        borderRadius: BorderRadius.circular(16),
      );

  const AppSurfaceShadow.panel({
    required this.color,
    required this.borderRadius,
    bool emphasized = false,
  }) : dy = emphasized ? 9 : 7,
       blur = emphasized ? 26 : 22;

  AppSurfaceShadow.compact(BuildContext context)
    : borderRadius = BorderRadius.circular(AppLayout.of(context).panelRadius),
      color = Theme.of(context).brightness == Brightness.dark
          ? AppSurfaces.darkRaisedShadow
          : const Color(0x0A29313D),
      dy = 3,
      blur = 12;

  const AppSurfaceShadow.navigation({required this.color})
    : borderRadius = BorderRadius.zero,
      dy = -3,
      blur = 18;

  final Color color;
  final BorderRadius borderRadius;
  final double dy, blur;

  @override
  BoxPainter createBoxPainter([VoidCallback? onChanged]) =>
      _ShadowPainter(this);

  @override
  bool hitTest(Size size, Offset position, {TextDirection? textDirection}) =>
      false;
}

class _ShadowPainter extends BoxPainter {
  const _ShadowPainter(this.shadow);
  final AppSurfaceShadow shadow;

  @override
  void paint(Canvas canvas, Offset offset, ImageConfiguration configuration) {
    if (debugDisableShadows || shadow.color.a == 0) return;
    final rect = offset & configuration.size!;
    if (rect.isEmpty) return;
    final outline = shadow.borderRadius.toRRect(rect);
    // Pen's 22 and 26 blur settings fall off like Gaussian sigmas 11 and 13.
    // BoxShadow.blurRadius would broaden both tails.
    final sigma = shadow.blur / 2;
    final paint = Paint()
      ..color = shadow.color
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, sigma);
    canvas.save();
    if (shadow.borderRadius == BorderRadius.zero) {
      canvas.clipRect(rect, clipOp: ClipOp.difference);
    } else {
      canvas.clipPath(
        Path()
          ..fillType = PathFillType.evenOdd
          ..addRect(rect.inflate(4 * sigma + shadow.dy.abs()))
          ..addRRect(outline),
      );
    }
    canvas.drawRRect(outline.shift(Offset(0, shadow.dy)), paint);
    canvas.restore();
  }
}

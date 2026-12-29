import 'package:material_ui/material_ui.dart';

import '../theme/app_glyph_paths.dart';
export '../theme/app_glyph_paths.dart' show AppGlyph;

/// Approved Jelly, A1 and Lucide geometry; the host owns its action semantics.
class AppGlyphIcon extends StatelessWidget {
  const AppGlyphIcon(this.glyph, {this.size = 18, this.color, super.key});
  final AppGlyph glyph;
  final double size;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final theme = IconTheme.of(context);
    final tint =
        color ?? theme.color ?? Theme.of(context).colorScheme.onSurface;
    return ExcludeSemantics(
      child: SizedBox.square(
        dimension: size,
        child: CustomPaint(
          painter: _GlyphPainter(
            glyph,
            tint.withValues(alpha: tint.a * (theme.opacity ?? 1)),
          ),
        ),
      ),
    );
  }
}

class _GlyphPainter extends CustomPainter {
  const _GlyphPainter(this.glyph, this.color);
  final AppGlyph glyph;
  final Color color;
  @override
  void paint(Canvas canvas, Size size) {
    final edge = size.shortestSide;
    canvas.save();
    canvas.translate((size.width - edge) / 2, (size.height - edge) / 2);
    canvas.scale(edge / 672);
    final paint = Paint()..color = color;
    if (glyph == AppGlyph.lockOutline ||
        glyph == AppGlyph.layersOutline ||
        glyph == AppGlyph.send) {
      paint
        ..style = PaintingStyle.stroke
        ..strokeWidth = 56
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round;
    }
    canvas.drawPath(appGlyphPaths[glyph]!, paint);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_GlyphPainter oldDelegate) =>
      oldDelegate.glyph != glyph || oldDelegate.color != color;
}

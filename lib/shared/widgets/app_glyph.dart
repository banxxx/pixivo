import 'package:material_ui/material_ui.dart';

import '../theme/app_glyph_paths.dart';
export '../theme/app_glyph_paths.dart' show AppGlyph;

/// Existing Jelly geometry rendered as a vector and tinted by the current theme.
class AppGlyphIcon extends StatelessWidget {
  const AppGlyphIcon(this.glyph, {this.size = 18, this.color, super.key});
  final AppGlyph glyph;
  final double size;
  final Color? color;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: SizedBox.square(
      dimension: size,
      child: CustomPaint(
        painter: _GlyphPainter(
          glyph,
          color ??
              IconTheme.of(context).color ??
              Theme.of(context).colorScheme.onSurface,
        ),
      ),
    ),
  );
}

class _GlyphPainter extends CustomPainter {
  const _GlyphPainter(this.glyph, this.color);
  final AppGlyph glyph;
  final Color color;
  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 672, size.height / 672);
    canvas.drawPath(appGlyphPaths[glyph]!, Paint()..color = color);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_GlyphPainter oldDelegate) =>
      oldDelegate.glyph != glyph || oldDelegate.color != color;
}

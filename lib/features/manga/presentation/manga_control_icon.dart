import 'package:material_ui/material_ui.dart';

import 'manga_control_paths.dart';
export 'manga_control_paths.dart' show MangaControlGlyph;

/// Current manga toolbar geometry, with action semantics owned by the button.
class MangaControlIcon extends StatelessWidget {
  const MangaControlIcon(this.glyph, {this.size = 21, super.key});
  final MangaControlGlyph glyph;
  final double size;

  @override
  Widget build(BuildContext context) {
    final theme = IconTheme.of(context);
    final color = theme.color ?? Colors.white;
    return ExcludeSemantics(
      child: SizedBox.square(
        dimension: size,
        child: CustomPaint(
          painter: _ControlPainter(
            glyph,
            color.withValues(alpha: color.a * (theme.opacity ?? 1)),
          ),
        ),
      ),
    );
  }
}

class _ControlPainter extends CustomPainter {
  const _ControlPainter(this.glyph, this.color);
  final MangaControlGlyph glyph;
  final Color color;
  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    final edge = size.shortestSide;
    canvas.translate((size.width - edge) / 2, (size.height - edge) / 2);
    canvas.scale(edge / 24);
    canvas.drawPath(mangaControlPaths[glyph]!, Paint()..color = color);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_ControlPainter oldDelegate) =>
      glyph != oldDelegate.glyph || color != oldDelegate.color;
}

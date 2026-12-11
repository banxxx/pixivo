import 'package:material_ui/material_ui.dart';

import 'manga_chapter_paths.dart';
export 'manga_chapter_paths.dart' show MangaChapterGlyph;

/// Current manga chapter geometry, with action semantics owned by the button.
class MangaChapterIcon extends StatelessWidget {
  const MangaChapterIcon(this.glyph, {this.size = 20, this.color, super.key});
  final MangaChapterGlyph glyph;
  final double size;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final theme = IconTheme.of(context);
    final tint = color ?? theme.color ?? const Color(0xff2f6bff);
    return ExcludeSemantics(
      child: SizedBox.square(
        dimension: size,
        child: CustomPaint(
          painter: _ControlPainter(
            glyph,
            tint.withValues(alpha: tint.a * (theme.opacity ?? 1)),
          ),
        ),
      ),
    );
  }
}

class _ControlPainter extends CustomPainter {
  const _ControlPainter(this.glyph, this.color);
  final MangaChapterGlyph glyph;
  final Color color;
  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    final edge = size.shortestSide;
    canvas.translate((size.width - edge) / 2, (size.height - edge) / 2);
    canvas.scale(edge / 24);
    canvas.drawPath(mangaChapterPaths[glyph]!, Paint()..color = color);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_ControlPainter oldDelegate) =>
      glyph != oldDelegate.glyph || color != oldDelegate.color;
}

import 'package:material_ui/material_ui.dart';

import '../../../app/theme/app_theme.dart';
import 'manga_status_paths.dart';

/// Current Pen geometry; animation never implies measured download progress.
class MangaStatusIcon extends StatefulWidget {
  const MangaStatusIcon({required this.loading, this.size = 28, super.key});
  final bool loading;
  final double size;
  @override
  State<MangaStatusIcon> createState() => _MangaStatusIconState();
}

class _MangaStatusIconState extends State<MangaStatusIcon>
    with SingleTickerProviderStateMixin {
  late final _turn = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1200),
  );
  bool _motion = false;
  void _update() {
    if (widget.loading && _motion) {
      if (!_turn.isAnimating) _turn.repeat();
    } else {
      _turn.stop();
      _turn.value = 0;
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _motion =
        !MediaQuery.disableAnimationsOf(context) &&
        TickerMode.valuesOf(context).enabled;
    _update();
  }

  @override
  void didUpdateWidget(MangaStatusIcon oldWidget) {
    super.didUpdateWidget(oldWidget);
    _update();
  }

  @override
  void dispose() {
    _turn.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: SizedBox.square(
      dimension: widget.size,
      child: RotationTransition(
        turns: _turn,
        child: CustomPaint(
          painter: _StatusPainter(
            widget.loading,
            widget.loading
                ? (Theme.of(context).brightness == Brightness.dark
                      ? AppActionColors.of(context).onSoft
                      : AppActionColors.of(context).fill)
                : Theme.of(context).brightness == Brightness.dark
                ? AppColors.commentDarkTextMuted
                : const Color(0xffaeb5c0),
          ),
        ),
      ),
    ),
  );
}

class _StatusPainter extends CustomPainter {
  const _StatusPainter(this.loading, this.color);
  final Color color;
  final bool loading;
  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    final edge = size.shortestSide;
    canvas.translate((size.width - edge) / 2, (size.height - edge) / 2);
    canvas.scale(edge / 24);
    canvas.drawPath(
      mangaStatusPaths[loading
          ? MangaStatusGlyph.loading
          : MangaStatusGlyph.failed]!,
      Paint()..color = color,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(_StatusPainter oldDelegate) =>
      loading != oldDelegate.loading || color != oldDelegate.color;
}

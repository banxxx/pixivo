import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import 'image_motion_visibility.dart';

/// B+ v4: a decorative loading mark, never a progress estimate or error state.
/// The host owns aspect ratio and clipping. Compact marks allocate no ticker.
class AppImagePlaceholder extends StatelessWidget {
  const AppImagePlaceholder({this.animate = true, super.key});

  final bool animate;
  static const cycle = Duration(milliseconds: 3600);
  static const fade = Duration(milliseconds: 180);

  @override
  Widget build(BuildContext context) => Semantics(
    image: true,
    role: ui.SemanticsRole.loadingSpinner,
    label: context.l10n.imageLoading,
    child: ExcludeSemantics(
      child: LayoutBuilder(
        builder: (context, constraints) {
          final shortSide = math.min(
            constraints.maxWidth,
            constraints.maxHeight,
          );
          final compact = shortSide < 96;
          final dimension = compact
              ? (shortSide * .52).clamp(16.0, 40.0)
              : (shortSide * .49).clamp(58.0, 140.0);
          final dark = Theme.of(context).brightness == Brightness.dark;
          Widget mark(bool running) => RepaintBoundary(
            child: SizedBox.square(
              key: const ValueKey('image-placeholder-mark'),
              dimension: dimension,
              child: running
                  ? _SweepingMark(dark: dark)
                  : CustomPaint(
                      painter: ImagePlaceholderPainter(
                        dark: dark,
                        compact: compact,
                      ),
                    ),
            ),
          );
          return ColoredBox(
            color: Color(dark ? 0xFF232932 : 0xFFF4F5F7),
            child: Center(
              child: compact || !animate
                  ? mark(false)
                  : ImageMotionVisibility(
                      builder: (context, active) => mark(active),
                    ),
            ),
          );
        },
      ),
    ),
  );
}

class _SweepingMark extends StatefulWidget {
  const _SweepingMark({required this.dark});
  final bool dark;

  @override
  State<_SweepingMark> createState() => _SweepingMarkState();
}

class _SweepingMarkState extends State<_SweepingMark>
    with SingleTickerProviderStateMixin {
  late final _sweep = AnimationController(
    vsync: this,
    duration: AppImagePlaceholder.cycle,
  )..repeat();

  @override
  Widget build(BuildContext context) => CustomPaint(
    painter: ImagePlaceholderPainter(
      dark: widget.dark,
      compact: false,
      sweep: _sweep,
    ),
  );

  @override
  void dispose() {
    _sweep.dispose();
    super.dispose();
  }
}

/// Paths, directional masks and gradients follow the formal 3c-v4 SVG.
/// Pen's editable radial approximation has a documented material difference.
class ImagePlaceholderPainter extends CustomPainter {
  ImagePlaceholderPainter({
    required this.dark,
    required this.compact,
    this.sweep,
  }) : super(repaint: sweep);

  final bool dark;
  final bool compact;
  final Animation<double>? sweep;

  static final _stem = Path()
    ..addRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(106, 132, 68, 272),
        const Radius.circular(34),
      ),
    );
  static final _ring = Path()
    ..fillType = PathFillType.evenOdd
    ..addOval(Rect.fromCircle(center: const Offset(304, 236), radius: 112))
    ..addOval(Rect.fromCircle(center: const Offset(304, 236), radius: 60));

  @override
  void paint(Canvas canvas, Size size) {
    final light = Color(dark ? 0xFF3E444D : 0xFFECEEF1);
    final face = Color(dark ? 0xFF39404A : 0xFFE8EAEE);
    final mid = Color(dark ? 0xFF343B46 : 0xFFE3E6EA);
    final low = Color(dark ? 0xFF303742 : 0xFFDDE1E6);
    final shade = Color(dark ? 0xFF252D38 : 0xFFD5DAE2);
    final edge = Color(dark ? 0xFF2C3440 : 0xFFD7DCE4);
    canvas.save();
    if (compact) {
      canvas.scale(size.width / 348, size.height / 348);
      canvas.translate(-82, -82);
    } else {
      canvas.scale(size.width / 200, size.height / 200);
      canvas.translate(18.08, 18.08);
      canvas.scale(.32);
    }
    canvas.drawPath(
      _stem,
      Paint()
        ..shader = ui.Gradient.linear(
          Offset.zero,
          const Offset(.95, 1),
          [light, face, mid],
          [0, .42, 1],
          TileMode.clamp,
          (Matrix4.identity()
                ..translateByDouble(106, 132, 0, 1)
                ..scaleByDouble(68, 272, 1, 1))
              .storage,
        ),
    );
    canvas.drawPath(
      _ring,
      Paint()
        ..shader = ui.Gradient.linear(
          const Offset(218.88, 135.2),
          const Offset(389.12, 348),
          [light, face, mid, low],
          [0, .34, .73, 1],
        ),
    );
    canvas.save();
    canvas.clipPath(_ring);
    const bounds = Rect.fromLTWH(192, 124, 224, 224);
    void radial(
      double radius,
      Color color,
      List<double> alpha,
      List<double> stops,
    ) {
      canvas.drawRect(
        bounds,
        Paint()
          ..shader = ui.Gradient.radial(
            const Offset(304, 236),
            radius,
            alpha.map((a) => color.withValues(alpha: a)).toList(),
            stops,
          ),
      );
    }

    void direction(
      Offset start,
      Offset end,
      List<double> alpha,
      List<double> stops,
    ) {
      canvas.drawRect(
        bounds,
        Paint()
          ..blendMode = BlendMode.dstIn
          ..shader = ui.Gradient.linear(
            start,
            end,
            alpha.map((a) => Colors.white.withValues(alpha: a)).toList(),
            stops,
          ),
      );
    }

    canvas.saveLayer(bounds, Paint());
    radial(68, shade, [.24, .10, 0], [60 / 68, 64 / 68, 1]);
    radial(112, light, [0, .12, .42], [.93, .98, 1]);
    direction(
      const Offset(241, 158),
      const Offset(358, 313),
      [1, 184 / 255, 0],
      [0, .48, .85],
    );
    canvas.restore();
    canvas.saveLayer(bounds, Paint());
    radial(112, edge, [0, .18], [.95, 1]);
    radial(64, light, [.28, 0], [60 / 64, 1]);
    direction(
      const Offset(228, 154),
      const Offset(367, 330),
      [0, 40 / 255, 1],
      [0, .48, 1],
    );
    canvas.restore();
    canvas.restore();
    canvas.restore();

    final phase = sweep?.value;
    if (phase == null || compact || phase <= .18 || phase >= .72) return;
    // CSS percentages are relative to the band width, not the mark width.
    final t = Curves.easeInOut.transform((phase - .18) / .54);
    final band = size.width * .75;
    final left = band * (-1.6 + 3.4 * t);
    final rect = Rect.fromLTWH(
      left,
      -size.height * .08,
      band,
      size.height * 1.16,
    );
    final scale = size.width / 200 * .32;
    final matrix = Matrix4.identity()
      ..translateByDouble(
        size.width * 18.08 / 200,
        size.height * 18.08 / 200,
        0,
        1,
      )
      ..scaleByDouble(scale, scale, 1, 1);
    final mask = Path()
      ..addPath(_stem, Offset.zero)
      ..addPath(_ring, Offset.zero);
    mask.fillType = PathFillType.evenOdd;
    canvas.save();
    canvas.clipPath(mask.transform(matrix.storage));
    final angle = 10 * math.pi / 180;
    final vector = Offset(math.cos(angle), math.sin(angle));
    final length = rect.width * vector.dx + rect.height * vector.dy;
    final half = vector * (length / 2);
    final opacity = dark ? .035 : .28;
    canvas.drawRect(
      rect,
      Paint()
        ..shader = ui.Gradient.linear(
          rect.center - half,
          rect.center + half,
          [
            0.0,
            26 / 255,
            217 / 255,
            26 / 255,
            0.0,
          ].map((a) => Colors.white.withValues(alpha: a * opacity)).toList(),
          [.05, .22, .5, .78, .95],
        ),
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(ImagePlaceholderPainter oldDelegate) =>
      dark != oldDelegate.dark ||
      compact != oldDelegate.compact ||
      sweep != oldDelegate.sweep;
}

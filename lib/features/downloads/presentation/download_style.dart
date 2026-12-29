import 'package:material_ui/material_ui.dart';

import '../../../app/theme/app_theme.dart';

/// Storage compares the two labeled amounts only. It is not a device quota.
double? downloadStorageShare(int used, int? available) {
  if (used <= 0 || available == null || available < 0) return null;
  return used / (used.toDouble() + available);
}

abstract final class DownloadStyle {
  static bool dark(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark;
  static Color panel(BuildContext context) =>
      dark(context) ? AppColors.commentDarkSurface : const Color(0xFFF6F7F9);
  static Color muted(BuildContext context) =>
      dark(context) ? AppColors.commentDarkTextMuted : AppColors.muted;
  static Color danger(BuildContext context) =>
      dark(context) ? const Color(0xFFBA3041) : const Color(0xFFFF4D4F);
  static Color warning(BuildContext context) =>
      dark(context) ? const Color(0xFFFF9FA5) : const Color(0xFFB42A36);
  static Color warningSurface(BuildContext context) =>
      dark(context) ? const Color(0xFF3B232B) : const Color(0xFFFFECEC);
  static Color scrim(BuildContext context) =>
      dark(context) ? const Color(0x40000000) : const Color(0x191B2230);
  static Color track(BuildContext context) =>
      dark(context) ? const Color(0xFF2C313A) : const Color(0xFFEDF0F4);

  static CheckboxThemeData checks(BuildContext context) {
    final colors = AppActionColors.of(context);
    return Theme.of(context).checkboxTheme.copyWith(
      fillColor: WidgetStateProperty.resolveWith(
        (states) =>
            states.contains(WidgetState.selected) &&
                !states.contains(WidgetState.disabled)
            ? colors.fill
            : null,
      ),
      checkColor: WidgetStatePropertyAll(colors.onFill),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
      side: BorderSide(color: muted(context), width: 1.5),
    );
  }
}

enum DownloadSymbol { drive, folder, missing }

class DownloadSymbolIcon extends StatelessWidget {
  const DownloadSymbolIcon(
    this.symbol, {
    required this.size,
    required this.color,
    super.key,
  });
  final DownloadSymbol symbol;
  final double size;
  final Color color;
  @override
  Widget build(BuildContext context) => CustomPaint(
    size: Size.square(size),
    painter: _DownloadPainter(symbol, color),
  );
}

class _DownloadPainter extends CustomPainter {
  const _DownloadPainter(this.symbol, this.color);
  final DownloadSymbol symbol;
  final Color color;
  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.shortestSide / 24);
    final pen = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.8
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final path = Path();
    switch (symbol) {
      case DownloadSymbol.drive:
        path
          ..moveTo(2, 12)
          ..lineTo(5.4, 5.4)
          ..quadraticBezierTo(5.9, 4, 7.6, 4)
          ..lineTo(16.4, 4)
          ..quadraticBezierTo(18.1, 4, 18.6, 5.4)
          ..lineTo(22, 12)
          ..addRRect(
            RRect.fromRectAndRadius(
              const Rect.fromLTRB(2, 11, 22, 20),
              const Radius.circular(2),
            ),
          );
        for (final x in [6.0, 10.0]) {
          canvas.drawCircle(Offset(x, 15.5), 1.1, Paint()..color = color);
        }
      case DownloadSymbol.folder:
        path
          ..moveTo(4, 3)
          ..lineTo(9, 3)
          ..lineTo(12, 6)
          ..lineTo(20, 6)
          ..quadraticBezierTo(22, 6, 22, 8)
          ..lineTo(22, 19)
          ..quadraticBezierTo(22, 21, 20, 21)
          ..lineTo(4, 21)
          ..quadraticBezierTo(2, 21, 2, 19)
          ..lineTo(2, 5)
          ..quadraticBezierTo(2, 3, 4, 3)
          ..close();
      case DownloadSymbol.missing:
        path
          ..moveTo(14, 2)
          ..lineTo(20, 8)
          ..lineTo(20, 20)
          ..quadraticBezierTo(20, 22, 18, 22)
          ..lineTo(6, 22)
          ..quadraticBezierTo(4, 22, 4, 20)
          ..lineTo(4, 4)
          ..quadraticBezierTo(4, 2, 6, 2)
          ..close()
          ..moveTo(14, 2)
          ..lineTo(14, 8)
          ..lineTo(20, 8)
          ..moveTo(10, 12)
          ..lineTo(14, 16)
          ..moveTo(14, 12)
          ..lineTo(10, 16);
    }
    canvas.drawPath(path, pen);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_DownloadPainter old) =>
      old.color != color || old.symbol != symbol;
}

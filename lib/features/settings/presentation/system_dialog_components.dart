import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../shared/theme/app_press.dart';
import '../../../shared/widgets/app_frosted_modal_surface.dart';

class SystemDialogFrame extends StatelessWidget {
  const SystemDialogFrame({
    required this.name,
    required this.width,
    required this.height,
    required this.padding,
    required this.child,
    this.elevatedFrost = false,
    super.key,
  });
  final String name;
  final double width, height, padding;
  final Widget child;
  final bool elevatedFrost;
  @override
  Widget build(BuildContext context) {
    final safe = MediaQuery.viewPaddingOf(context);
    return Padding(
      padding: EdgeInsets.symmetric(
        horizontal: math.max(safe.left, safe.right),
        vertical: math.max(safe.top, safe.bottom),
      ),
      child: Dialog(
        backgroundColor: Colors.transparent,
        elevation: 0,
        insetPadding: const EdgeInsets.symmetric(horizontal: 25, vertical: 24),
        constraints: BoxConstraints(maxWidth: width),
        child: AppFrostedModalSurface(
          elevatedFrost: elevatedFrost,
          child: SingleChildScrollView(
            child: ConstrainedBox(
              key: ValueKey(name),
              constraints: BoxConstraints(minHeight: height),
              child: Padding(padding: EdgeInsets.all(padding), child: child),
            ),
          ),
        ),
      ),
    );
  }
}

class SystemDialogActions extends StatelessWidget {
  const SystemDialogActions({
    required this.name,
    required this.cancelLabel,
    required this.confirmLabel,
    required this.onCancel,
    required this.onConfirm,
    this.secondaryColor,
    this.height = 50,
    this.gap = 12,
    this.fontSize = 14,
    this.confirmIcon,
    this.iconGap = 4,
    this.confirmWeight = FontWeight.w400,
    super.key,
  });
  final String name, cancelLabel, confirmLabel;
  final VoidCallback? onCancel, onConfirm;
  final double height, gap, fontSize;
  final Widget? confirmIcon;
  final double iconGap;
  final FontWeight confirmWeight;
  final Color? secondaryColor;
  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    Widget button(bool primary) => FilledButton(
      key: ValueKey('$name-${primary ? 'confirm' : 'cancel'}'),
      onPressed: primary ? onConfirm : onCancel,
      style: FilledButton.styleFrom(
        minimumSize: Size.fromHeight(height),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
        backgroundColor: primary
            ? colors.primary
            : secondaryColor ??
                  (colors.brightness == Brightness.light
                      ? const Color(0xFFF6F7F9)
                      : colors.surfaceContainerHighest),
        foregroundColor: primary
            ? colors.onPrimary
            : fontSize == 12
            ? colors.onSurfaceVariant
            : colors.onSurface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        textStyle: TextStyle(
          fontFamily: 'Noto Sans SC',
          fontSize: fontSize,
          height: 20 / 14,
          fontWeight: primary ? confirmWeight : FontWeight.w400,
        ),
      ).withoutPressOverlay(),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          if (primary && confirmIcon != null) ...[
            confirmIcon!,
            SizedBox(width: iconGap),
          ],
          Flexible(
            child: Text(
              primary ? confirmLabel : cancelLabel,
              textAlign: TextAlign.center,
            ),
          ),
        ],
      ),
    );
    return MediaQuery.textScalerOf(context).scale(fontSize) > fontSize * 1.5
        ? Column(
            key: ValueKey('$name-actions'),
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              button(false),
              SizedBox(height: gap),
              button(true),
            ],
          )
        : Row(
            key: ValueKey('$name-actions'),
            children: [
              Expanded(child: button(false)),
              SizedBox(width: gap),
              Expanded(child: button(true)),
            ],
          );
  }
}

class SystemDialogTitle extends StatelessWidget {
  const SystemDialogTitle(
    this.title, {
    this.weight = FontWeight.w400,
    super.key,
  });
  final FontWeight weight;
  final String title;
  @override
  Widget build(BuildContext context) => Semantics(
    namesRoute: true,
    header: true,
    child: Text(
      title,
      textAlign: TextAlign.center,
      style: TextStyle(fontSize: 20, height: 29 / 20, fontWeight: weight),
    ),
  );
}

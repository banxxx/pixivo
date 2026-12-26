import 'package:material_ui/material_ui.dart';

import '../theme/app_motion.dart';
import '../theme/app_press.dart';

ButtonStyle appSheetButtonStyle(
  BuildContext context, {
  bool secondary = false,
}) => TextButton.styleFrom(
  minimumSize: const Size(48, 48),
  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
  textStyle: TextStyle(
    fontWeight: secondary ? FontWeight.w400 : FontWeight.w600,
    fontFamily: 'Noto Sans SC',
    fontSize: 12,
    height: 17 / 12,
  ),
  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
  backgroundColor: secondary
      ? Theme.of(context).colorScheme.surfaceContainerLow
      : null,
  foregroundColor: secondary
      ? Theme.of(context).colorScheme.onSurfaceVariant
      : null,
).withoutPressOverlay();

/// T1.2 and U2.6 use a dark, semibold label on the secondary surface.
ButtonStyle appSheetStrongSecondaryStyle(BuildContext context) {
  final colors = Theme.of(context).colorScheme;
  return appSheetButtonStyle(context).copyWith(
    backgroundColor: WidgetStatePropertyAll(colors.surfaceContainerLow),
    foregroundColor: WidgetStateProperty.resolveWith(
      (states) =>
          states.contains(WidgetState.disabled) ? null : colors.onSurface,
    ),
  );
}

enum AppButtonVariant { primary, secondary, danger, text }

/// Native focus, keyboard and semantics with one place for product variants.
class AppButton extends StatelessWidget {
  const AppButton({
    required this.child,
    required this.onPressed,
    this.variant = AppButtonVariant.primary,
    this.busy = false,
    super.key,
  });

  final Widget child;
  final VoidCallback? onPressed;
  final AppButtonVariant variant;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final motion = AppMotion.of(context);
    final style = ButtonStyle(
      animationDuration: motion.resolve(context, motion.feedback),
    );
    final callback = busy ? null : onPressed;
    final button = switch (variant) {
      AppButtonVariant.primary => FilledButton(
        onPressed: callback,
        style: style,
        child: child,
      ),
      AppButtonVariant.secondary => OutlinedButton(
        onPressed: callback,
        style: style,
        child: child,
      ),
      AppButtonVariant.text => TextButton(
        onPressed: callback,
        style: style,
        child: child,
      ),
      AppButtonVariant.danger => FilledButton(
        onPressed: callback,
        style: style.copyWith(
          backgroundColor: WidgetStateProperty.resolveWith(
            (states) =>
                states.contains(WidgetState.disabled) ? null : colors.error,
          ),
          foregroundColor: WidgetStateProperty.resolveWith(
            (states) =>
                states.contains(WidgetState.disabled) ? null : colors.onError,
          ),
        ),
        child: child,
      ),
    };
    return Semantics(liveRegion: busy, child: button);
  }
}

import 'package:material_ui/material_ui.dart';

/// Touch feedback comes from the action itself. Keep hover and keyboard focus.
WidgetStateProperty<Color?> appPressOverlay([
  WidgetStateProperty<Color?>? fallback,
]) => WidgetStateProperty.resolveWith((states) {
  if (states.contains(WidgetState.pressed) ||
      states.contains(WidgetState.dragged)) {
    return Colors.transparent;
  }
  return fallback?.resolve(states);
});

extension AppButtonPress on ButtonStyle {
  /// styleFrom(foregroundColor: ...) creates its own overlay ahead of the theme.
  ButtonStyle withoutPressOverlay() =>
      copyWith(overlayColor: appPressOverlay(overlayColor));
}

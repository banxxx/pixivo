import 'package:material_ui/material_ui.dart';

import '../../app/theme/app_theme.dart';
import 'app_icon_palette.dart';
import 'app_surfaces.dart';
import 'artwork_action_theme.dart';

/// Keep the settings palette above the route so dialogs inherit its scrim,
/// typography and the same distinction between text accents and solid fills.
class SettingsTheme extends StatelessWidget {
  const SettingsTheme({required this.child, super.key})
    : _panelEdge = const Color(0x1FFFFFFF);
  const SettingsTheme.information({required this.child, super.key})
    : _panelEdge = const Color(0x14FFFFFF);
  final Color _panelEdge;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    // Keep the same widget hierarchy while switching appearance so the
    // route retains its scroll position and outstanding save state.
    final theme = ArtworkActionTheme.resolve(context);
    if (theme.brightness == Brightness.light) {
      return Theme(data: theme, child: child);
    }
    final actions = AppActionColors.of(context);
    final palette = AppIconPalette.of(context).withDarkNavigationTiles(
      accent: actions.onSoft,
      accentBackground: actions.soft,
    );
    return Theme(
      data: theme.copyWith(
        textTheme: theme.textTheme.copyWith(
          bodySmall: theme.textTheme.bodySmall!.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        colorScheme: theme.colorScheme.copyWith(
          onPrimaryContainer: actions.onSoft,
          error: const Color(0xFFFF858C),
          errorContainer: const Color(0xFF3B232B),
        ),
        extensions: [
          ...theme.extensions.values,
          theme.extension<AppSurfaces>()!.copyWith(
            panelEdge: _panelEdge,
            scrim: ArtworkActionTheme.scrim(context),
          ),
          palette.copyWith(
            tones: {
              ...palette.tones,
              AppIconTone.rose: (
                foreground: const Color(0xFFFF3E3E),
                background: const Color(0xFF38262F),
              ),
              AppIconTone.amber: (
                foreground: const Color(0xFFE6BC6D),
                background: const Color(0xFF353024),
              ),
              AppIconTone.danger: (
                foreground: const Color(0xFFFF858C),
                background: const Color(0xFF3B232B),
              ),
            },
          ),
        ],
      ),
      child: child,
    );
  }

  /// Mirror and translation forms use the same focus treatment. Search
  /// and secondary header rows sit on a quieter inset surface.
  static InputDecoration field(
    BuildContext context, {
    bool mirror = false,
    bool inset = false,
    double height = 48,
  }) {
    final colors = Theme.of(context).colorScheme;
    final dark = colors.brightness == Brightness.dark;
    final edge = OutlineInputBorder(
      borderRadius: BorderRadius.circular(mirror ? 14 : 12),
      borderSide: dark && !inset
          ? const BorderSide(color: AppColors.commentInputDarkEdge)
          : BorderSide.none,
    );
    return InputDecoration(
      filled: true,
      isDense: true,
      fillColor: dark
          ? (inset
                ? AppColors.commentDarkSurface
                : AppColors.commentInputDarkBackground)
          : (mirror ? const Color(0xFFF3F5F8) : const Color(0xFFF6F7F9)),
      contentPadding: EdgeInsets.symmetric(
        horizontal: mirror ? 14 : 12,
        vertical: (height - 20) / 2,
      ),
      border: edge,
      enabledBorder: edge,
      disabledBorder: edge,
      focusedBorder: edge.copyWith(
        borderSide: BorderSide(
          color: AppActionColors.of(context).onSoft,
          width: 1.5,
        ),
      ),
    );
  }
}

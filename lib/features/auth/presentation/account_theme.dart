import 'package:material_ui/material_ui.dart';

import '../../../app/theme/app_theme.dart';
import '../../../shared/theme/app_icon_palette.dart';
import '../../../shared/theme/app_surfaces.dart';
import '../../../shared/theme/artwork_action_theme.dart';

/// Account and profile routes share the action palette. Cards inside the
/// account sheet are raised above the modal, unlike panels on the page.
class AccountTheme extends StatelessWidget {
  const AccountTheme({required this.child, this.sheet = false, super.key});

  final Widget child;
  final bool sheet;
  static const raised = Color(0xFF2B3340);

  @override
  Widget build(BuildContext context) {
    if (Theme.of(context).brightness == Brightness.light) return child;
    return ArtworkActionTheme(child: Builder(builder: _buildDark));
  }

  Widget _buildDark(BuildContext context) {
    final theme = Theme.of(context);
    final actions = AppActionColors.of(context);
    final palette = AppIconPalette.of(context).withDarkNavigationTiles(
      accent: actions.onSoft,
      accentBackground: actions.soft,
    );
    final colors = theme.colorScheme.copyWith(
      surfaceContainerHighest: AppColors.commentDarkRaisedSurface,
      onPrimaryContainer: actions.onSoft,
      error: const Color(0xFFFF858C),
      errorContainer: const Color(0xFF3B232B),
    );
    return Theme(
      data: theme.copyWith(
        colorScheme: colors,
        extensions: [
          ...theme.extensions.values,
          AppSurfaces.of(context).copyWith(
            panel: sheet ? raised.withAlpha(0xE6) : AppSurfaces.darkGlass,
            panelShadow: sheet ? AppSurfaces.darkRaisedShadow : null,
            panelEdge: const Color(0x1FFFFFFF),
            scrim: const Color(0x8F000000),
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
              AppIconTone.neutral: (
                foreground: const Color(0xFF8792A4),
                background: AppColors.commentDarkSurface,
              ),
              AppIconTone.danger: (
                foreground: colors.error,
                background: colors.errorContainer,
              ),
            },
          ),
        ],
      ),
      child: child,
    );
  }
}

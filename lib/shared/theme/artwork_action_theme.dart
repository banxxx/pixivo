import 'package:material_ui/material_ui.dart';

import '../../app/theme/app_theme.dart';
import 'app_surfaces.dart';

/// Shared by artwork actions and the bookmark settings they open.
/// Keep filled controls separate from the brighter accent used for text.
class ArtworkActionTheme extends StatelessWidget {
  const ArtworkActionTheme({required this.child, super.key});
  final Widget child;

  static Color scrim(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark
      ? const Color(0x8F000000)
      : AppSurfaces.of(context).scrim;

  @override
  Widget build(BuildContext context) {
    if (Theme.of(context).brightness == Brightness.light) return child;
    return Theme(data: resolve(context), child: child);
  }

  static ThemeData resolve(BuildContext context) {
    final theme = Theme.of(context);
    if (theme.brightness == Brightness.light) return theme;
    final actions = AppActionColors.of(context);
    final colors = theme.colorScheme.copyWith(
      surface: AppColors.darkBackground,
      onSurface: AppColors.commentDarkText,
      onSurfaceVariant: AppColors.commentDarkTextSecondary,
      surfaceContainerLow: AppColors.commentDarkSurface,
      surfaceContainerHigh: AppColors.commentDarkRaisedSurface,
      surfaceContainerHighest: AppColors.commentDarkBorder,
      outline: AppColors.commentDarkTextMuted,
      outlineVariant: AppColors.commentDarkBorder,
      primaryContainer: actions.soft,
      primary: actions.fill,
      onPrimary: actions.onFill,
    );
    return theme.copyWith(
      colorScheme: colors,
      scaffoldBackgroundColor: colors.surface,
      iconTheme: theme.iconTheme.copyWith(color: colors.onSurface),
      appBarTheme: theme.appBarTheme.copyWith(
        backgroundColor: colors.surface,
        foregroundColor: colors.onSurface,
        iconTheme: theme.iconTheme.copyWith(color: colors.onSurface),
      ),
      textTheme: theme.textTheme.apply(
        bodyColor: colors.onSurface,
        displayColor: colors.onSurface,
      ),
      textButtonTheme: TextButtonThemeData(
        style: theme.textButtonTheme.style?.copyWith(
          foregroundColor: WidgetStateProperty.resolveWith(
            (states) =>
                states.contains(WidgetState.disabled) ? null : actions.onSoft,
          ),
        ),
      ),
      dividerTheme: theme.dividerTheme.copyWith(color: colors.outlineVariant),
      extensions: [
        ...theme.extensions.values,
        AppSurfaces.of(context).copyWith(
          panel: AppSurfaces.darkGlass,
          panelEdge: const Color(0x14FFFFFF),
        ),
      ],
    );
  }
}

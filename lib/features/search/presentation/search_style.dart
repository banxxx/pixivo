import 'package:material_ui/material_ui.dart';

import '../../discover/presentation/ranking_colors.dart';

Color searchMuted(ColorScheme colors) => colors.brightness == Brightness.dark
    ? const Color(0xFF7F8A9D)
    : const Color(0xFFA7ADB7);

ThemeData searchTheme(BuildContext context, {bool sheet = false}) {
  final theme = Theme.of(context);
  if (theme.brightness == Brightness.light) return theme;
  final palette = rankingColors(context);
  final colors = palette.copyWith(
    primaryContainer: palette.rankingSelected,
    onPrimaryContainer: palette.primary,
    error: const Color(0xFFFF858C),
    errorContainer: const Color(0xFF3B232B),
  );
  return theme.copyWith(
    colorScheme: colors,
    filledButtonTheme: sheet
        ? FilledButtonThemeData(
            style: FilledButton.styleFrom(
              backgroundColor: palette.rankingAction,
              foregroundColor: palette.onRankingAction,
            ).merge(theme.filledButtonTheme.style),
          )
        : theme.filledButtonTheme,
    scaffoldBackgroundColor: colors.surface,
    textTheme: theme.textTheme.apply(
      bodyColor: colors.onSurface,
      displayColor: colors.onSurface,
    ),
    dividerColor: colors.outlineVariant,
    dividerTheme: theme.dividerTheme.copyWith(color: colors.outlineVariant),
  );
}

Color searchScrim(BuildContext context) =>
    Theme.of(context).brightness == Brightness.dark
    ? const Color(0x8F000000)
    : const Color(0x5217181A);

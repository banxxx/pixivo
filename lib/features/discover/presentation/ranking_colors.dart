import 'package:material_ui/material_ui.dart';

import '../../../app/theme/app_theme.dart';

final _defaultDarkPrimary = AppTheme.dark.colorScheme.primary;

ColorScheme rankingColors(BuildContext context) {
  final scheme = Theme.of(context).colorScheme;
  if (scheme.brightness == Brightness.light) return scheme;
  final defaultAccent = scheme.primary == _defaultDarkPrimary;
  return scheme.copyWith(
    surface: const Color(0xFF101318),
    onSurface: const Color(0xFFEDF1F7),
    onSurfaceVariant: const Color(0xFFAEB8C8),
    outlineVariant: const Color(0xFF394352),
    surfaceContainerLow: const Color(0xFF1D222B),
    surfaceContainerHighest: const Color(0xFF2B323E),
    primary: defaultAccent ? const Color(0xFF89ACFF) : scheme.primary,
    primaryContainer: defaultAccent ? const Color(0xFF2F68F5) : scheme.primary,
    onPrimaryContainer: defaultAccent ? Colors.white : scheme.onPrimary,
  );
}

Color? rankingBarrierColor(BuildContext context) =>
    Theme.of(context).brightness == Brightness.dark
    ? const Color(0x8F000000)
    : null;

extension RankingPalette on ColorScheme {
  Color get rankingAction =>
      brightness == Brightness.dark ? primaryContainer : primary;
  Color get onRankingAction =>
      brightness == Brightness.dark ? onPrimaryContainer : onPrimary;
  Color get rankingSelected =>
      brightness == Brightness.dark &&
          primaryContainer == const Color(0xFF2F68F5)
      ? const Color(0xFF23365A)
      : brightness == Brightness.dark
      ? primary.withValues(alpha: .16)
      : primaryContainer;
  Color get rankingMuted =>
      brightness == Brightness.dark ? const Color(0xFF7F8A9D) : AppColors.muted;
}

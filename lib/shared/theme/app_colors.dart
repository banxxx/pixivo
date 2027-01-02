import 'package:material_ui/material_ui.dart';

abstract final class AppColors {
  static const background = Color(0xFFFFFFFF);
  static const ink = Color(0xFF17181A);
  static const secondary = Color(0xFF656D78);
  static const muted = Color(0xFFA7ADB7);
  static const line = Color(0xFFE6EAF0);
  static const accent = Color(0xFF2F6BFF);
  static const accentSoft = Color(0xFFEAF0FF);
  static const illustration = Color(0xFFF6C453);
  static const commentInputDarkBackground = Color(0xFF171C24);
  static const commentInputDarkEdge = Color(0xFF71829C);
  static const darkBackground = Color(0xFF101318);
  static const commentDarkBackground = darkBackground;
  static const commentDarkSurface = Color(0xFF1D222B);
  static const commentDarkRaisedSurface = Color(0xFF2B323E);
  static const commentDarkText = Color(0xFFEDF1F7);
  static const commentDarkTextSecondary = Color(0xFFAEB8C8);
  static const commentDarkTextMuted = Color(0xFF7F8A9D);
  static const commentDarkBorder = Color(0xFF394352);
  static const darkAccent = Color(0xFF89ACFF);
  static const darkAccentSoft = Color(0xFF23365A);
  static const commentDarkAccent = darkAccent;
  static const commentDarkAccentSoft = darkAccentSoft;
  static const commentMutedIcon = Color(0xFFA7ADB7);

  static Color commentMutedIconFor(Brightness brightness) =>
      brightness == Brightness.dark ? commentDarkTextMuted : commentMutedIcon;
}

/// Reviewed foreground pairs for compact actions and metadata badges.
/// Custom accent themes keep both foregrounds from the generated scheme.
class AppActionColors extends ThemeExtension<AppActionColors> {
  const AppActionColors(this.fill, this.onFill, this.soft, this.onSoft);

  final Color fill, onFill, soft, onSoft;

  static const light = AppActionColors(
    AppColors.accent,
    Colors.white,
    AppColors.accentSoft,
    AppColors.accent,
  );
  static const dark = AppActionColors(
    Color(0xFF2F68F5),
    Colors.white,
    AppColors.darkAccentSoft,
    AppColors.darkAccent,
  );

  factory AppActionColors.fromScheme(ColorScheme colors) => AppActionColors(
    colors.primary,
    colors.onPrimary,
    colors.primaryContainer,
    colors.onPrimaryContainer,
  );

  static AppActionColors of(BuildContext context) {
    final theme = Theme.of(context);
    return theme.extension<AppActionColors>() ??
        AppActionColors.fromScheme(theme.colorScheme);
  }

  @override
  AppActionColors copyWith({
    Color? fill,
    Color? onFill,
    Color? soft,
    Color? onSoft,
  }) => AppActionColors(
    fill ?? this.fill,
    onFill ?? this.onFill,
    soft ?? this.soft,
    onSoft ?? this.onSoft,
  );

  @override
  AppActionColors lerp(AppActionColors? other, double t) {
    if (other == null) return this;
    return AppActionColors(
      Color.lerp(fill, other.fill, t)!,
      Color.lerp(onFill, other.onFill, t)!,
      Color.lerp(soft, other.soft, t)!,
      Color.lerp(onSoft, other.onSoft, t)!,
    );
  }
}

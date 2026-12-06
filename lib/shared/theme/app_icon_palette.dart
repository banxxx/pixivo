import 'package:material_ui/material_ui.dart';

enum AppIconTone {
  sage,
  violet,
  green,
  sky,
  accent,
  amber,
  rose,
  coral,
  neutral,
  danger,
}

typedef AppIconColors = ({Color foreground, Color background});

class AppIconPalette extends ThemeExtension<AppIconPalette> {
  const AppIconPalette(this.tones);
  final Map<AppIconTone, AppIconColors> tones;

  factory AppIconPalette.fromScheme(ColorScheme colors) {
    const light = <AppIconTone, AppIconColors>{
      AppIconTone.danger: (
        foreground: Color(0xFFFF4D4F),
        background: Color(0xFFFDECEC),
      ),
      AppIconTone.neutral: (
        foreground: Color(0xFF8792A4),
        background: Color(0xFFF0F3F8),
      ),
      AppIconTone.rose: (
        foreground: Color(0xFFFF3E3E),
        background: Color(0xFFFDECEF),
      ),
      AppIconTone.coral: (
        foreground: Color(0xFFD95F4B),
        background: Color(0xFFFDECEF),
      ),
      AppIconTone.sage: (
        foreground: Color(0xFF5E8A53),
        background: Color(0xFFEEF5EA),
      ),
      AppIconTone.violet: (
        foreground: Color(0xFF7A5AF8),
        background: Color(0xFFF1EDFF),
      ),
      AppIconTone.green: (
        foreground: Color(0xFF2E9E6B),
        background: Color(0xFFE8F6EE),
      ),
      AppIconTone.sky: (
        foreground: Color(0xFF3F8391),
        background: Color(0xFFEAF5F7),
      ),
      AppIconTone.amber: (
        foreground: Color(0xFFB07A12),
        background: Color(0xFFFFF6DE),
      ),
    };
    return AppIconPalette({
      for (final entry in light.entries)
        entry.key: colors.brightness == Brightness.light
            ? entry.value
            : (
                foreground: Color.lerp(
                  entry.value.foreground,
                  Colors.white,
                  .45,
                )!,
                background: Color.alphaBlend(
                  entry.value.foreground.withValues(alpha: .18),
                  colors.surface,
                ),
              ),
      AppIconTone.accent: (
        foreground: colors.primary,
        background: colors.primaryContainer,
      ),
    });
  }

  static AppIconPalette of(BuildContext context) =>
      Theme.of(context).extension<AppIconPalette>() ??
      AppIconPalette.fromScheme(Theme.of(context).colorScheme);

  @override
  AppIconPalette copyWith({Map<AppIconTone, AppIconColors>? tones}) =>
      AppIconPalette(tones ?? this.tones);

  @override
  AppIconPalette lerp(covariant AppIconPalette? other, double t) =>
      other == null
      ? this
      : AppIconPalette({
          for (final tone in AppIconTone.values)
            tone: (
              foreground: Color.lerp(
                tones[tone]!.foreground,
                other.tones[tone]!.foreground,
                t,
              )!,
              background: Color.lerp(
                tones[tone]!.background,
                other.tones[tone]!.background,
                t,
              )!,
            ),
        });
}

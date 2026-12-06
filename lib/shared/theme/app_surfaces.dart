import 'dart:ui' show lerpDouble;

import 'package:material_ui/material_ui.dart';

/// Surface roles can change without adding theme branches to feature pages.
class AppSurfaces extends ThemeExtension<AppSurfaces> {
  const AppSurfaces({
    required this.panel,
    required this.modal,
    required this.navigation,
    required this.scrim,
    this.navigationBlur = 28,
    this.panelBlur = 20,
    this.panelEdge = const Color(0xFFFFFFFF),
    this.panelHighlights = const [
      Color(0x80FFFFFF),
      Color(0x18FFFFFF),
      Color(0x14D5DCE5),
    ],
    this.panelShadow = const Color(0x0629313D),
    this.heroShadow = const Color(0x0829313D),
    this.navigationInactive = const Color(0xFF77797E),
    this.panelNoise = .0008,
  });

  factory AppSurfaces.fromScheme(ColorScheme colors) => AppSurfaces(
    panel: colors.brightness == Brightness.light
        ? const Color(0xE6FFFFFF)
        : colors.surfaceContainerLow.withValues(alpha: .94),
    modal: colors.surface,
    navigation: colors.surface.withValues(alpha: .9),
    scrim: const Color(0x5217181A),
    panelEdge: colors.brightness == Brightness.light
        ? Colors.white
        : colors.onSurface.withValues(alpha: .08),
    panelHighlights: colors.brightness == Brightness.light
        ? const [Color(0x80FFFFFF), Color(0x18FFFFFF), Color(0x14D5DCE5)]
        : [
            colors.onSurface.withValues(alpha: .025),
            Colors.transparent,
            Colors.black.withValues(alpha: .04),
          ],
    panelShadow: colors.brightness == Brightness.light
        ? const Color(0x0629313D)
        : Colors.black.withValues(alpha: .12),
    heroShadow: colors.brightness == Brightness.light
        ? const Color(0x0829313D)
        : Colors.black.withValues(alpha: .16),
    navigationInactive: colors.brightness == Brightness.light
        ? const Color(0xFF77797E)
        : colors.onSurfaceVariant,
  );

  final Color panel, modal, navigation, scrim;
  final double navigationBlur;
  final double panelBlur;
  final Color panelEdge, panelShadow;
  final Color heroShadow, navigationInactive;
  final double panelNoise;
  final List<Color> panelHighlights;

  static AppSurfaces of(BuildContext context) =>
      Theme.of(context).extension<AppSurfaces>() ??
      AppSurfaces.fromScheme(Theme.of(context).colorScheme);

  @override
  AppSurfaces copyWith({
    Color? panel,
    Color? modal,
    Color? navigation,
    Color? scrim,
    double? navigationBlur,
    double? panelBlur,
    Color? panelEdge,
    Color? panelShadow,
    Color? heroShadow,
    Color? navigationInactive,
    double? panelNoise,
    List<Color>? panelHighlights,
  }) => AppSurfaces(
    panel: panel ?? this.panel,
    modal: modal ?? this.modal,
    navigation: navigation ?? this.navigation,
    scrim: scrim ?? this.scrim,
    navigationBlur: navigationBlur ?? this.navigationBlur,
    panelBlur: panelBlur ?? this.panelBlur,
    panelEdge: panelEdge ?? this.panelEdge,
    panelShadow: panelShadow ?? this.panelShadow,
    heroShadow: heroShadow ?? this.heroShadow,
    navigationInactive: navigationInactive ?? this.navigationInactive,
    panelNoise: panelNoise ?? this.panelNoise,
    panelHighlights: panelHighlights ?? this.panelHighlights,
  );

  @override
  AppSurfaces lerp(covariant AppSurfaces? other, double t) {
    if (other == null) return this;
    return AppSurfaces(
      panel: Color.lerp(panel, other.panel, t)!,
      modal: Color.lerp(modal, other.modal, t)!,
      navigation: Color.lerp(navigation, other.navigation, t)!,
      scrim: Color.lerp(scrim, other.scrim, t)!,
      navigationBlur: lerpDouble(navigationBlur, other.navigationBlur, t)!,
      panelBlur: lerpDouble(panelBlur, other.panelBlur, t)!,
      panelEdge: Color.lerp(panelEdge, other.panelEdge, t)!,
      panelShadow: Color.lerp(panelShadow, other.panelShadow, t)!,
      heroShadow: Color.lerp(heroShadow, other.heroShadow, t)!,
      navigationInactive: Color.lerp(
        navigationInactive,
        other.navigationInactive,
        t,
      )!,
      panelNoise: lerpDouble(panelNoise, other.panelNoise, t)!,
      panelHighlights: [
        for (var i = 0; i < 3; i++)
          Color.lerp(panelHighlights[i], other.panelHighlights[i], t)!,
      ],
    );
  }
}

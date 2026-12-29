import 'dart:ui' show lerpDouble;

import 'package:material_ui/material_ui.dart';

/// Surface roles can change without adding theme branches to feature pages.
class AppSurfaces extends ThemeExtension<AppSurfaces> {
  static const _lightPanelShadow = Color(0x0529313D);
  static const _lightHeroShadow = Color(0x0629313D);
  static const darkGlass = Color(0xF2202630);
  static const darkRaisedShadow = Color(0x38000000);

  const AppSurfaces({
    required this.panel,
    required this.modal,
    required this.navigation,
    required this.scrim,
    this.navigationBlur = 28,
    this.panelBlur = 20,
    this.panelEdge = const Color(0xFFFFFFFF),
    this.panelShadow = _lightPanelShadow,
    this.heroShadow = _lightHeroShadow,
    this.navigationShadow = const Color(0x0629313D),
    this.navigationInactive = const Color(0xFF77797E),
  });

  factory AppSurfaces.fromScheme(ColorScheme colors) => AppSurfaces(
    panel: colors.brightness == Brightness.light
        ? const Color(0xE6FFFFFF)
        : colors.surfaceContainerLow.withValues(alpha: .94),
    modal: colors.surface,
    navigation: colors.brightness == Brightness.light
        ? colors.surface.withValues(alpha: .9)
        : darkGlass,
    scrim: const Color(0x5217181A),
    panelEdge: colors.brightness == Brightness.light
        ? Colors.white
        : colors.onSurface.withValues(alpha: .08),
    panelShadow: colors.brightness == Brightness.light
        ? _lightPanelShadow
        : const Color(0x30000000),
    heroShadow: colors.brightness == Brightness.light
        ? _lightHeroShadow
        : const Color(0x3D000000),
    navigationShadow: colors.brightness == Brightness.light
        ? const Color(0x0629313D)
        : const Color(0x3D000000),
    navigationInactive: colors.brightness == Brightness.light
        ? const Color(0xFF77797E)
        : const Color(0xFFAEB8C8),
  );

  final Color panel, modal, navigation, scrim;
  final double navigationBlur;
  final double panelBlur;
  final Color panelEdge, panelShadow;
  final Color heroShadow, navigationShadow, navigationInactive;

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
    Color? navigationShadow,
    Color? navigationInactive,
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
    navigationShadow: navigationShadow ?? this.navigationShadow,
    navigationInactive: navigationInactive ?? this.navigationInactive,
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
      navigationShadow: Color.lerp(
        navigationShadow,
        other.navigationShadow,
        t,
      )!,
      navigationInactive: Color.lerp(
        navigationInactive,
        other.navigationInactive,
        t,
      )!,
    );
  }
}

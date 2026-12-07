import 'dart:ui';

import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../shared/widgets/app_glyph.dart';
import '../../shared/theme/app_surfaces.dart';

class AppShell extends StatelessWidget {
  const AppShell({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  @override
  Widget build(BuildContext context) {
    final destinations = [
      (
        label: context.l10n.navigationHome,
        icon: AppGlyph.home,
        active: AppGlyph.homeFilled,
      ),
      (
        label: context.l10n.navigationDiscover,
        icon: AppGlyph.discover,
        active: AppGlyph.discoverFilled,
      ),
      (
        label: context.l10n.navigationProfile,
        icon: AppGlyph.profile,
        active: AppGlyph.profileFilled,
      ),
    ];
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: Theme.of(context).brightness == Brightness.dark
          ? SystemUiOverlayStyle.light
          : SystemUiOverlayStyle.dark,
      child: Scaffold(
        extendBody: true,
        body: navigationShell,
        bottomNavigationBar: Padding(
          padding: const EdgeInsets.only(top: 20),
          child: DecoratedBox(
            decoration: BoxDecoration(
              boxShadow: [
                BoxShadow(
                  color: AppSurfaces.of(context).panelShadow,
                  offset: const Offset(0, -3),
                  blurRadius: 18,
                ),
              ],
            ),
            child: ClipRect(
              child: BackdropFilter(
                filter: ImageFilter.blur(
                  sigmaX: AppSurfaces.of(context).navigationBlur,
                  sigmaY: AppSurfaces.of(context).navigationBlur,
                ),
                child: ColoredBox(
                  color: AppSurfaces.of(context).navigation,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: const Alignment(-.57, -.82),
                        end: const Alignment(.57, .82),
                        colors: AppSurfaces.of(context).panelHighlights,
                        stops: const [0, .5, 1],
                      ),
                      image: DecorationImage(
                        image: const AssetImage(
                          'assets/textures/frost-noise.png',
                        ),
                        fit: BoxFit.cover,
                        opacity: AppSurfaces.of(context).panelNoise,
                      ),
                      border: Border(
                        top: BorderSide(
                          color: AppSurfaces.of(context).panelEdge
                              .withValues(alpha: .6),
                        ),
                      ),
                    ),
                    child: SafeArea(
                      top: false,
                      child: Center(
                        heightFactor: 1,
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 664),
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(24, 1, 24, 0),
                            child: SizedBox(
                              height:
                                  (MediaQuery.textScalerOf(context).scale(11) *
                                              (16 / 11) +
                                          33)
                                      .clamp(49.0, double.infinity),
                              child: Row(
                                children: [
                                  for (
                                    var index = 0;
                                    index < destinations.length;
                                    index++
                                  )
                                    Expanded(
                                      child: _NavigationItem(
                                        key: ValueKey('main-navigation-$index'),
                                        label: destinations[index].label,
                                        icon:
                                            navigationShell.currentIndex ==
                                                index
                                            ? destinations[index].active
                                            : destinations[index].icon,
                                        selected:
                                            navigationShell.currentIndex ==
                                            index,
                                        onTap: () => navigationShell.goBranch(
                                          index,
                                          initialLocation:
                                              index ==
                                              navigationShell.currentIndex,
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _NavigationItem extends StatelessWidget {
  const _NavigationItem({
    super.key,
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final AppGlyph icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = selected
        ? Theme.of(context).colorScheme.onSurface
        : AppSurfaces.of(context).navigationInactive;

    return Semantics(
      button: true,
      selected: selected,
      label: label,
      onTap: onTap,
      child: Tooltip(
        message: label,
        excludeFromSemantics: true,
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            onTap: onTap,
            excludeFromSemantics: true,
            child: ExcludeSemantics(
              child: SizedBox(
                height: double.infinity,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    AppGlyphIcon(icon, size: 20, color: color),
                    const SizedBox(height: 3),
                    Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontFamily: 'Noto Sans SC',
                        fontSize: 11,
                        fontWeight: selected
                            ? FontWeight.w600
                            : FontWeight.w400,
                        height: 16 / 11,
                        color: color,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

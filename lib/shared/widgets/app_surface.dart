import 'dart:ui' show ImageFilter;

import 'package:material_ui/material_ui.dart';

import '../theme/app_layout.dart';
import '../theme/app_motion.dart';
import '../theme/app_surfaces.dart';

/// Grouped panel; artwork covers intentionally use their own image component.
class AppSurface extends StatelessWidget {
  const AppSurface({required this.child, super.key})
    : frosted = false,
      emphasized = false,
      cornerRadius = null,
      showBorder = true;
  const AppSurface.frosted({
    required this.child,
    this.emphasized = false,
    this.showBorder = true,
    this.cornerRadius,
    super.key,
  }) : frosted = true;
  final Widget child;
  final bool frosted;
  final bool emphasized;

  /// Nested language choice groups use the surface without an extra white rim.
  final bool showBorder;
  final double? cornerRadius;

  @override
  Widget build(BuildContext context) {
    final motion = AppMotion.of(context);
    final surfaces = AppSurfaces.of(context);
    final radius = BorderRadius.circular(
      cornerRadius ?? AppLayout.of(context).panelRadius,
    );
    if (frosted) {
      return DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: radius,
          boxShadow: [
            BoxShadow(
              color: emphasized ? surfaces.heroShadow : surfaces.panelShadow,
              offset: Offset(0, emphasized ? 9 : 7),
              blurRadius: emphasized ? 26 : 22,
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: radius,
          child: BackdropFilter(
            filter: ImageFilter.blur(
              sigmaX: surfaces.panelBlur,
              sigmaY: surfaces.panelBlur,
            ),
            child: Material(
              color: surfaces.panel,
              animationDuration: motion.resolve(context, motion.feedback),
              child: Ink(
                padding: EdgeInsets.zero,
                decoration: BoxDecoration(
                  borderRadius: radius,
                  gradient: LinearGradient(
                    begin: const Alignment(-.57, -.82),
                    end: const Alignment(.57, .82),
                    colors: surfaces.panelHighlights,
                    stops: const [0, .5, 1],
                  ),
                  image: DecorationImage(
                    image: const AssetImage('assets/textures/frost-noise.png'),
                    fit: BoxFit.cover,
                    opacity: surfaces.panelNoise,
                  ),
                ),
                child: DecoratedBox(
                  position: DecorationPosition.foreground,
                  decoration: BoxDecoration(
                    borderRadius: radius,
                    border: showBorder
                        ? Border.all(color: surfaces.panelEdge)
                        : null,
                  ),
                  child: child,
                ),
              ),
            ),
          ),
        ),
      );
    }
    return Material(
      color: AppSurfaces.of(context).panel,
      borderRadius: BorderRadius.circular(AppLayout.of(context).panelRadius),
      animationDuration: motion.resolve(context, motion.feedback),
      clipBehavior: Clip.antiAlias,
      child: child,
    );
  }
}

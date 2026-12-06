import 'dart:ui' show ImageFilter;

import 'package:material_ui/material_ui.dart';

import '../theme/app_layout.dart';
import '../theme/app_motion.dart';
import '../theme/app_surfaces.dart';

/// Grouped panel; artwork covers intentionally use their own image component.
class AppSurface extends StatelessWidget {
  const AppSurface({required this.child, super.key}) : frosted = false;
  const AppSurface.frosted({required this.child, super.key}) : frosted = true;
  final Widget child;
  final bool frosted;

  @override
  Widget build(BuildContext context) {
    final motion = AppMotion.of(context);
    final surfaces = AppSurfaces.of(context);
    final radius = BorderRadius.circular(AppLayout.of(context).panelRadius);
    if (frosted) {
      return DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: radius,
          boxShadow: [
            BoxShadow(
              color: surfaces.panelShadow,
              offset: const Offset(0, 7),
              blurRadius: 22,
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
                decoration: BoxDecoration(
                  borderRadius: radius,
                  gradient: LinearGradient(
                    begin: const Alignment(-.57, -.82),
                    end: const Alignment(.57, .82),
                    colors: surfaces.panelHighlights,
                    stops: const [0, .5, 1],
                  ),
                  border: Border.all(color: surfaces.panelEdge),
                ),
                child: child,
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

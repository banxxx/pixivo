import 'dart:ui' show ImageFilter;

import 'package:material_ui/material_ui.dart';

import '../theme/app_layout.dart';
import '../theme/app_motion.dart';
import '../theme/app_surfaces.dart';
import 'app_surface_shadow.dart';

/// Grouped panel; artwork covers intentionally use their own image component.
class AppSurface extends StatelessWidget {
  const AppSurface({required this.child, super.key})
    : frosted = false,
      emphasized = false,
      cornerRadius = null,
      shadow = null,
      fill = null,
      edge = null,
      showBorder = true;
  const AppSurface.frosted({
    required this.child,
    this.emphasized = false,
    this.showBorder = true,
    this.fill,
    this.edge,
    this.cornerRadius,
    this.shadow,
    super.key,
  }) : assert(shadow == null || (!emphasized && cornerRadius == null)),
       frosted = true;
  final Widget child;
  final bool frosted;
  final bool emphasized;

  /// Nested language choice groups use the surface without an extra white rim.
  final bool showBorder;
  final Color? fill;
  final BorderSide? edge;
  final double? cornerRadius;

  /// A custom shadow supplies the same outline to the fill, border and clip.
  final AppSurfaceShadow? shadow;

  @override
  Widget build(BuildContext context) {
    final motion = AppMotion.of(context);
    final surfaces = AppSurfaces.of(context);
    final radius =
        shadow?.borderRadius ??
        BorderRadius.circular(
          cornerRadius ?? AppLayout.of(context).panelRadius,
        );
    if (frosted) {
      return DecoratedBox(
        // Paint last so the backdrop never samples the panel's own shadow.
        position: DecorationPosition.foreground,
        decoration:
            shadow ??
            AppSurfaceShadow.panel(
              borderRadius: radius,
              color: emphasized ? surfaces.heroShadow : surfaces.panelShadow,
              emphasized: emphasized,
            ),
        child: ClipRRect(
          borderRadius: radius,
          child: BackdropFilter(
            filter: ImageFilter.blur(
              sigmaX: surfaces.panelBlur,
              sigmaY: surfaces.panelBlur,
            ),
            child: Material(
              color: fill ?? surfaces.panel,
              animationDuration: motion.resolve(context, motion.feedback),
              // A uniform tint keeps low-contrast diagonal bands off flat backdrops.
              child: DecoratedBox(
                position: DecorationPosition.foreground,
                decoration: BoxDecoration(
                  borderRadius: radius,
                  border: showBorder
                      ? Border.fromBorderSide(
                          edge ?? BorderSide(color: surfaces.panelEdge),
                        )
                      : null,
                ),
                child: child,
              ),
            ),
          ),
        ),
      );
    }
    return Material(
      color: surfaces.panel,
      borderRadius: radius,
      animationDuration: motion.resolve(context, motion.feedback),
      clipBehavior: Clip.antiAlias,
      child: child,
    );
  }
}

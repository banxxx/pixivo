import 'dart:ui' show ImageFilter;

import 'package:material_ui/material_ui.dart';

/// The higher-opacity material shared by account and history confirmations.
class AppFrostedModalSurface extends StatelessWidget {
  const AppFrostedModalSurface({
    required this.child,
    this.sheet = false,
    this.borderRadius,
    super.key,
  });
  final Widget child;
  final bool sheet;
  final BorderRadius? borderRadius;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final light = colors.brightness == Brightness.light;
    final radius =
        borderRadius ??
        (sheet
            ? const BorderRadius.vertical(top: Radius.circular(22))
            : BorderRadius.circular(22));
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: radius,
        boxShadow: const [
          BoxShadow(
            color: Color(0x2629313D),
            offset: Offset(0, 14),
            blurRadius: 36,
          ),
          BoxShadow(
            color: Color(0x0829313D),
            offset: Offset(0, 1),
            blurRadius: 3,
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: radius,
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 28, sigmaY: 28),
          child: Material(
            color: light
                ? const Color(0xEBFFFFFF)
                : colors.surface.withValues(alpha: .96),
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: const Alignment(-.57, -.82),
                  end: const Alignment(.57, .82),
                  colors: light
                      ? const [
                          Color(0x99FFFFFF),
                          Color(0x26FFFFFF),
                          Color(0x28D5DCE5),
                        ]
                      : [
                          colors.onSurface.withValues(alpha: .025),
                          Colors.transparent,
                          Colors.black.withValues(alpha: .04),
                        ],
                  stops: const [0, .5, 1],
                ),
                image: const DecorationImage(
                  image: AssetImage('assets/textures/frost-noise.png'),
                  fit: BoxFit.cover,
                  opacity: .0012,
                ),
              ),
              child: DecoratedBox(
                position: DecorationPosition.foreground,
                decoration: BoxDecoration(
                  borderRadius: radius,
                  border: Border.all(
                    color: light
                        ? const Color(0x99FFFFFF)
                        : colors.onSurface.withValues(alpha: .08),
                  ),
                ),
                child: child,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

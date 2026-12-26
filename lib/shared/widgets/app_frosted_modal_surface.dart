import 'dart:ui' show ImageFilter;

import 'package:material_ui/material_ui.dart';

/// The higher-opacity material shared by account and history confirmations.
class AppFrostedModalSurface extends StatelessWidget {
  const AppFrostedModalSurface({
    required this.child,
    this.sheet = false,
    this.elevatedFrost = false,
    this.borderRadius,
    super.key,
  });
  final Widget child;
  final bool sheet;
  final bool elevatedFrost;
  final BorderRadius? borderRadius;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final light = colors.brightness == Brightness.light;
    final raised = !light && elevatedFrost;
    final radius =
        borderRadius ??
        (sheet
            ? const BorderRadius.vertical(top: Radius.circular(22))
            : BorderRadius.circular(22));
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: radius,
        boxShadow: [
          BoxShadow(
            color: raised ? const Color(0x66000000) : const Color(0x2629313D),
            offset: const Offset(0, 14),
            blurRadius: 36,
          ),
          BoxShadow(
            color: raised ? const Color(0x26000000) : const Color(0x0829313D),
            offset: const Offset(0, 1),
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
                : raised
                ? const Color(0xF72A313D)
                : colors.surface.withValues(alpha: .96),
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: elevatedFrost
                      ? const Alignment(.82, -.57)
                      : const Alignment(-.57, -.82),
                  end: elevatedFrost
                      ? const Alignment(-.82, .57)
                      : const Alignment(.57, .82),
                  colors: light
                      ? const [
                          Color(0x99FFFFFF),
                          Color(0x26FFFFFF),
                          Color(0x28D5DCE5),
                        ]
                      : raised
                      ? const [
                          Color(0x08FFFFFF),
                          Color(0x03FFFFFF),
                          Color(0x059DADCA),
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
                        : raised
                        ? const Color(0x1FFFFFFF)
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

import 'dart:ui' show ImageFilter;

import 'package:material_ui/material_ui.dart';

import 'app_glyph.dart';

/// A 36px frosted close visual inside a separate 48px action target.
class AppSheetCloseButton extends StatelessWidget {
  const AppSheetCloseButton({
    required this.tooltip,
    required this.onPressed,
    this.buttonKey,
    this.surface,
    this.elevatedFrost = false,
    super.key,
  });
  final Key? buttonKey;
  final Color? surface;
  final bool elevatedFrost;
  final String tooltip;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final dark = colors.brightness == Brightness.dark;
    final raised = dark && elevatedFrost;
    return IconButton(
      key: buttonKey,
      tooltip: tooltip,
      onPressed: onPressed,
      padding: const EdgeInsets.all(6),
      constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
      icon: DecoratedBox(
        decoration: BoxDecoration(
          color: surface,
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(
              color: raised ? const Color(0x38000000) : const Color(0x17232d41),
              offset: const Offset(0, 2),
              blurRadius: 6,
            ),
          ],
        ),
        child: ClipOval(
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
            child: Container(
              key: const ValueKey('sheet-close-visual'),
              width: 36,
              height: 36,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(
                  begin: elevatedFrost
                      ? const Alignment(.82, -.57)
                      : const Alignment(-.57, -.82),
                  end: elevatedFrost
                      ? const Alignment(-.82, .57)
                      : const Alignment(.57, .82),
                  colors: raised
                      ? const [Color(0xB8424D5E), Color(0x9E323B4A)]
                      : dark
                      ? [
                          colors.surfaceContainerHighest.withValues(alpha: .82),
                          colors.surfaceContainerHigh.withValues(alpha: .6),
                        ]
                      : const [Color(0xadffffff), Color(0x61f8fafd)],
                ),
                image: const DecorationImage(
                  image: AssetImage('assets/textures/frost-noise.png'),
                  fit: BoxFit.cover,
                  opacity: .016,
                ),
                border: Border.all(
                  color: raised
                      ? const Color(0x1FFFFFFF)
                      : dark
                      ? colors.outlineVariant
                      : const Color(0xe6ffffff),
                  width: .75,
                ),
              ),
              child: AppGlyphIcon(
                AppGlyph.close,
                key: const ValueKey('sheet-close-icon'),
                size: 18,
                color: onPressed == null
                    ? colors.onSurfaceVariant.withValues(alpha: .5)
                    : raised
                    ? const Color(0xFFAEB8C8)
                    : colors.onSurfaceVariant,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

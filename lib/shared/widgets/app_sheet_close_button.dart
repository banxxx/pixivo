import 'dart:ui' show ImageFilter;

import 'package:material_ui/material_ui.dart';

import 'app_glyph.dart';

/// A 36px frosted close visual inside a separate 48px action target.
class AppSheetCloseButton extends StatelessWidget {
  const AppSheetCloseButton({
    required this.tooltip,
    required this.onPressed,
    this.buttonKey,
    super.key,
  });
  final Key? buttonKey;
  final String tooltip;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => IconButton(
    key: buttonKey,
    tooltip: tooltip,
    onPressed: onPressed,
    padding: const EdgeInsets.all(6),
    constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
    icon: DecoratedBox(
      decoration: const BoxDecoration(
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
            color: Color(0x17232d41),
            offset: Offset(0, 2),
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
              gradient: const LinearGradient(
                begin: Alignment(-.57, -.82),
                end: Alignment(.57, .82),
                colors: [Color(0xadffffff), Color(0x61f8fafd)],
              ),
              image: const DecorationImage(
                image: AssetImage('assets/textures/frost-noise.png'),
                fit: BoxFit.cover,
                opacity: .016,
              ),
              border: Border.all(color: const Color(0xe6ffffff), width: .75),
            ),
            child: AppGlyphIcon(
              AppGlyph.close,
              key: const ValueKey('sheet-close-icon'),
              size: 18,
              color: onPressed == null
                  ? const Color(0x80656d78)
                  : const Color(0xff656d78),
            ),
          ),
        ),
      ),
    ),
  );
}

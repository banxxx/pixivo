import 'package:material_ui/material_ui.dart';

import '../theme/app_press.dart';
import 'app_glyph.dart';

/// Inline toast body; the host places it above its own bottom safe area.
class AppNotice extends StatelessWidget {
  const AppNotice({
    required this.message,
    this.action,
    this.backgroundColor,
    this.onAction,
    super.key,
  });
  final String message;
  final String? action;
  final Color? backgroundColor;
  final VoidCallback? onAction;
  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: true,
    child: Material(
      color: backgroundColor ?? const Color(0xFF1F2430),
      borderRadius: BorderRadius.circular(12),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 48),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14),
          child: Row(
            children: [
              const AppGlyphIcon(
                AppGlyph.circleAlert,
                size: 17,
                color: Color(0xFFF6C453),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  child: Text(
                    message,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      height: 1.5,
                    ),
                  ),
                ),
              ),
              if (action != null)
                TextButton(
                  style: TextButton.styleFrom(
                    minimumSize: const Size(48, 48),
                    padding: EdgeInsets.zero,
                    alignment: Alignment.centerRight,
                    foregroundColor: const Color(0xFF7FA6FF),
                    textStyle: const TextStyle(
                      fontSize: 12,
                      fontFamily: 'Noto Sans SC',
                    ),
                  ).withoutPressOverlay(),
                  onPressed: onAction,
                  child: Text(action!),
                ),
            ],
          ),
        ),
      ),
    ),
  );
}

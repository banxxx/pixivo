import 'package:material_ui/material_ui.dart';

import 'app_glyph.dart';

enum AppActionFeedbackTone { success, failure, information }

/// Insets inside a Stack whose lower edge already excludes its fixed footer.
/// For an extended body, pass the full obstruction (including its safe area).
/// Scaffold SnackBars use the same spacing through the application theme.
class AppPositionedFeedback extends StatelessWidget {
  const AppPositionedFeedback({
    required this.child,
    this.bottomObstruction = 0,
    super.key,
  });

  final Widget child;
  final double bottomObstruction;

  @override
  Widget build(BuildContext context) {
    final padding = MediaQuery.paddingOf(context);
    return Positioned(
      left: padding.left + 16,
      right: padding.right + 16,
      bottom: bottomObstruction + 16,
      child: child,
    );
  }
}

/// Short result feedback. Business callers decide when a result is confirmed.
SnackBar appActionFeedback({
  required String message,
  AppActionFeedbackTone tone = AppActionFeedbackTone.success,
  SnackBarAction? action,
  EdgeInsetsGeometry? margin,
}) => SnackBar(
  behavior: SnackBarBehavior.floating,
  backgroundColor: const Color(0xFF1F2430),
  elevation: 0,
  showCloseIcon: false,
  padding: EdgeInsets.zero,
  margin: margin,
  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
  duration: Duration(seconds: tone == AppActionFeedbackTone.success ? 4 : 6),
  action: action,
  content: AppActionFeedback(message: message, tone: tone),
);

void presentAppActionFeedback(
  ScaffoldMessengerState? messenger,
  SnackBar feedback,
) {
  if (messenger == null || !messenger.mounted) return;
  messenger
    ..clearSnackBars()
    ..removeCurrentSnackBar()
    ..showSnackBar(feedback);
}

class AppActionFeedback extends StatelessWidget {
  const AppActionFeedback({
    required this.message,
    this.tone = AppActionFeedbackTone.success,
    super.key,
  });

  final String message;
  final AppActionFeedbackTone tone;

  @override
  Widget build(BuildContext context) => ConstrainedBox(
    key: const ValueKey('action-feedback-body'),
    constraints: const BoxConstraints(minHeight: 48),
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        children: [
          ExcludeSemantics(
            child: AppGlyphIcon(
              tone == AppActionFeedbackTone.success
                  ? AppGlyph.circleCheck
                  : AppGlyph.circleAlert,
              key: const ValueKey('action-feedback-icon'),
              size: 17,
              color: switch (tone) {
                AppActionFeedbackTone.success => const Color(0xFF34D399),
                AppActionFeedbackTone.failure => const Color(0xFFFF6B6B),
                AppActionFeedbackTone.information => const Color(0xFFF6C453),
              },
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              key: const ValueKey('action-feedback-text'),
              style: const TextStyle(
                fontFamily: 'Noto Sans SC',
                fontSize: 10,
                height: 1.4,
                fontWeight: FontWeight.w400,
                color: Colors.white,
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

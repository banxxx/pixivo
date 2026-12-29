import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../../app/theme/app_theme.dart';
import '../../../shared/theme/app_press.dart';
import '../../../shared/widgets/app_glyph.dart';
import '../application/image_source_editor_controller.dart';
import '../domain/image_source_editor.dart';

class ImageSourceEditorStatus extends StatelessWidget {
  const ImageSourceEditorStatus({
    required this.state,
    required this.controller,
    super.key,
  });
  final ImageSourceEditorState state;
  final ImageSourceEditorController controller;
  @override
  Widget build(BuildContext context) {
    final s = context.l10n, colors = Theme.of(context).colorScheme;
    final empty = state.draft.mapping == null;
    final saved =
        state.savedConnection && state.status == CustomImageTestStatus.idle;
    final status = !empty && !saved && !controller.configured
        ? CustomImageTestStatus.unconfigured
        : state.status;
    final passed = saved || status == CustomImageTestStatus.passed;
    final (title, description) = controller.offline && !saved
        ? (s.networkOffline, s.networkReconnect)
        : saved
        ? (s.mirrorTestSaved, s.mirrorTestPassedHint)
        : switch (status) {
            CustomImageTestStatus.idle =>
              empty
                  ? (s.mirrorTestEmpty, s.mirrorTestEmptyHint)
                  : (s.mirrorTestIdle, s.mirrorTestIdleHint),
            CustomImageTestStatus.running => (
              s.mirrorTestRunning,
              s.mirrorTestRunningHint,
            ),
            CustomImageTestStatus.passed => (
              s.mirrorTestPassed,
              s.mirrorTestPassedHint,
            ),
            CustomImageTestStatus.timeout => (
              s.mirrorTestTimeout,
              s.mirrorTestTimeoutHint,
            ),
            CustomImageTestStatus.authentication => (
              state.httpStatus == null
                  ? s.mirrorTestAuth
                  : s.mirrorTestAuthCode(state.httpStatus!),
              s.mirrorTestAuthHint,
            ),
            CustomImageTestStatus.invalidImage => (
              s.mirrorTestImage,
              s.mirrorTestImageHint,
            ),
            CustomImageTestStatus.redirect => (
              s.mirrorTestRedirect,
              s.mirrorTestRedirectHint,
            ),
            CustomImageTestStatus.unavailable => (
              s.mirrorTestUnavailable,
              s.mirrorTestRetryHint,
            ),
            CustomImageTestStatus.cancelled => (
              s.mirrorTestCancelled,
              s.mirrorTestRetryHint,
            ),
            CustomImageTestStatus.stale => (
              s.mirrorTestStale,
              s.mirrorTestRetryHint,
            ),
            CustomImageTestStatus.unconfigured => (
              s.mirrorUnconfigured,
              s.mirrorUnconfiguredHint,
            ),
          };
    final failed = const {
      CustomImageTestStatus.timeout,
      CustomImageTestStatus.authentication,
      CustomImageTestStatus.invalidImage,
      CustomImageTestStatus.redirect,
      CustomImageTestStatus.unavailable,
    }.contains(status);
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 46),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextButton(
            key: const ValueKey('mirror-test'),
            onPressed: state.running
                ? controller.cancel
                : controller.canTest
                ? controller.test
                : null,
            style: TextButton.styleFrom(
              minimumSize: const Size.fromHeight(48),
              disabledBackgroundColor: colors.brightness == Brightness.light
                  ? const Color(0xFFE7EBF2)
                  : colors.surfaceContainerHigh,
              disabledForegroundColor: colors.brightness == Brightness.light
                  ? const Color(0xFF98A1AF)
                  : colors.outline,
              foregroundColor: AppActionColors.of(context).onSoft,
              backgroundColor: colors.brightness == Brightness.light
                  ? const Color(0xFFF5F6F8)
                  : colors.surfaceContainerLow,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
            ).withoutPressOverlay(),
            child: Text(
              state.running
                  ? s.mirrorTestCancel
                  : failed
                  ? s.mirrorTestAgain
                  : s.mirrorTest,
              style: const TextStyle(
                fontSize: 15,
                height: 22 / 15,
                fontWeight: FontWeight.w400,
              ),
            ),
          ),
          const SizedBox(height: 16),
          Semantics(
            liveRegion: true,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AppGlyphIcon(
                  passed
                      ? AppGlyph.circleCheck
                      : failed
                      ? AppGlyph.circleAlert
                      : state.running
                      ? AppGlyph.loaderCircle
                      : AppGlyph.infoOutline,
                  size: 22,
                  color: failed
                      ? colors.brightness == Brightness.light
                            ? const Color(0xFFFF4D4F)
                            : colors.error
                      : passed
                      ? AppActionColors.of(context).onSoft
                      : colors.onSurfaceVariant,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    title,
                    style: const TextStyle(
                      fontSize: 15,
                      height: 22 / 15,
                      fontWeight: FontWeight.w400,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Text(
            description,
            style: TextStyle(
              fontSize: 12,
              height: 18 / 12,
              color: colors.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../../app/theme/app_theme.dart';
import '../../../shared/theme/app_press.dart';
import '../../../shared/widgets/reading_recovery.dart';
import '../application/ugoira_controller.dart';
import '../domain/ugoira.dart';
import 'ugoira_labels.dart';
import 'ugoira_sheets.dart';

/// Keep the status group centered independently of the recovery actions.
/// Matching space above those actions also leaves short screens scrollable.
class UgoiraLoadingPanel extends StatelessWidget {
  const UgoiraLoadingPanel({
    required this.state,
    required this.onCancel,
    required this.onReload,
    required this.onLogin,
    super.key,
  }) : issue = null;

  const UgoiraLoadingPanel.failure({
    required ReadingIssue this.issue,
    super.key,
  }) : state = const UgoiraState(),
       onCancel = null,
       onReload = null,
       onLogin = null;

  final ReadingIssue? issue;
  final UgoiraState state;
  final VoidCallback? onCancel, onReload, onLogin;

  @override
  Widget build(BuildContext context) {
    final s = context.l10n, progress = state.progress;
    final loading = progress != null;
    final needsLogin =
        state.failure?.kind == UgoiraFailureKind.authenticationRequired;
    final actionHeight = math.max(
      48.0,
      MediaQuery.textScalerOf(context).scale(20) + 16,
    );
    final gap = loading ? 16.0 : 25.5;
    final showAction = issue == null || issue!.label != null;
    final trailing = showAction
        ? gap + actionHeight + (needsLogin ? 12 + actionHeight : 0)
        : 0.0;
    TextStyle style(double size, double height, {bool secondary = false}) =>
        Theme.of(context).textTheme.bodySmall!.copyWith(
          fontSize: size,
          height: height / size,
          fontWeight: FontWeight.w400,
          color: secondary ? const Color(0xffadb4bf) : Colors.white,
        );
    final phaseLabel = progress?.phase == UgoiraPhase.downloading
        ? s.ugoiraCaching
        : loading
        ? ugoiraPhaseLabel(progress.phase)
        : '';
    final fraction = progress?.fraction;
    final loadingLabel =
        '$phaseLabel${fraction == null ? '' : ' · ${(fraction * 100).round()}%'}';
    return LayoutBuilder(
      key: const ValueKey('ugoira-loading-panel'),
      builder: (context, bounds) {
        final safe = MediaQuery.paddingOf(context);
        final edge = math.max(28.0, safe.bottom);
        return SingleChildScrollView(
          key: const ValueKey('ugoira-loading-scroll'),
          padding: EdgeInsets.fromLTRB(
            math.max(28, safe.left),
            edge,
            math.max(28, safe.right),
            edge,
          ),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              minHeight: math.max(0, bounds.maxHeight - edge * 2),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(height: trailing),
                Column(
                  key: const ValueKey('ugoira-loading-status'),
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: loading
                      ? CrossAxisAlignment.center
                      : CrossAxisAlignment.start,
                  children: [
                    if (loading) ...[
                      SizedBox.square(
                        key: const ValueKey('ugoira-loading-indicator'),
                        dimension: 32,
                        child: CircularProgressIndicator(
                          value: fraction,
                          color: AppActionColors.of(context).onSoft,
                          strokeWidth: 2.5,
                          semanticsLabel: phaseLabel,
                        ),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        loadingLabel,
                        key: const ValueKey('ugoira-loading-label'),
                        textAlign: TextAlign.center,
                        style: style(15, 22),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        state.frameCount == null
                            ? s.ugoiraLoadingHint
                            : s.ugoiraLoadingFrames(state.frameCount!),
                        key: const ValueKey('ugoira-loading-hint'),
                        textAlign: TextAlign.center,
                        style: style(12, 17, secondary: true),
                      ),
                    ] else ...[
                      Semantics(
                        header: true,
                        child: Text(
                          s.ugoiraLoadFailed,
                          key: const ValueKey('ugoira-load-failed-title'),
                          style: style(20, 29),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Semantics(
                        liveRegion: true,
                        child: Text(
                          issue?.message ??
                              (state.canceled
                                  ? s.ugoiraLoadingCanceled
                                  : state.failure?.kind ==
                                        UgoiraFailureKind.network
                                  ? s.ugoiraLoadingNetworkFailed
                                  : ugoiraFailureLabel(
                                      state.failure ??
                                          const UgoiraFailure(
                                            UgoiraFailureKind.network,
                                          ),
                                    )),
                          key: const ValueKey('ugoira-load-failed-message'),
                          style: style(14, 20, secondary: true),
                        ),
                      ),
                    ],
                  ],
                ),
                if (showAction) SizedBox(height: gap),
                if (loading)
                  Center(
                    child: TextButton(
                      key: const ValueKey('ugoira-cancel'),
                      style: TextButton.styleFrom(
                        foregroundColor: Colors.white,
                        minimumSize: Size(48, actionHeight),
                        textStyle: style(14, 20),
                      ).withoutPressOverlay(),
                      onPressed: onCancel,
                      child: Text(s.ugoiraPlayerPageChild4),
                    ),
                  )
                else if (showAction)
                  ConstrainedBox(
                    constraints: BoxConstraints(minHeight: actionHeight),
                    child: UgoiraAction(
                      key: const ValueKey('ugoira-reload'),
                      label: issue?.label ?? s.ugoiraReload,
                      fontSize: 14,
                      disabledForegroundColor: issue == null
                          ? null
                          : const Color(0xffadb4bf),
                      onPressed: issue == null ? onReload : issue!.action,
                    ),
                  ),
                if (needsLogin) ...[
                  const SizedBox(height: 12),
                  TextButton(
                    key: const ValueKey('ugoira-loading-login'),
                    style: TextButton.styleFrom(
                      minimumSize: Size(48, actionHeight),
                      foregroundColor: Colors.white,
                      textStyle: style(14, 20),
                    ).withoutPressOverlay(),
                    onPressed: onLogin,
                    child: Text(s.ugoiraPlayerPageChild6),
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}

import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../../shared/theme/app_press.dart';
import '../../../shared/widgets/app_frosted_modal_surface.dart';
import '../../../shared/widgets/app_glyph.dart';
import '../application/auth_providers.dart';
import '../application/auth_state.dart';
import '../application/login_recovery.dart';
import 'account_status.dart';

class LoginRecoveryDialog extends ConsumerWidget {
  const LoginRecoveryDialog({required this.recoveryId, super.key});
  final Object recoveryId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final recovery = ref.watch(loginRecoveryProvider);
    final controller = ref.read(loginRecoveryProvider.notifier);
    final account = ref.watch(authStateProvider);
    final phase = recovery?.phase;
    final waiting = phase == LoginRecoveryPhase.waiting;
    final failed = phase == LoginRecoveryPhase.failed;
    final terminal =
        recovery == null ||
        !identical(recovery.id, recoveryId) ||
        {
          LoginRecoveryPhase.completed,
          LoginRecoveryPhase.cancelled,
          LoginRecoveryPhase.obsolete,
        }.contains(phase);
    if (terminal) {
      final route = ModalRoute.of(context);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!context.mounted || route == null || !route.isActive) return;
        if (route.isCurrent) {
          Navigator.of(context).pop(phase);
        } else {
          Navigator.of(context).removeRoute(route);
        }
      });
    }
    final l = context.l10n, colors = Theme.of(context).colorScheme;
    final light = colors.brightness == Brightness.light;
    final large = MediaQuery.textScalerOf(context).scale(14) > 21;
    final safe = MediaQuery.viewPaddingOf(context);
    final canClose = !waiting || account.canCancelAuthorization;
    final repair =
        account.issue != null &&
        !{
          AuthIssue.authorize,
          AuthIssue.identity,
          AuthIssue.refresh,
        }.contains(account.issue);
    final canAuthorize =
        account.authorizationAvailable &&
        !account.isBusy &&
        (!repair || account.issue == AuthIssue.persist);
    void close() {
      if (controller.cancel(recoveryId)) {
        Navigator.of(context)
            .pop(waiting ? LoginRecoveryPhase.cancelled : null);
      }
    }

    Widget action(bool primary) => SizedBox(
      height: large ? 64 : 48,
      child: Opacity(
        opacity: primary && (waiting || !canAuthorize) ? .45 : 1,
        child: FilledButton(
          key: ValueKey(
            primary ? 'login-recovery-primary' : 'login-recovery-secondary',
          ),
          onPressed: terminal
              ? null
              : primary
              ? waiting || !canAuthorize
                    ? null
                    : () => controller.authorize(recoveryId)
              : canClose
              ? close
              : null,
          style: FilledButton.styleFrom(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            backgroundColor: primary
                ? colors.primary
                : light
                ? const Color(0xFFF6F7F9)
                : colors.surfaceContainerHighest,
            disabledBackgroundColor: primary
                ? colors.primary
                : colors.surfaceContainerHighest,
            foregroundColor: primary ? colors.onPrimary : colors.onSurface,
            disabledForegroundColor: primary
                ? colors.onPrimary
                : colors.onSurfaceVariant,
            textStyle: const TextStyle(
              fontFamily: 'Noto Sans SC',
              fontSize: 14,
              height: 1.4,
              fontWeight: FontWeight.w600,
            ),
          ).withoutPressOverlay(),
          child: Text(
            primary
                ? waiting
                      ? l.loginRecoveryWaitingAction
                      : account.issue == AuthIssue.persist
                      ? accountRetryLabel(AuthIssue.persist)
                      : l.loginRecoveryRetry
                : waiting
                ? l.loginRecoveryCancel
                : failed
                ? l.loginRecoveryRead
                : l.loginRecoveryLater,
            textAlign: TextAlign.center,
          ),
        ),
      ),
    );
    return PopScope(
      canPop: !waiting,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && canClose) close();
      },
      child: Padding(
        padding: EdgeInsets.symmetric(
          vertical: math.max(safe.top, safe.bottom),
        ),
        child: Dialog(
          backgroundColor: Colors.transparent,
          elevation: 0,
          constraints: const BoxConstraints(maxWidth: 340),
          insetPadding: const EdgeInsets.symmetric(
            horizontal: 25,
            vertical: 24,
          ),
          child: AppFrostedModalSurface(
            child: SingleChildScrollView(
              child: ConstrainedBox(
                key: const ValueKey('login-recovery-dialog'),
                constraints: const BoxConstraints(minHeight: 300),
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        key: const ValueKey('login-recovery-icon-tile'),
                        width: 48,
                        height: 48,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: light
                              ? const Color(0xFFEAF0FF)
                              : colors.primaryContainer,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: waiting || failed
                            ? AppGlyphIcon(
                                waiting
                                    ? AppGlyph.loaderCircle
                                    : AppGlyph.circleAlert,
                                size: 23,
                                color: colors.primary,
                              )
                            : Icon(
                                Icons.login,
                                size: 23,
                                color: colors.primary,
                              ),
                      ),
                      const SizedBox(height: 16),
                      Semantics(
                        header: true,
                        liveRegion: true,
                        child: Text(
                          waiting
                              ? l.loginRecoveryWaitingTitle
                              : failed
                              ? l.loginRecoveryFailedTitle
                              : l.loginRecoveryTitle,
                          key: const ValueKey('login-recovery-title'),
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontFamily: 'Noto Sans SC',
                            fontSize: 20,
                            height: 1.45,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      SizedBox(
                        width: double.infinity,
                        child: Text(
                          waiting
                              ? l.loginRecoveryWaitingBody
                              : repair || (failed && account.issue != null)
                              ? accountFailureMessage(account)
                              : failed
                              ? l.loginRecoveryFailedBody
                              : l.loginRecoveryBody,
                          key: const ValueKey('login-recovery-body'),
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontFamily: 'Noto Sans SC',
                            fontSize: 13,
                            height: 1.6,
                            color: colors.onSurfaceVariant,
                          ),
                        ),
                      ),
                      if (!account.authorizationAvailable) ...[
                        const SizedBox(height: 8),
                        Text(
                          l.loginRecoveryUnavailable,
                          textAlign: TextAlign.center,
                          style: const TextStyle(fontSize: 12),
                        ),
                      ],
                      const SizedBox(height: 16),
                      if (large) ...[
                        action(false),
                        const SizedBox(height: 12),
                        action(true),
                      ] else
                        Row(
                          children: [
                            Expanded(child: action(false)),
                            const SizedBox(width: 12),
                            Expanded(child: action(true)),
                          ],
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

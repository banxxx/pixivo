import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../../shared/widgets/app_action_feedback.dart';
import '../application/auth_providers.dart';

/// Reports an explicitly persisted guest choice on the recommendation root.
class LoginRecoveryFeedbackHost extends ConsumerWidget {
  const LoginRecoveryFeedbackHost({
    required this.location,
    required this.child,
    super.key,
  });
  final String Function() location;
  final Widget child;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.listen(authStateProvider, (old, next) {
      if (old == null ||
          old.isGuest ||
          !next.isGuest ||
          next.issue != null ||
          next.isBusy) {
        return;
      }
      final manager = ref.read(authSessionManagerProvider);
      final messenger = ScaffoldMessenger.maybeOf(context);
      final message = context.l10n.loginRecoveryGuest;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        // Router and previous account feedback cleanup both use a frame callback.
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!context.mounted ||
              !identical(manager, ref.read(authSessionManagerProvider)) ||
              location() != '/home') {
            return;
          }
          final current = ref.read(authStateProvider);
          if (!current.isGuest ||
              current.issue != null ||
              current.accountEpoch != next.accountEpoch) {
            return;
          }
          presentAppActionFeedback(
            messenger,
            appActionFeedback(
              backgroundColor: AppActionFeedback.surface(context),
              message: message,
              margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            ),
          );
        });
        WidgetsBinding.instance.scheduleFrame();
      });
    });
    return child;
  }
}

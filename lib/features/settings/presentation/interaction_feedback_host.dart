import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../application/interaction_preferences_provider.dart';
import '../../artworks/domain/bookmark_visibility.dart';
import '../../../shared/widgets/app_action_feedback.dart';
import '../../artworks/application/artwork_account_scope.dart';
import '../../artworks/application/artwork_providers.dart';
import '../../auth/application/auth_providers.dart';
import '../../downloads/application/download_controller.dart';
import '../../artworks/application/artwork_actions_provider.dart';

class InteractionFeedbackHost extends ConsumerWidget {
  const InteractionFeedbackHost({
    required this.child,
    this.isArtworkDetail,
    super.key,
  });
  final Widget child;
  final bool Function()? isArtworkDetail;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    void clearFeedback() {
      final messenger = ScaffoldMessenger.maybeOf(context);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!context.mounted || messenger == null || !messenger.mounted) return;
        messenger
          ..clearSnackBars()
          ..removeCurrentSnackBar();
      });
    }

    ref.listen(artworkAccountScopeProvider, (_, _) => clearFeedback());
    ref.listen(currentUserIdProvider, (_, _) => clearFeedback());
    ref.listen(artworkRepositoryProvider, (_, _) => clearFeedback());
    ref.listen(downloadManagerProvider, (_, _) => clearFeedback());
    ref.listen(artworkLinkActionsProvider, (_, _) => clearFeedback());
    ref.listen(bookmarkFeedbackProvider, (old, next) {
      if (next <= (old ?? 0)) return;
      final messenger = ScaffoldMessenger.maybeOf(context);
      final visibility = ref
          .read(bookmarkFeedbackProvider.notifier)
          .lastVisibility;
      final detail = visibility != null && (isArtworkDetail?.call() ?? false);
      presentAppActionFeedback(
        messenger,
        appActionFeedback(
          showCloseButton: detail,
          backgroundColor:
              detail && Theme.of(context).brightness == Brightness.dark
              ? const Color(0xFF394454)
              : null,
          message: switch (visibility) {
            BookmarkVisibility.public => context.l10n.detailPublicSaved,
            BookmarkVisibility.private => context.l10n.detailPrivateSaved,
            null => context.l10n.interactionSaved,
          },
        ),
      );
    });
    return child;
  }
}

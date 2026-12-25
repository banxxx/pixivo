import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../../shared/theme/app_press.dart';
import '../../../shared/widgets/app_action_feedback.dart';
import '../../../shared/widgets/app_glyph.dart';
import '../../../shared/widgets/app_modal.dart';
import '../application/comment_providers.dart';
import '../application/novel_comment_tools.dart';
import '../domain/comment.dart';
import 'novel_comment_confirmation.dart';

Future<bool?> confirmCommentRemoval(BuildContext context, CommentQuery query) =>
    showAppDialog<bool>(
      context: context,
      useSafeArea: false,
      barrierDismissible: false,
      builder: (context) {
        final l = context.l10n, colors = Theme.of(context).colorScheme;
        return NovelCommentConfirmation(
          query: query,
          keyPrefix: 'nc-delete',
          title: l.ncDemoRemoveTitle,
          message: l.ncDemoRemoveBody,
          confirmLabel: l.naDelete,
          icon: AppGlyphIcon(
            AppGlyph.trashOutline,
            size: 23,
            color: colors.brightness == Brightness.light
                ? const Color(0xffff4d4f)
                : colors.error,
          ),
          onConfirm: () => Navigator.pop(context, true),
        );
      },
    );

/// Kept inside the comments route so retry cannot target a covering page.
class NovelCommentRemovalFeedback extends ConsumerWidget {
  const NovelCommentRemovalFeedback({required this.query, super.key});
  final CommentQuery query;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final provider = commentRemovalProvider(query.root);
    final task = ref.watch(provider);
    if (task == null ||
        task.busy ||
        !ref.watch(commentWriteAccessProvider(query)) ||
        (task.query != query &&
            query.parentId != task.target.id &&
            !task.unresolved)) {
      return const SizedBox.shrink();
    }
    final l = context.l10n;
    final check = task.phase == RemovalPhase.uncertain;
    final success = task.phase == RemovalPhase.deleted;
    final message = success
        ? l.ncDemoRemoved
        : check
        ? l.ncDemoPending
        : l.ncDemoDeleteFailed;
    final controller = ref.read(provider.notifier);
    final content = Material(
      key: const ValueKey('nc-delete-feedback'),
      color: const Color(0xff1f2430),
      borderRadius: BorderRadius.circular(12),
      child: Semantics(
        liveRegion: true,
        child: Row(
          children: [
            Expanded(
              child: AppActionFeedback(
                message: message,
                tone: success
                    ? AppActionFeedbackTone.success
                    : check
                    ? AppActionFeedbackTone.information
                    : AppActionFeedbackTone.failure,
              ),
            ),
            if (!success)
              TextButton(
                key: const ValueKey('nc-delete-recover'),
                style: TextButton.styleFrom(
                  minimumSize: const Size(48, 48),
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  foregroundColor: const Color(0xff7fa6ff),
                  textStyle: Theme.of(context).textTheme.labelLarge!
                      .copyWith(fontSize: 11, height: 16 / 11),
                ).withoutPressOverlay(),
                onPressed: () {
                  if (ModalRoute.isCurrentOf(context) == true) {
                    controller.retry(task);
                  }
                },
                child: Text(check ? l.ncDemoCheck : l.retry),
              ),
          ],
        ),
      ),
    );
    return AppPositionedFeedback(
      child: check
          ? content
          : Dismissible(
              key: ObjectKey(task),
              onDismissed: (_) => controller.dismiss(task),
              child: content,
            ),
    );
  }
}

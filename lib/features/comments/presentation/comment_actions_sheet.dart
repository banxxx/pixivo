import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../content_control/application/demo_social.dart';
import '../../../shared/widgets/app_glyph.dart';
import '../../auth/application/auth_providers.dart';
import '../../content_control/application/content_control_providers.dart';
import '../../content_control/domain/content_controls.dart';
import '../application/comment_view_providers.dart';
import '../application/novel_comment_tools.dart';
import '../domain/comment.dart';
import 'comment_sheet.dart';

enum CommentMenuAction { copy, visibility, reloadRules, delete, report }

class CommentActionsSheet extends ConsumerWidget {
  const CommentActionsSheet({required this.comment, this.query, super.key});
  final Comment comment;
  final CommentQuery? query;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n, colors = Theme.of(context).colorScheme;
    final controls = ref.watch(contentControlsProvider);
    final artwork = query?.resource == CommentResource.artwork;
    final name = comment.author.name.trim();
    final id = comment.author.id;
    final own = id != null && id == ref.watch(currentUserIdProvider);
    final demo =
        own &&
        !comment.isUnavailable &&
        query?.resource == CommentResource.novel &&
        ref.watch(novelCommentToolsProvider) != null;
    final report =
        ref.watch(demoSocialOwnerProvider) != null &&
        query != null &&
        !comment.isUnavailable;
    final pending =
        demo &&
        ref.watch(commentRemovalProvider(query!.root))?.unresolved == true;
    final hidden =
        id != null &&
        controls.value.rules.contains(
          HiddenContentRule(kind: HiddenContentKind.artist, value: id),
        );
    Widget row(
      String key,
      Widget icon,
      String label,
      CommentMenuAction? action, {
      String? hint,
      String? tooltip,
    }) {
      final content = Container(
        constraints: const BoxConstraints(minHeight: 56),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 5),
        child: Row(
          children: [
            Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                color: colors.surfaceContainerLow,
                borderRadius: BorderRadius.circular(9),
              ),
              child: Center(
                child: IconTheme.merge(
                  data: IconThemeData(
                    color: action == null
                        ? colors.onSurfaceVariant
                        : colors.onSurface,
                  ),
                  child: icon,
                ),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: TextStyle(
                      fontSize: 13,
                      height: 19 / 13,
                      color: action == null
                          ? colors.onSurfaceVariant
                          : colors.onSurface,
                    ),
                  ),
                  if (hint != null)
                    Text(
                      hint,
                      style: TextStyle(
                        fontSize: 10,
                        height: 1.4,
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      );
      return InkWell(
        key: ValueKey(key),
        onTap: action == null ? null : () => Navigator.pop(context, action),
        child: tooltip == null
            ? content
            : Tooltip(message: tooltip, child: content),
      );
    }

    return CommentSheet(
      query: query,
      sheetKey: 'comment-more-sheet',
      minBottomPadding: artwork ? 34 : 14,
      footer: SizedBox(
        width: double.infinity,
        child: TextButton(
          key: const ValueKey('comment-menu-cancel'),
          style: commentButtonStyle(context, secondary: true),
          onPressed: () => Navigator.pop(context),
          child: Text(
            l.cancel,
            style: artwork
                ? const TextStyle(fontSize: 13, height: 19 / 13)
                : null,
          ),
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          row(
            'comment-menu-copy',
            const AppGlyphIcon(AppGlyph.copy, size: 16),
            l.commentCopy,
            !comment.isUnavailable &&
                    comment.text.isNotEmpty &&
                    ref.watch(commentActionsProvider) != null
                ? CommentMenuAction.copy
                : null,
          ),
          if (own)
            row(
              'comment-menu-delete',
              const Icon(Icons.delete_outline, size: 16),
              l.naDelete,
              demo && !pending ? CommentMenuAction.delete : null,
              hint: !demo
                  ? l.naDeleteUnavailable
                  : pending
                  ? l.ncDemoPending
                  : l.ncDemoRemoveHint,
            )
          else ...[
            row(
              'comment-menu-report',
              artwork
                  ? const AppGlyphIcon(AppGlyph.flag, size: 16)
                  : const Icon(Icons.outlined_flag, size: 16),
              l.commentReport,
              report ? CommentMenuAction.report : null,
              hint: !report
                  ? l.commentReportUnavailable
                  : artwork
                  ? null
                  : l.sampleReportHint,
              tooltip: artwork && report ? l.sampleReportHint : null,
            ),
            row(
              'comment-menu-hide',
              artwork
                  ? const AppGlyphIcon(AppGlyph.userX, size: 16)
                  : const Icon(Icons.person_off_outlined, size: 16),
              controls.restoreFailed
                  ? l.commentRulesRetry
                  : hidden
                  ? l.commentLocalUnhide
                  : query?.resource == CommentResource.novel
                  ? l.naHideAuthor
                  : artwork && name.isNotEmpty && id != null
                  ? l.commentHideAuthor(name)
                  : l.commentLocalHide,
              controls.restoreFailed
                  ? CommentMenuAction.reloadRules
                  : id == null || controls.isRestoring || controls.isSaving
                  ? null
                  : CommentMenuAction.visibility,
              hint: artwork ? null : l.commentHideHint,
              tooltip: artwork && !controls.restoreFailed
                  ? l.commentHideHint
                  : null,
            ),
          ],
        ],
      ),
    );
  }
}

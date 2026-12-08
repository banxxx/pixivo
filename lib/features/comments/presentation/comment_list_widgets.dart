import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../../shared/widgets/app_glyph.dart';
import '../../../shared/widgets/app_image.dart';
import '../../artists/presentation/artist_avatar.dart';
import '../../content_control/application/content_control_providers.dart';
import '../../content_control/domain/content_controls.dart';
import '../application/comment_providers.dart';
import '../domain/comment.dart';
import '../domain/comment_display.dart';

class CommentWorkHeader extends StatelessWidget {
  const CommentWorkHeader({required this.query, required this.work, super.key});
  final CommentQuery query;
  final CommentWorkContext? work;
  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return Container(
      key: const ValueKey('comment-work'),
      constraints: const BoxConstraints(minHeight: 54),
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: SizedBox.square(
              key: const ValueKey('comment-work-thumb'),
              dimension: 44,
              child: work?.thumbnail == null
                  ? ColoredBox(
                      color: Theme.of(context).colorScheme.surfaceContainerLow,
                      child: const Icon(Icons.image_outlined, size: 20),
                    )
                  : AppImage(uri: work!.thumbnail),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  work?.title ?? l.commentWorkUnavailable,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 13, height: 19 / 13),
                ),
                if (work != null)
                  Text(
                    work!.textLength == null
                        ? work!.author.name
                        : '${work!.author.name} · ${l.novelDetailPageChildren2(work!.textLength.toString())}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 10,
                      height: 1.4,
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          TextButton(
            onPressed: () => GoRouter.maybeOf(context)?.push(
              '/${query.resourcePath}/${Uri.encodeComponent(query.artworkId)}',
            ),
            style: TextButton.styleFrom(
              minimumSize: const Size(48, 44),
              padding: EdgeInsets.zero,
              textStyle: const TextStyle(
                fontFamily: 'Noto Sans SC',
                fontSize: 11,
              ),
            ),
            child: Text(l.commentViewWork),
          ),
        ],
      ),
    );
  }
}

class CommentListRow extends ConsumerStatefulWidget {
  const CommentListRow({
    required this.comment,
    required this.query,
    required this.authorId,
    required this.expandReplies,
    required this.onReply,
    required this.onMore,
    super.key,
  });
  final Comment comment;
  final CommentQuery query;
  final String? authorId;
  final bool expandReplies;
  final VoidCallback onReply, onMore;
  @override
  ConsumerState<CommentListRow> createState() => _CommentListRowState();
}

class _CommentListRowState extends ConsumerState<CommentListRow> {
  bool _revealed = false;
  @override
  Widget build(BuildContext context) {
    final comment = widget.comment, query = widget.query;
    final l = context.l10n, colors = Theme.of(context).colorScheme;
    final controls = ref.watch(contentControlsProvider);
    ref.listen(contentControlsProvider, (previous, next) {
      if (previous?.value != next.value && _revealed) {
        setState(() => _revealed = false);
      }
    });
    final hidden =
        comment.author.id != null &&
        controls.value.rules.contains(
          HiddenContentRule(
            kind: HiddenContentKind.artist,
            value: comment.author.id!,
          ),
        );
    final name = comment.author.name.isEmpty
        ? l.commentsPageBuild
        : comment.author.name;
    if (controls.isRestoring ||
        controls.restoreFailed ||
        (hidden && !_revealed)) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        child: Row(
          children: [
            Expanded(
              child: Text(
                controls.restoreFailed
                    ? l.commentRulesRetry
                    : controls.isRestoring
                    ? l.commentsPageSemanticsLabel
                    : l.commentHidden,
              ),
            ),
            TextButton(
              onPressed: controls.isRestoring
                  ? null
                  : controls.restoreFailed
                  ? () => ref.invalidate(contentControlsProvider)
                  : () => setState(() => _revealed = true),
              child: Text(
                controls.restoreFailed ? l.commentsPageChild : l.commentReveal,
              ),
            ),
          ],
        ),
      );
    }
    final replyQuery = CommentQuery(
      query.artworkId,
      resource: query.resource,
      parentId: comment.id,
    );
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ArtistAvatar(artist: comment.author, size: 36),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Wrap(
                        spacing: 6,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text(
                            name,
                            style: const TextStyle(
                              fontSize: 12,
                              height: 17 / 12,
                            ),
                          ),
                          if (widget.authorId != null &&
                              comment.author.id == widget.authorId)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 5,
                                vertical: 1,
                              ),
                              decoration: BoxDecoration(
                                color: colors.primaryContainer,
                                borderRadius: BorderRadius.circular(3),
                              ),
                              child: Text(
                                l.commentAuthorBadge,
                                style: TextStyle(
                                  fontSize: 9,
                                  height: 13 / 9,
                                  color: colors.primary,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                    if (comment.createdAt != null)
                      Text(
                        _date(comment.createdAt!),
                        style: TextStyle(
                          fontSize: 9,
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                    SizedBox(
                      width: 32,
                      height: 32,
                      child: IconButton(
                        key: ValueKey('comment-more-${comment.id}'),
                        tooltip: l.commentMore,
                        padding: EdgeInsets.zero,
                        onPressed: widget.onMore,
                        icon: const AppGlyphIcon(AppGlyph.more, size: 14),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                _CommentBody(comment: comment),
                if (!comment.isUnavailable)
                  Wrap(
                    spacing: 8,
                    children: [
                      TextButton.icon(
                        key: ValueKey('comment-reply-${comment.id}'),
                        onPressed: widget.onReply,
                        style: TextButton.styleFrom(
                          minimumSize: const Size(48, 36),
                          padding: EdgeInsets.zero,
                          foregroundColor: colors.onSurfaceVariant,
                          textStyle: const TextStyle(
                            fontFamily: 'Noto Sans SC',
                            fontSize: 10,
                          ),
                        ),
                        icon: const Icon(
                          Icons.subdirectory_arrow_right,
                          size: 13,
                        ),
                        label: Text(l.commentReply),
                      ),
                      if (query.parentId == null && comment.hasReplies)
                        TextButton(
                          key: ValueKey('comment-replies-${comment.id}'),
                          onPressed: () => GoRouter.maybeOf(context)?.push(
                            '/${query.resourcePath}/${Uri.encodeComponent(query.artworkId)}/comments/${Uri.encodeComponent(comment.id)}/replies',
                          ),
                          style: TextButton.styleFrom(
                            minimumSize: const Size(48, 36),
                            padding: EdgeInsets.zero,
                            textStyle: const TextStyle(
                              fontFamily: 'Noto Sans SC',
                              fontSize: 10,
                            ),
                          ),
                          child: Text(l.commentReadReplies),
                        ),
                    ],
                  ),
                if (query.parentId == null &&
                    comment.hasReplies &&
                    widget.expandReplies)
                  _ReplyPreview(query: replyQuery),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

String _date(DateTime date) {
  final local = date.toLocal();
  return '${local.year}-${local.month.toString().padLeft(2, '0')}-${local.day.toString().padLeft(2, '0')}';
}

class _CommentBody extends StatelessWidget {
  const _CommentBody({required this.comment, this.preview = false});
  final Comment comment;
  final bool preview;
  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    if (comment.isUnavailable) {
      return Text(
        l.commentsPageChildren,
        style: TextStyle(fontSize: preview ? 10 : 12, height: 1.5),
      );
    }
    if (comment.stamp case final stamp?) {
      return SizedBox.square(
        dimension: preview ? 36 : 72,
        child: stamp.image == null
            ? Center(
                child: Text(
                  l.commentsPageChild5(stamp.id),
                  style: const TextStyle(fontSize: 10),
                ),
              )
            : AppImage(uri: stamp.image, fit: BoxFit.contain),
      );
    }
    if (preview) {
      return Text(
        comment.text,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          fontSize: 10,
          height: 1.5,
          color: Theme.of(context).colorScheme.onSurfaceVariant,
        ),
      );
    }
    return SelectableText(
      comment.text,
      style: const TextStyle(fontSize: 12, height: 1.5),
    );
  }
}

class _ReplyPreview extends ConsumerWidget {
  const _ReplyPreview({required this.query});
  final CommentQuery query;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(commentsProvider(query));
    final controls = ref.watch(contentControlsProvider);
    final reply = state.items.isEmpty ? null : state.items.first;
    final hidden =
        reply?.author.id != null &&
        controls.value.rules.contains(
          HiddenContentRule(
            kind: HiddenContentKind.artist,
            value: reply!.author.id!,
          ),
        );
    final l = context.l10n;
    return Container(
      key: ValueKey('comment-preview-${query.parentId}'),
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(8),
      ),
      child: state.initialError != null
          ? TextButton(
              onPressed: ref.read(commentsProvider(query).notifier).refresh,
              child: Text(l.commentPreviewRetry),
            )
          : state.isInitialLoading
          ? const LinearProgressIndicator()
          : reply == null
          ? Text(l.commentPreviewEmpty, style: const TextStyle(fontSize: 10))
          : hidden
          ? Text(l.commentHidden, style: const TextStyle(fontSize: 10))
          : Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ArtistAvatar(artist: reply.author, size: 20),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        reply.author.name.isEmpty
                            ? l.commentsPageBuild
                            : reply.author.name,
                        style: const TextStyle(fontSize: 10, height: 1.4),
                      ),
                      const SizedBox(height: 2),
                      _CommentBody(comment: reply, preview: true),
                    ],
                  ),
                ),
              ],
            ),
    );
  }
}

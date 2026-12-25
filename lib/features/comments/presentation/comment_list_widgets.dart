import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../../shared/theme/app_press.dart';
import '../../../core/config/demo_interactions.dart';
import '../../../shared/widgets/app_glyph.dart';
import '../../../shared/widgets/app_image.dart';
import '../../artists/presentation/artist_avatar.dart';
import '../../content_control/application/content_control_providers.dart';
import '../../content_control/domain/content_controls.dart';
import '../application/comment_providers.dart';
import '../application/novel_comment_tools.dart';
import '../domain/comment.dart';
import '../domain/comment_display.dart';
import 'novel_comment_translation.dart';

class CommentWorkHeader extends StatelessWidget {
  const CommentWorkHeader({
    required this.query,
    required this.work,
    this.compact = false,
    super.key,
  });
  final bool compact;
  final CommentQuery query;
  final CommentWorkContext? work;
  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return Container(
      key: const ValueKey('comment-work'),
      constraints: BoxConstraints(minHeight: compact ? 50 : 54),
      padding: EdgeInsets.fromLTRB(16, 0, 16, compact ? 2 : 6),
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
            child: Padding(
              padding: EdgeInsets.only(top: compact ? 5 : 0),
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
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(l.commentViewWork),
                const SizedBox(width: 4),
                const AppGlyphIcon(AppGlyph.chevronRight, size: 11),
              ],
            ),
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
  final VoidCallback? onReply;
  final VoidCallback onMore;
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
      parentId: comment.parentId ?? comment.id,
    );
    final tools = query.resource == CommentResource.novel
        ? ref.watch(novelCommentToolsProvider)
        : null;
    final canTranslate = tools?.canTranslate(comment) == true;
    final translation = canTranslate
        ? ref.watch(commentTranslationProvider(replyQuery))
        : null;
    final showReplies = query.parentId == null && comment.hasReplies;
    final sample = ref.watch(demoInteractionsProvider);
    final openPreview =
        (tools != null || sample) && showReplies && widget.expandReplies;
    void openReplies() => GoRouter.maybeOf(context)?.push(
      '/${query.resourcePath}/${Uri.encodeComponent(query.artworkId)}/comments/${Uri.encodeComponent(comment.id)}/replies',
    );
    final actions = translation != null && comment.parentId == null
        ? NovelCommentTranslation(
            thread: replyQuery,
            translation: translation,
            onReply: widget.onReply,
            onReadReplies: showReplies && !openPreview ? openReplies : null,
          )
        : null;
    return Padding(
      // The action target already includes space below the visible label.
      padding: EdgeInsets.fromLTRB(
        20,
        12,
        20,
        actions != null && !openPreview ? 0 : 12,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ArtistAvatar(artist: comment.author, size: 36),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _CommentHeader(
                  comment: comment,
                  name: name,
                  actions: actions,
                  translatedText: translation?.text[comment.id],
                  isAuthor:
                      widget.authorId != null &&
                      comment.author.id == widget.authorId,
                  onMore: widget.onMore,
                ),
                if (actions == null &&
                    (!comment.isUnavailable || (showReplies && !openPreview)))
                  Wrap(
                    spacing: 8,
                    children: [
                      if (!comment.isUnavailable)
                        TextButton.icon(
                          key: ValueKey('comment-reply-${comment.id}'),
                          onPressed: widget.onReply,
                          style: TextButton.styleFrom(
                            minimumSize: const Size(48, 48),
                            padding: EdgeInsets.zero,
                            foregroundColor: colors.onSurfaceVariant,
                            textStyle: const TextStyle(
                              fontFamily: 'Noto Sans SC',
                              fontSize: 10,
                            ),
                          ).withoutPressOverlay(),
                          icon: const Icon(
                            Icons.subdirectory_arrow_right,
                            size: 13,
                          ),
                          label: Text(l.commentReply),
                        ),
                      if (showReplies && !openPreview)
                        TextButton(
                          key: ValueKey('comment-replies-${comment.id}'),
                          onPressed: openReplies,
                          style: TextButton.styleFrom(
                            minimumSize: const Size(48, 48),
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
                if (showReplies && widget.expandReplies)
                  _ReplyPreview(
                    query: replyQuery,
                    authorId: sample ? widget.authorId : null,
                    translations: translation?.text ?? const {},
                    onOpen: openPreview ? openReplies : null,
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _CommentHeader extends StatelessWidget {
  const _CommentHeader({
    required this.comment,
    required this.name,
    required this.isAuthor,
    required this.actions,
    required this.translatedText,
    required this.onMore,
  });
  final Comment comment;
  final String name;
  final String? translatedText;
  final bool isAuthor;
  final Widget? actions;
  final VoidCallback onMore;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n, colors = Theme.of(context).colorScheme;
    final metadata = Row(
      children: [
        Expanded(
          child: Wrap(
            spacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(name, style: const TextStyle(fontSize: 12, height: 17 / 12)),
              if (isAuthor)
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
            style: TextStyle(fontSize: 9, color: colors.onSurfaceVariant),
          ),
      ],
    );
    final more = SizedBox.square(
      dimension: 48,
      child: IconButton(
        key: ValueKey('comment-more-${comment.id}'),
        tooltip: l.commentMore,
        alignment: Alignment.topRight,
        padding: const EdgeInsets.only(top: 2),
        highlightColor: Colors.transparent,
        color: colors.onSurfaceVariant,
        onPressed: onMore,
        icon: const AppGlyphIcon(AppGlyph.more, size: 14),
      ),
    );
    final body = _CommentBody(comment: comment, translatedText: translatedText);
    if (MediaQuery.textScalerOf(context).scale(12) > 15 ||
        MediaQuery.sizeOf(context).width < 360) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: metadata),
              more,
            ],
          ),
          const SizedBox(height: 4),
          body,
          ?actions,
        ],
      );
    }
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              metadata,
              SizedBox(height: actions != null ? 5 : 4),
              body,
              ?actions,
            ],
          ),
        ),
        more,
      ],
    );
  }
}

String _date(DateTime date) {
  final local = date.toLocal();
  return '${local.year}-${local.month.toString().padLeft(2, '0')}-${local.day.toString().padLeft(2, '0')}';
}

class _CommentBody extends StatelessWidget {
  const _CommentBody({
    required this.comment,
    this.translatedText,
    this.preview = false,
  });
  final String? translatedText;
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
        translatedText ?? comment.text,
        key: ValueKey('comment-preview-body-${comment.id}'),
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
      translatedText ?? comment.text,
      key: ValueKey('comment-body-${comment.id}'),
      style: const TextStyle(fontSize: 12, height: 1.5),
    );
  }
}

class _ReplyPreview extends ConsumerWidget {
  const _ReplyPreview({
    required this.query,
    required this.translations,
    required this.authorId,
    this.onOpen,
  });
  final String? authorId;
  final Map<String, String> translations;
  final VoidCallback? onOpen;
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
    final colors = Theme.of(context).colorScheme;
    final card = Container(
      key: ValueKey('comment-preview-${query.parentId}'),
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: onOpen != null && colors.brightness == Brightness.light
            ? const Color(0xfff6f7f9)
            : colors.surfaceContainerLow,
        borderRadius: BorderRadius.circular(onOpen != null ? 10 : 8),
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
                            : authorId != null && authorId == reply.author.id
                            ? '${reply.author.name} · ${l.commentAuthorBadge}'
                            : reply.author.name,
                        style: const TextStyle(fontSize: 10, height: 1.4),
                      ),
                      const SizedBox(height: 2),
                      _CommentBody(
                        comment: reply,
                        translatedText: translations[reply.id],
                        preview: true,
                      ),
                    ],
                  ),
                ),
              ],
            ),
    );
    if (onOpen == null) return card;
    return Semantics(
      label: l.commentReadReplies,
      button: true,
      child: InkWell(
        key: ValueKey('comment-replies-${query.parentId}'),
        borderRadius: BorderRadius.circular(10),
        onTap: onOpen,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: Align(alignment: Alignment.topLeft, child: card),
        ),
      ),
    );
  }
}

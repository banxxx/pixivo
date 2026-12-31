import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../../app/theme/app_theme.dart';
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

const _commentAvatarDecodeWidth = 324;
const _commentTextWeight = FontWeight(425);

TextStyle _authorNameStyle(ColorScheme colors, {bool preview = false}) {
  return TextStyle(
    fontFamily: 'Noto Sans SC',
    fontSize: preview ? 10 : 12,
    height: preview ? 1.4 : 17 / 12,
    color: colors.onSurface,
    fontWeight: _commentTextWeight,
  );
}

String? _relativeTime(AppLocalizations l, DateTime? createdAt) {
  if (createdAt == null) return null;
  final age = DateTime.now().toUtc().difference(createdAt.toUtc());
  if (age.isNegative) return null;
  if (age.inDays > 0) return l.latestDaysAgo(age.inDays);
  if (age.inHours > 0) return l.latestHoursAgo(age.inHours);
  return l.latestJustNow;
}

class CommentWorkHeader extends StatelessWidget {
  const CommentWorkHeader({
    required this.query,
    required this.work,
    this.compact = false,
    this.contentLift = 0,
    super.key,
  }) : assert(contentLift >= 0 && contentLift <= 4);
  final bool compact;
  final double contentLift;
  final CommentQuery query;
  final CommentWorkContext? work;
  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final colors = Theme.of(context).colorScheme;
    final extra = work?.textLength != null
        ? l.novelDetailPageChildren2(work!.textLength.toString())
        : _relativeTime(l, work?.createdAt);
    final gap = compact ? 2.0 : 6.0 - contentLift;
    return Container(
      key: const ValueKey('comment-work'),
      constraints: BoxConstraints(minHeight: 48 + gap),
      padding: EdgeInsets.fromLTRB(16, 0, 16, gap),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Transform.translate(
            offset: Offset(0, -contentLift),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: SizedBox.square(
                key: const ValueKey('comment-work-thumb'),
                dimension: 44,
                child: work?.thumbnail == null
                    ? ColoredBox(
                        color: colors.surfaceContainerLow,
                        child: const Icon(Icons.image_outlined, size: 20),
                      )
                    : AppImage(
                        uri: work!.thumbnail,
                        minDecodeWidth: 132,
                        filterQuality: FilterQuality.low,
                      ),
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(top: (compact ? 5 : 4.25) - contentLift),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    work?.title ?? l.commentWorkUnavailable,
                    key: const ValueKey('comment-work-title'),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily: 'Noto Sans JP',
                      fontFamilyFallback: const ['Noto Sans SC', 'Inter'],
                      fontSize: 13,
                      height: 19 / 13,
                      color: colors.onSurface,
                      fontWeight: _commentTextWeight,
                    ),
                  ),
                  if (work != null) ...[
                    if (!compact) const SizedBox(height: 3.25),
                    Text(
                      extra == null
                          ? work!.author.name
                          : '${work!.author.name} · $extra',
                      key: const ValueKey('comment-work-subtitle'),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 10,
                        height: 1.4,
                        fontWeight: FontWeight.w400,
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                  ],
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
              minimumSize: const Size(48, 48),
              alignment: Alignment.centerRight,
              padding: EdgeInsets.only(bottom: 4 + 2 * contentLift),
              textStyle: const TextStyle(
                fontFamily: 'Noto Sans SC',
                fontSize: 11,
                fontWeight: FontWeight.w400,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(l.commentViewWork),
                const SizedBox(width: 2),
                const AppGlyphIcon(AppGlyph.chevronRight, size: 13),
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
    final tools = ref.watch(commentToolsProvider(query.resource));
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
        0,
        20,
        query.resource == CommentResource.artwork
            ? (openPreview ? 11 : 12)
            : openPreview
            ? 6
            : 0,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: ArtistAvatar(
              artist: comment.author,
              size: 36,
              minDecodeWidth: _commentAvatarDecodeWidth,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _CommentHeader(
                  comment: comment,
                  novel: query.resource == CommentResource.novel,
                  name: name,
                  actions: query.resource == CommentResource.novel
                      ? actions
                      : null,
                  translatedText: translation?.text[comment.id],
                  isAuthor:
                      widget.authorId != null &&
                      comment.author.id == widget.authorId,
                  onMore: widget.onMore,
                ),
                if (actions != null &&
                    query.resource == CommentResource.artwork)
                  actions,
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
                              height: 14 / 10,
                            ),
                          ).withoutPressOverlay(),
                          icon: const AppGlyphIcon(
                            AppGlyph.commentReply,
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
                            foregroundColor: colors.onSurfaceVariant,
                            textStyle: const TextStyle(
                              fontFamily: 'Noto Sans SC',
                              fontSize: 10,
                              height: 14 / 10,
                            ),
                          ),
                          child: Text(l.commentReadReplies),
                        ),
                    ],
                  ),
                if (showReplies && widget.expandReplies)
                  _ReplyPreview(
                    query: replyQuery,
                    authorId: widget.authorId,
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
    required this.novel,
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
  final bool novel;
  final Widget? actions;
  final VoidCallback onMore;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n, colors = Theme.of(context).colorScheme;
    final timeLabel = _relativeTime(l, comment.createdAt);
    final stacked =
        MediaQuery.textScalerOf(context).scale(12) <= 15 &&
        MediaQuery.sizeOf(context).width >= 360;
    final identity = [
      Text(name, style: _authorNameStyle(colors)),
      if (isAuthor)
        Container(
          key: ValueKey('comment-author-${comment.id}'),
          constraints: const BoxConstraints(minWidth: 29),
          padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
          decoration: BoxDecoration(
            color: colors.primaryContainer,
            borderRadius: BorderRadius.circular(4),
          ),
          child: Text(
            l.commentAuthorBadge,
            style: TextStyle(
              fontSize: 9,
              height: 13 / 9,
              fontWeight: FontWeight.w400,
              color: colors.primary,
            ),
          ),
        ),
    ];
    final time = timeLabel == null
        ? null
        : ConstrainedBox(
            key: ValueKey('comment-time-slot-${comment.id}'),
            constraints: const BoxConstraints(minWidth: 35),
            child: Text(
              timeLabel,
              key: ValueKey('comment-time-${comment.id}'),
              style: TextStyle(
                fontSize: 9,
                height: 13 / 9,
                fontWeight: FontWeight.w400,
                color: colors.onSurfaceVariant,
              ),
            ),
          );
    // On narrow screens, let the timestamp flow after the name and badge
    // instead of reserving its full width on every line of the name.
    final metadata = stacked
        ? Row(
            children: [
              Expanded(
                child: Wrap(
                  spacing: 6.75,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: identity,
                ),
              ),
              ?time,
            ],
          )
        : Wrap(
            spacing: 6.75,
            runSpacing: 2,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [...identity, ?time],
          );
    final more = SizedBox.square(
      dimension: 48,
      child: IconButton(
        key: ValueKey('comment-more-${comment.id}'),
        tooltip: l.commentMore,
        alignment: Alignment.topRight,
        // Align the dots with the 17 dp metadata row below its 12 dp inset.
        padding: EdgeInsets.only(top: stacked ? 13.5 : 2),
        highlightColor: Colors.transparent,
        color: AppColors.commentMutedIconFor(colors.brightness),
        onPressed: onMore,
        icon: const AppGlyphIcon(AppGlyph.more, size: 14),
      ),
    );
    final body = _CommentBody(
      comment: comment,
      translatedText: translatedText,
      novelStamp: novel,
    );
    if (!stacked) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 12),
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
    return LayoutBuilder(
      builder: (context, constraints) => Stack(
        clipBehavior: Clip.none,
        children: [
          // Keep the menu behind selectable text. Its centre is in the
          // metadata row, even when the first line runs to the right edge.
          Positioned(top: 0, right: 0, child: more),
          SizedBox(
            width: constraints.maxWidth,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ConstrainedBox(
                  constraints: BoxConstraints(minHeight: novel ? 52 : 60),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(top: 12, right: 20),
                        child: IgnorePointer(child: metadata),
                      ),
                      SizedBox(height: actions != null ? 5 : 4),
                      SizedBox(width: double.infinity, child: body),
                    ],
                  ),
                ),
                ?actions,
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _CommentBody extends StatelessWidget {
  const _CommentBody({
    required this.comment,
    this.translatedText,
    this.preview = false,
    this.novelStamp = false,
  });
  final String? translatedText;
  final Comment comment;
  final bool preview;
  final bool novelStamp;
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
      final tile = SizedBox.square(
        dimension: preview
            ? 36
            : novelStamp
            ? 80
            : 72,
        child: stamp.image == null
            ? Center(
                child: Text(
                  l.commentsPageChild5(stamp.id),
                  style: const TextStyle(fontSize: 10),
                ),
              )
            : AppImage(uri: stamp.image, fit: BoxFit.contain),
      );
      return novelStamp
          ? Align(alignment: Alignment.centerLeft, child: tile)
          : tile;
    }
    if (preview) {
      final colors = Theme.of(context).colorScheme;
      return Text(
        translatedText ?? comment.text,
        key: ValueKey('comment-preview-body-${comment.id}'),
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          fontSize: 10,
          height: 1.45,
          fontWeight: FontWeight.w400,
          color: colors.onSurfaceVariant,
        ),
      );
    }
    // Thin white strokes gain more apparent weight on low-density screens.
    // Scale the optical correction with the rendered size, including zoom.
    final pixelSize =
        MediaQuery.textScalerOf(context).scale(12) *
        MediaQuery.devicePixelRatioOf(context);
    final darkWeight = FontWeight.lerp(
      const FontWeight(275),
      _commentTextWeight,
      ((pixelSize - 12) / 18).clamp(0.0, 1.0),
    );
    return SelectableText(
      translatedText ?? comment.text,
      key: ValueKey('comment-body-${comment.id}'),
      style: TextStyle(
        fontFamily: 'Noto Sans SC',
        fontSize: 12,
        height: 1.5,
        fontWeight: Theme.of(context).brightness == Brightness.dark
            ? darkWeight
            : _commentTextWeight,
        color: Theme.of(context).colorScheme.onSurface,
      ),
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
      // A single line can round down on Android. Keep the painted card
      // inside the 48 dp tap target and let longer replies grow naturally.
      constraints: onOpen != null && reply != null && !hidden
          ? const BoxConstraints(minHeight: 47)
          : null,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: onOpen != null && colors.brightness == Brightness.light
            ? const Color(0xfff6f7f9)
            : colors.surfaceContainerLow,
        borderRadius: BorderRadius.circular(10),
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
                ArtistAvatar(
                  artist: reply.author,
                  size: 20,
                  // Share the main avatar's decoded asset, keeping network
                  // thumbnails at their original request size.
                  minDecodeWidth: reply.author.avatarUrl?.scheme == 'asset'
                      ? _commentAvatarDecodeWidth
                      : 60,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        spacing: 4,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Transform.translate(
                            offset: const Offset(0, 1),
                            child: Text(
                              reply.author.name.isEmpty
                                  ? l.commentsPageBuild
                                  : reply.author.name,
                              style: _authorNameStyle(colors, preview: true),
                            ),
                          ),
                          if (authorId != null && authorId == reply.author.id)
                            Container(
                              key: ValueKey(
                                'comment-preview-author-${reply.id}',
                              ),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 4,
                              ),
                              decoration: BoxDecoration(
                                color: colors.primaryContainer,
                                borderRadius: BorderRadius.circular(3),
                              ),
                              child: Text(
                                l.commentAuthorBadge,
                                style: TextStyle(
                                  fontSize: 8,
                                  height: 1.5,
                                  fontWeight: FontWeight.w400,
                                  color: colors.primary,
                                ),
                              ),
                            ),
                        ],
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

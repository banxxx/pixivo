import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart' show NumberFormat;
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../../shared/theme/app_press.dart';
import '../../../core/config/demo_interactions.dart';
import '../../content_control/application/demo_social.dart';
import '../../content_control/presentation/demo_social_sheet.dart';
import '../../../shared/widgets/app_glyph.dart';
import '../../../shared/widgets/app_action_feedback.dart';
import '../../../shared/widgets/app_modal.dart';
import '../../artists/presentation/artist_avatar.dart';
import '../../artworks/application/artwork_account_scope.dart';
import '../../content_control/application/demo_blocks.dart';
import '../../auth/application/auth_providers.dart';
import '../../content_control/application/content_control_providers.dart';
import '../../content_control/domain/content_controls.dart';
import '../application/comment_providers.dart';
import '../application/comment_view_providers.dart';
import '../application/novel_comment_tools.dart';
import '../domain/comment.dart';
import '../domain/comment_display.dart';
import 'comment_actions_sheet.dart';
import 'comment_composer_sheet.dart';
import 'comment_display_sheet.dart';
import 'comment_labels.dart';
import 'comment_list_widgets.dart';
import 'novel_comment_composer.dart';
import 'novel_comment_hide_dialog.dart';
import 'novel_comment_removal.dart';
import 'novel_comment_status.dart';

class CommentsPage extends ConsumerWidget {
  const CommentsPage({required this.query, super.key});
  final CommentQuery query;
  @override
  Widget build(BuildContext context, WidgetRef ref) => _CommentsContent(
    key: ValueKey((
      query,
      ref.watch(artworkAccountScopeProvider),
      ref.watch(commentRepositoryProvider),
      ref.watch(currentUserIdProvider),
    )),
    query: query,
  );
}

class _CommentsContent extends ConsumerStatefulWidget {
  const _CommentsContent({required this.query, super.key});
  final CommentQuery query;
  @override
  ConsumerState<_CommentsContent> createState() => _CommentsContentState();
}

class _CommentsContentState extends ConsumerState<_CommentsContent> {
  Object get _identity =>
      ref.read(commentActionScopeProvider(widget.query.root));
  bool _acting = false;
  bool _owns(Object owner) =>
      mounted &&
      owner == _identity &&
      ref.read(commentWriteAccessProvider(widget.query));

  Future<void> _compose({Comment? target, bool focus = false}) async {
    if (widget.query.resource != CommentResource.novel &&
        !ref.read(commentWriteAccessProvider(widget.query))) {
      return;
    }
    if (ref.read(currentUserIdProvider) == null) {
      context.push(
        widget.query.resource == CommentResource.novel
            ? Uri(
                path: '/login',
                queryParameters: {
                  'next':
                      '/novels/${Uri.encodeComponent(widget.query.artworkId)}/comments'
                      '${widget.query.parentId == null ? '' : '/${Uri.encodeComponent(widget.query.parentId!)}/replies'}',
                },
              ).toString()
            : '/settings/account',
      );
      return;
    }
    final query = target == null
        ? widget.query
        : CommentQuery(
            widget.query.artworkId,
            resource: widget.query.resource,
            parentId: widget.query.parentId ?? target.id,
          );
    if (query.resource == CommentResource.novel) {
      final owner = _identity;
      final sent = await showAppDialog<bool>(
        context: context,
        useSafeArea: false,
        barrierDismissible: false,
        builder: (_) => NovelCommentComposer(
          query: query,
          replyName:
              target?.author.name ??
              ref
                  .read(commentsProvider(query.root))
                  .items
                  .where((c) => c.id == query.parentId)
                  .firstOrNull
                  ?.author
                  .name,
          autofocus: focus,
        ),
      );
      if (mounted && owner == _identity && sent == true) {
        _message(context.l10n.ncSent);
      }
      return;
    }
    await showAppBottomSheet<void>(
      context: context,
      showDragHandle: false,
      backgroundColor: Colors.transparent,
      builder: (_) => CommentComposerSheet(
        query: query,
        replyName: target?.author.name,
        autofocus: focus,
      ),
    );
  }

  Future<void> _display() async {
    final owner = _identity;
    final next = await showAppBottomSheet<CommentDisplay>(
      context: context,
      showDragHandle: false,
      backgroundColor: Colors.transparent,
      builder: (_) => CommentDisplaySheet(
        query: widget.query,
        initial: ref.read(commentDisplayProvider(widget.query)),
        demo:
            widget.query.resource == CommentResource.novel &&
            ref.read(novelCommentToolsProvider) != null,
      ),
    );
    if (_owns(owner) && next != null) {
      ref.read(commentDisplayProvider(widget.query).notifier).apply(next);
    }
  }

  Future<void> _more(Comment comment) async {
    if (_acting || !ref.read(commentWriteAccessProvider(widget.query))) return;
    _acting = true;
    try {
      final owner = _identity;
      final action = await showAppBottomSheet<CommentMenuAction>(
        context: context,
        showDragHandle: false,
        backgroundColor: Colors.transparent,
        builder: (_) =>
            CommentActionsSheet(comment: comment, query: widget.query),
      );
      if (!mounted || !_owns(owner) || action == null) return;
      final l = context.l10n;
      if (action == CommentMenuAction.report) {
        if (ModalRoute.isCurrentOf(context) == true &&
            ref.read(commentWriteAccessProvider(widget.query)) &&
            comment.author.id != ref.read(currentUserIdProvider)) {
          await showDemoSocialSheet(context, (
            SampleAction.commentReport,
            (widget.query.root, comment.id),
          ), comment.author.name);
        }
        return;
      }
      if (action == CommentMenuAction.delete) {
        if (ModalRoute.isCurrentOf(context) != true ||
            widget.query.resource != CommentResource.novel ||
            comment.author.id != ref.read(currentUserIdProvider) ||
            ref.read(novelCommentToolsProvider) == null) {
          return;
        }
        final confirmed = await confirmCommentRemoval(context, widget.query);
        if (!mounted ||
            confirmed != true ||
            !_owns(owner) ||
            ModalRoute.isCurrentOf(context) != true) {
          return;
        }
        await ref
            .read(commentRemovalProvider(widget.query.root).notifier)
            .remove(comment);
        return;
      }
      if (action == CommentMenuAction.reloadRules) {
        ref.invalidate(contentControlsProvider);
        return;
      }
      if (action == CommentMenuAction.copy) {
        try {
          final actions = ref.read(commentActionsProvider);
          if (actions == null || comment.text.isEmpty) return;
          await actions
              .copyText(comment.text)
              .timeout(const Duration(seconds: 20));
          if (_owns(owner)) _message(l.commentCopyDone);
        } catch (_) {
          if (_owns(owner)) {
            _message(l.commentCopyFailed, tone: AppActionFeedbackTone.failure);
          }
        }
        return;
      }
      final id = comment.author.id;
      if (id == null || id == ref.read(currentUserIdProvider)) return;
      final rule = HiddenContentRule(
        kind: HiddenContentKind.artist,
        value: id,
        label: comment.author.name,
      );
      final state = ref.read(contentControlsProvider);
      if (state.isSaving || state.isRestoring || state.restoreFailed) return;
      final hidden = state.value.rules.contains(rule);
      final controller = ref.read(contentControlsProvider.notifier);
      final bool saved;
      if (!hidden && widget.query.resource == CommentResource.novel) {
        final confirmed = await showAppDialog<bool>(
          context: context,
          useSafeArea: false,
          barrierDismissible: false,
          builder: (_) =>
              NovelCommentHideDialog(query: widget.query, rule: rule),
        );
        if (confirmed != true) return;
        saved = true;
      } else {
        saved = await (hidden
            ? controller.removeRule(rule)
            : controller.addRule(rule));
      }
      if (!mounted || !_owns(owner)) return;
      final container = ProviderScope.containerOf(context, listen: false);
      _message(
        saved ? l.commentHiddenSaved : l.commentRuleFailed,
        tone: saved
            ? AppActionFeedbackTone.success
            : AppActionFeedbackTone.failure,
        action: !saved
            ? null
            : SnackBarAction(
                label: l.commentUndo,
                onPressed: () async {
                  if (owner !=
                      container.read(
                        commentActionScopeProvider(widget.query.root),
                      )) {
                    return;
                  }
                  final changed = await (hidden
                      ? controller.addRule(rule)
                      : controller.removeRule(rule));
                  if (_owns(owner) && !changed) {
                    _message(
                      l.commentRuleFailed,
                      tone: AppActionFeedbackTone.failure,
                    );
                  }
                },
              ),
      );
    } finally {
      _acting = false;
    }
  }

  void _message(
    String message, {
    SnackBarAction? action,
    AppActionFeedbackTone tone = AppActionFeedbackTone.success,
  }) {
    presentAppActionFeedback(
      ScaffoldMessenger.of(context),
      appActionFeedback(message: message, action: action, tone: tone),
    );
  }

  @override
  Widget build(BuildContext context) {
    final query = widget.query, l = context.l10n;
    final colors = Theme.of(context).colorScheme;
    final state = ref.watch(commentsProvider(query));
    final controller = ref.read(commentsProvider(query).notifier);
    final display = ref.watch(commentDisplayProvider(query));
    final work = ref.watch(commentWorkContextProvider(query.root));
    final draft = ref.watch(commentSubmissionProvider(query));
    final loggedIn = ref.watch(currentUserIdProvider) != null;
    final novel = query.resource == CommentResource.novel;
    final demo = novel && ref.watch(novelCommentToolsProvider) != null;
    final viewer = demo ? ref.watch(demoCommentArtworkProvider)?.viewer : null;
    final blocked = !novel && ref.watch(artistBlockedProvider(work?.author.id));
    final samples = ref.watch(demoInteractionsProvider);
    final authorThreads = <String>{};
    if (samples &&
        !blocked &&
        query.parentId == null &&
        display.filter == CommentFilter.author &&
        work?.author.id != null) {
      for (final c in state.items.where((item) => item.hasReplies)) {
        final thread = CommentQuery(
          query.artworkId,
          parentId: c.id,
          resource: query.resource,
        );
        if (ref
            .watch(commentsProvider(thread))
            .items
            .any(
              (reply) =>
                  reply.author.id == work!.author.id && !reply.isUnavailable,
            )) {
          authorThreads.add(c.id);
        }
      }
    }
    final filtered = display.filter != CommentFilter.all || display.onlyReplies;
    final items = state.items
        .where(
          (c) =>
              (!display.onlyReplies || c.hasReplies) &&
              switch (display.filter) {
                CommentFilter.all => true,
                CommentFilter.author =>
                  work?.author.id != null &&
                      (c.author.id == work!.author.id ||
                          authorThreads.contains(c.id)),
                CommentFilter.stamps =>
                  c.stamp != null ||
                      (samples && demoInlineSymbols.any(c.text.contains)),
              },
        )
        .toList();
    if (novel && query.parentId != null) {
      final parent = ref
          .watch(commentsProvider(query.root))
          .items
          .where((c) => c.id == query.parentId)
          .firstOrNull;
      if (parent != null && !items.any((c) => c.id == parent.id)) {
        items.insert(0, parent);
      }
    }
    return Scaffold(
      bottomNavigationBar: Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: Container(
          key: const ValueKey('comment-input-bar'),
          decoration: BoxDecoration(
            border: Border(top: BorderSide(color: colors.outlineVariant)),
            color: colors.surface,
          ),
          child: SafeArea(
            top: false,
            minimum: EdgeInsets.fromLTRB(
              16,
              novel ? (loggedIn ? 15 : 7) : 0,
              novel ? 16 : 10,
              novel ? 8 : 0,
            ),
            child: blocked
                ? Padding(
                    padding: const EdgeInsets.all(16),
                    child: Text(l.blockDemoReason, textAlign: TextAlign.center),
                  )
                : novel && !loggedIn
                ? SizedBox(
                    height: 48,
                    child: FilledButton(
                      key: const ValueKey('comment-open-composer'),
                      style: FilledButton.styleFrom(
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      onPressed: () => _compose(),
                      child: Text(l.commentsPageTitle4),
                    ),
                  )
                : Padding(
                    padding: EdgeInsets.symmetric(vertical: novel ? 0 : 7.5),
                    child: Row(
                      children: [
                        if (viewer != null)
                          ArtistAvatar(artist: viewer, size: 30)
                        else
                          CircleAvatar(
                            radius: 15,
                            backgroundColor: colors.surfaceContainerHighest,
                            foregroundColor: colors.onSurfaceVariant,
                            child: const Icon(Icons.person_outline, size: 19),
                          ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: TextButton(
                            key: const ValueKey('comment-open-composer'),
                            style: TextButton.styleFrom(
                              backgroundColor: colors.surfaceContainerLow,
                              alignment: Alignment.centerLeft,
                              minimumSize: const Size(48, 36),
                              tapTargetSize: MaterialTapTargetSize.padded,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 4,
                              ),
                              shape: const StadiumBorder(),
                              foregroundColor: colors.onSurfaceVariant,
                              textStyle: const TextStyle(
                                fontSize: 12,
                                height: 17 / 12,
                                fontFamily: 'Noto Sans SC',
                              ),
                            ).withoutPressOverlay(),
                            onPressed: () => _compose(focus: true),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              spacing: 8,
                              children: [
                                Flexible(
                                  child: Text(
                                    !loggedIn
                                        ? l.commentsPageTitle4
                                        : draft.isUncertain
                                        ? l.commentsPageChild11
                                        : draft.isBusy
                                        ? l.commentsPageChildren4
                                        : draft.draft.isValid
                                        ? l.commentDraftSaved
                                        : query.parentId == null
                                        ? l.commentsPageHintText
                                        : l.commentsPageHintText2,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                if (!novel)
                                  const Icon(
                                    Icons.emoji_emotions_outlined,
                                    size: 16,
                                  ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(width: 4),
                        IconButton(
                          tooltip: l.commentNewTitle,
                          onPressed: () => _compose(),
                          padding: const EdgeInsets.all(6),
                          icon: CircleAvatar(
                            radius: 18,
                            backgroundColor: colors.surfaceContainerHighest,
                            foregroundColor: colors.onSurfaceVariant,
                            child: const Icon(Icons.send_outlined, size: 16),
                          ),
                        ),
                      ],
                    ),
                  ),
          ),
        ),
      ),
      body: SafeArea(
        bottom: false,
        child: Stack(
          fit: StackFit.expand,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(
                  key: const ValueKey('comments-topbar'),
                  constraints: const BoxConstraints(minHeight: 52),
                  padding: const EdgeInsets.only(left: 2, right: 3),
                  child: Row(
                    children: [
                      IconButton(
                        tooltip: l.back,
                        onPressed: () {
                          if (Navigator.canPop(context)) {
                            Navigator.pop(context);
                          } else {
                            GoRouter.maybeOf(context)?.go(
                              '/${query.resourcePath}/${Uri.encodeComponent(query.artworkId)}',
                            );
                          }
                        },
                        icon: const AppGlyphIcon(
                          AppGlyph.chevronLeft,
                          size: 22,
                        ),
                      ),
                      Expanded(
                        child: Row(
                          children: [
                            Flexible(
                              child: Text(
                                query.parentId == null
                                    ? l.commentsPageTitle
                                    : l.commentsPageTitle2,
                                style: const TextStyle(
                                  fontSize: 17,
                                  height: 25 / 17,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                            if (demo ||
                                (query.parentId == null &&
                                    work?.commentCount != null)) ...[
                              const SizedBox(width: 8),
                              Container(
                                key: ValueKey(
                                  demo ? 'nc-demo-badge' : 'comments-count',
                                ),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 7,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: colors.surfaceContainerLow,
                                  borderRadius: BorderRadius.circular(9),
                                ),
                                child: Text(
                                  demo
                                      ? l.ncDemo
                                      : NumberFormat.decimalPattern().format(
                                          work!.commentCount!,
                                        ),
                                  style: TextStyle(
                                    fontSize: 10,
                                    fontFamily: demo ? 'Noto Sans SC' : 'Inter',
                                    height: 1.2,
                                    color: colors.onSurfaceVariant,
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      IconButton(
                        tooltip: l.commentDisplayTitle,
                        onPressed: _display,
                        icon: const AppGlyphIcon(AppGlyph.sliders, size: 22),
                      ),
                    ],
                  ),
                ),
                CommentWorkHeader(query: query.root, work: work, compact: demo),
                Divider(height: 1, thickness: 1, color: colors.outlineVariant),
                if (novel && query.parentId != null)
                  Container(
                    key: const ValueKey('nc-reply-heading'),
                    height: 36,
                    alignment: Alignment.centerLeft,
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: Text(
                      l.ncReplyGroup,
                      style: const TextStyle(fontSize: 13),
                    ),
                  )
                else
                  SingleChildScrollView(
                    key: const ValueKey('comment-filters'),
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Row(
                      children: [
                        for (final entry in [
                          (
                            CommentFilter.all,
                            l.commentAll,
                            Icons.chat_bubble_outline,
                          ),
                          (
                            CommentFilter.author,
                            l.commentAuthorFilter,
                            Icons.brush_outlined,
                          ),
                          (
                            CommentFilter.stamps,
                            l.commentStampFilter,
                            Icons.emoji_emotions_outlined,
                          ),
                        ])
                          Padding(
                            padding: const EdgeInsets.only(right: 16),
                            child: Semantics(
                              selected: display.filter == entry.$1,
                              child: TextButton(
                                key: ValueKey(
                                  'comment-filter-${entry.$1.name}',
                                ),
                                style: TextButton.styleFrom(
                                  minimumSize: const Size(48, 48),
                                  padding: EdgeInsets.zero,
                                  textStyle: const TextStyle(
                                    fontFamily: 'Noto Sans SC',
                                    fontSize: 13,
                                  ),
                                  foregroundColor: display.filter == entry.$1
                                      ? colors.onSurface
                                      : colors.onSurfaceVariant,
                                ).withoutPressOverlay(),
                                onPressed:
                                    entry.$1 == CommentFilter.author &&
                                        work?.author.id == null
                                    ? null
                                    : () => ref
                                          .read(
                                            commentDisplayProvider(query)
                                                .notifier,
                                          )
                                          .apply(
                                            display.copyWith(filter: entry.$1),
                                          ),
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Row(
                                      mainAxisSize: MainAxisSize.min,
                                      spacing: 4,
                                      children: [
                                        Icon(
                                          entry.$3,
                                          size: 13,
                                          color: display.filter == entry.$1
                                              ? colors.primary
                                              : null,
                                        ),
                                        Text(
                                          entry.$2,
                                          style: TextStyle(
                                            height: 19 / 13,
                                            fontWeight:
                                                display.filter == entry.$1
                                                ? FontWeight.w600
                                                : FontWeight.w400,
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 4),
                                    Container(
                                      width: 18,
                                      height: 2,
                                      decoration: BoxDecoration(
                                        color: display.filter == entry.$1
                                            ? colors.primary
                                            : Colors.transparent,
                                        borderRadius: BorderRadius.circular(1),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                Expanded(
                  child:
                      novel &&
                          items.isEmpty &&
                          !state.isInitialLoading &&
                          (state.initialError != null ||
                              (state.hasLoaded && !filtered))
                      ? NovelCommentStatus(
                          error: state.initialError,
                          onRetry: controller.refresh,
                        )
                      : RefreshIndicator(
                          onRefresh: controller.refresh,
                          child: ListView.builder(
                            key: const ValueKey('comments-list'),
                            physics: const AlwaysScrollableScrollPhysics(),
                            scrollCacheExtent: const ScrollCacheExtent.pixels(
                              0,
                            ),
                            padding: const EdgeInsets.only(bottom: 16),
                            itemCount: items.length + 2,
                            itemBuilder: (_, index) {
                              if (index == 0) {
                                return Column(
                                  children: [
                                    if (state.isInitialLoading ||
                                        state.isRefreshing)
                                      LinearProgressIndicator(
                                        semanticsLabel:
                                            l.commentsPageSemanticsLabel,
                                      ),
                                    if (state.initialError != null ||
                                        state.refreshError != null)
                                      ListTile(
                                        title: Text(
                                          commentFailureLabel(
                                            state.initialError ??
                                                state.refreshError,
                                          ),
                                        ),
                                        trailing: TextButton(
                                          onPressed: controller.refresh,
                                          child: Text(l.commentsPageChild),
                                        ),
                                      ),
                                    if (filtered)
                                      Padding(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 20,
                                          vertical: 6,
                                        ),
                                        child: Text(
                                          samples &&
                                                  display.filter ==
                                                      CommentFilter.author
                                              ? l.sampleAuthorFilter
                                              : samples &&
                                                    display.filter ==
                                                        CommentFilter.stamps
                                              ? l.sampleEmojiFilter
                                              : novel &&
                                                    display.filter ==
                                                        CommentFilter.stamps
                                              ? l.naStampFilterHint
                                              : l.commentLocalFilterHint,
                                          style: TextStyle(
                                            fontSize: 11,
                                            color: colors.onSurfaceVariant,
                                          ),
                                        ),
                                      ),
                                    if (state.hasLoaded && items.isEmpty)
                                      Padding(
                                        padding: const EdgeInsets.all(24),
                                        child: Text(
                                          filtered
                                              ? l.commentFilterEmpty
                                              : l.commentsPageChild2,
                                          textAlign: TextAlign.center,
                                        ),
                                      ),
                                  ],
                                );
                              }
                              if (index == items.length + 1) {
                                return Column(
                                  children: [
                                    if (novel && filtered)
                                      TextButton(
                                        key: const ValueKey('nc-view-all'),
                                        onPressed: () => ref
                                            .read(
                                              commentDisplayProvider(query)
                                                  .notifier,
                                            )
                                            .apply(
                                              display.copyWith(
                                                filter: CommentFilter.all,
                                                onlyReplies: false,
                                              ),
                                            ),
                                        child: Text(
                                          l.naViewAll,
                                          style: const TextStyle(fontSize: 11),
                                        ),
                                      ),
                                    if (state.loadMoreError != null && !novel)
                                      Text(
                                        commentFailureLabel(
                                          state.loadMoreError,
                                        ),
                                      ),
                                    if (state.isLoadingMore)
                                      const Center(
                                        child: CircularProgressIndicator(),
                                      )
                                    else if (state.canLoadMore)
                                      TextButton(
                                        onPressed: controller.loadMore,
                                        child: Text(
                                          novel && state.loadMoreError != null
                                              ? l.ncAppendRetry
                                              : l.commentsPageChild3,
                                        ),
                                      ),
                                    if (state.cursorLoopDetected)
                                      TextButton(
                                        onPressed: controller.refresh,
                                        child: Text(l.commentsPageChild4),
                                      ),
                                  ],
                                );
                              }
                              final comment = items[index - 1];
                              return CommentListRow(
                                key: ValueKey('comment-${comment.id}'),
                                comment: comment,
                                query: query,
                                authorId: work?.author.id,
                                expandReplies: display.expandReplies,
                                onReply: blocked
                                    ? null
                                    : () => _compose(target: comment),
                                onMore: () => _more(comment),
                              );
                            },
                          ),
                        ),
                ),
              ],
            ),
            if (demo) NovelCommentRemovalFeedback(query: query),
          ],
        ),
      ),
    );
  }
}

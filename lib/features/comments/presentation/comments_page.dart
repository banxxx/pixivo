import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../../shared/widgets/app_glyph.dart';
import '../../../shared/widgets/app_action_feedback.dart';
import '../../../shared/widgets/app_modal.dart';
import '../../artworks/application/artwork_account_scope.dart';
import '../../auth/application/auth_providers.dart';
import '../../content_control/application/content_control_providers.dart';
import '../../content_control/domain/content_controls.dart';
import '../application/comment_providers.dart';
import '../application/comment_view_providers.dart';
import '../domain/comment.dart';
import '../domain/comment_display.dart';
import 'comment_actions_sheet.dart';
import 'comment_composer_sheet.dart';
import 'comment_display_sheet.dart';
import 'comment_labels.dart';
import 'comment_list_widgets.dart';
import 'novel_comment_composer.dart';
import 'novel_comment_hide_dialog.dart';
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
    final filtered = display.filter != CommentFilter.all || display.onlyReplies;
    final items = state.items
        .where(
          (c) =>
              (!display.onlyReplies || c.hasReplies) &&
              switch (display.filter) {
                CommentFilter.all => true,
                CommentFilter.author =>
                  work?.author.id != null && c.author.id == work!.author.id,
                CommentFilter.stamps => c.stamp != null,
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
              novel ? (loggedIn ? 15 : 7) : 8,
              16,
              novel ? 8 : 4,
            ),
            child: novel && !loggedIn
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
                : Row(
                    children: [
                      const Icon(Icons.person_outline, size: 30),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextButton(
                          key: const ValueKey('comment-open-composer'),
                          style: TextButton.styleFrom(
                            backgroundColor: colors.surfaceContainerLow,
                            alignment: Alignment.centerLeft,
                            minimumSize: const Size(48, 48),
                            foregroundColor: colors.onSurfaceVariant,
                            textStyle: const TextStyle(
                              fontSize: 12,
                              fontFamily: 'Noto Sans SC',
                            ),
                          ),
                          onPressed: () => _compose(focus: true),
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
                      ),
                      const SizedBox(width: 6),
                      IconButton(
                        tooltip: l.commentNewTitle,
                        onPressed: () => _compose(),
                        icon: const Icon(Icons.send_outlined, size: 18),
                      ),
                    ],
                  ),
          ),
        ),
      ),
      body: SafeArea(
        bottom: false,
        child: Column(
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
                    icon: const AppGlyphIcon(AppGlyph.chevronLeft, size: 22),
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
                            ),
                          ),
                        ),
                        if (query.parentId == null &&
                            work?.commentCount != null) ...[
                          const SizedBox(width: 8),
                          Container(
                            key: const ValueKey('comments-count'),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: colors.surfaceContainerLow,
                              borderRadius: BorderRadius.circular(9),
                            ),
                            child: Text(
                              '${work!.commentCount}',
                              style: TextStyle(
                                fontSize: 10,
                                fontFamily: 'Inter',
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
            CommentWorkHeader(query: query.root, work: work),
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
                        child: TextButton.icon(
                          key: ValueKey('comment-filter-${entry.$1.name}'),
                          style: TextButton.styleFrom(
                            minimumSize: const Size(48, 44),
                            tapTargetSize: novel
                                ? MaterialTapTargetSize.shrinkWrap
                                : MaterialTapTargetSize.padded,
                            padding: EdgeInsets.zero,
                            textStyle: const TextStyle(
                              fontFamily: 'Noto Sans SC',
                              fontSize: 13,
                            ),
                            foregroundColor: display.filter == entry.$1
                                ? colors.primary
                                : colors.onSurfaceVariant,
                          ),
                          onPressed:
                              entry.$1 == CommentFilter.author &&
                                  work?.author.id == null
                              ? null
                              : () => ref
                                    .read(
                                      commentDisplayProvider(query).notifier,
                                    )
                                    .apply(display.copyWith(filter: entry.$1)),
                          icon: Icon(entry.$3, size: 13),
                          label: Text(entry.$2),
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
                        scrollCacheExtent: const ScrollCacheExtent.pixels(0),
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
                                      novel &&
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
                                    commentFailureLabel(state.loadMoreError),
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
                            onReply: () => _compose(target: comment),
                            onMore: () => _more(comment),
                          );
                        },
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

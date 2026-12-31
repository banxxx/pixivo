import 'package:flutter/services.dart' show SystemUiOverlayStyle;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart' show NumberFormat;
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../../app/theme/app_theme.dart';
import '../../../shared/theme/app_press.dart';
import '../../../core/config/demo_interactions.dart';
import '../../content_control/application/demo_social.dart';
import '../../content_control/presentation/demo_social_sheet.dart';
import '../../../shared/widgets/app_glyph.dart';
import '../../../shared/widgets/app_action_feedback.dart';
import '../../../shared/widgets/app_modal.dart';
import '../../../shared/widgets/page_header.dart' show MessagePlacement;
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
import 'artwork_comment_status.dart';
import 'comment_actions_sheet.dart';
import 'comment_composer_sheet.dart';
import 'comment_display_sheet.dart';
import 'comment_labels.dart';
import 'comment_list_widgets.dart';
import 'comment_sheet.dart';
import 'novel_comment_composer.dart';
import 'novel_comment_hide_dialog.dart';
import 'novel_comment_removal.dart';
import 'novel_comment_status.dart';

class CommentsPage extends ConsumerWidget {
  const CommentsPage({required this.query, super.key});
  final CommentQuery query;
  @override
  Widget build(BuildContext context, WidgetRef ref) =>
      AnnotatedRegion<SystemUiOverlayStyle>(
        value: Theme.of(context).brightness == Brightness.dark
            ? SystemUiOverlayStyle.light
            : SystemUiOverlayStyle.dark,
        child: _CommentsContent(
          key: ValueKey((
            query,
            ref.watch(artworkAccountScopeProvider),
            ref.watch(commentRepositoryProvider),
            ref.watch(currentUserIdProvider),
          )),
          query: query,
        ),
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
        barrierColor: commentSheetScrim(context),
        builder: (context) => Theme(
          data: novelCommentTheme(context),
          child: NovelCommentComposer(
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
        ),
      );
      if (mounted && owner == _identity && sent == true) {
        _message(context.l10n.ncSent, showCloseButton: true);
      }
      return;
    }
    await showAppBottomSheet<void>(
      context: context,
      showDragHandle: false,
      backgroundColor: Colors.transparent,
      barrierColor: commentSheetScrim(context),
      builder: (context) => Theme(
        data: commentSheetTheme(context),
        child: CommentComposerSheet(
          query: query,
          replyName: target?.author.name,
          autofocus: focus,
        ),
      ),
    );
  }

  Future<void> _display() async {
    final owner = _identity;
    final next = await showAppBottomSheet<CommentDisplay>(
      context: context,
      showDragHandle: false,
      backgroundColor: Colors.transparent,
      barrierColor: commentSheetScrim(context),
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
      final artwork = widget.query.resource == CommentResource.artwork;
      final action = await showAppBottomSheet<CommentMenuAction>(
        context: context,
        showDragHandle: false,
        backgroundColor: Colors.transparent,
        barrierColor: commentSheetScrim(context),
        builder: (context) => Theme(
          data: artwork
              ? commentSheetTheme(context)
              : novelCommentTheme(context),
          child: CommentActionsSheet(comment: comment, query: widget.query),
        ),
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
          barrierColor: commentSheetScrim(context),
          builder: (context) => Theme(
            data: novelCommentTheme(context),
            child: NovelCommentHideDialog(query: widget.query, rule: rule),
          ),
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
    bool showCloseButton = false,
  }) {
    presentAppActionFeedback(
      ScaffoldMessenger.of(context),
      appActionFeedback(
        message: message,
        action: action,
        tone: tone,
        showCloseButton: showCloseButton,
        backgroundColor:
            showCloseButton && Theme.of(context).brightness == Brightness.dark
            ? AppColors.commentDarkBorder
            : null,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final query = widget.query, l = context.l10n;
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final colors = theme.colorScheme.copyWith(
      surface: dark ? AppColors.commentDarkBackground : AppColors.background,
      onSurface: dark ? AppColors.commentDarkText : AppColors.ink,
      onSurfaceVariant: dark
          ? AppColors.commentDarkTextSecondary
          : AppColors.secondary,
      primary: dark ? AppColors.commentDarkAccent : AppColors.accent,
      onPrimary: Colors.white,
      primaryContainer: dark
          ? AppColors.commentDarkAccentSoft
          : AppColors.accentSoft,
      onPrimaryContainer: dark
          ? AppColors.commentDarkAccent
          : const Color(0xFF2458D3),
      outline: dark ? AppColors.commentDarkTextMuted : AppColors.secondary,
      outlineVariant: dark ? AppColors.commentDarkBorder : AppColors.line,
      surfaceContainerLow: dark
          ? AppColors.commentDarkSurface
          : const Color(0xFFF6F7F9),
      surfaceContainerHighest: dark
          ? AppColors.commentDarkRaisedSurface
          : const Color(0xFFEDF0F5),
    );
    final commentTheme = theme.copyWith(
      colorScheme: colors,
      scaffoldBackgroundColor: colors.surface,
      canvasColor: colors.surface,
    );
    final mutedIcon = AppColors.commentMutedIconFor(theme.brightness);
    final state = ref.watch(commentsProvider(query));
    final controller = ref.read(commentsProvider(query).notifier);
    final display = ref.watch(commentDisplayProvider(query));
    final work = ref.watch(commentWorkContextProvider(query.root));
    final draft = ref.watch(commentSubmissionProvider(query));
    final loggedIn = ref.watch(currentUserIdProvider) != null;
    final novel = query.resource == CommentResource.novel;
    final demo = novel && ref.watch(novelCommentToolsProvider) != null;
    final viewer = ref.watch(commentViewerProvider(query.resource));
    final blocked = !novel && ref.watch(artistBlockedProvider(work?.author.id));
    final samples = ref.watch(demoInteractionsProvider);
    final sampleArtworkRoot =
        samples &&
        !novel &&
        query.parentId == null &&
        work?.commentCount != null;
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
    final keyboard = MediaQuery.viewInsetsOf(context).bottom;
    final artworkRoot = !novel && query.parentId == null;
    final artworkStatus =
        !novel &&
        items.isEmpty &&
        !state.isInitialLoading &&
        !state.isRefreshing &&
        !state.isLoadingMore &&
        state.nextCursor == null &&
        !state.cursorLoopDetected &&
        (state.initialError != null ||
            state.refreshError != null ||
            (state.hasLoaded && !filtered));
    // Taller status bars can use the spare space in the two header rows.
    // Keep both 48 dp targets below SafeArea and let large text grow.
    final extraTop = artworkRoot
        ? (MediaQuery.paddingOf(context).top - 44).clamp(0.0, 8.0)
        : 0.0;
    final toolbarHeight = 52.0 - extraTop.clamp(0.0, 4.0);
    final workLift = (extraTop - 4).clamp(0.0, 4.0);
    // The toolbar's center moves half as far as the inset while it can
    // shrink, then follows the inset. Keep the targets in their own rows.
    final titleLift = (extraTop + workLift) / 2;
    return Theme(
      data: commentTheme,
      child: Scaffold(
        bottomNavigationBar: Padding(
          padding: EdgeInsets.only(bottom: keyboard),
          child: Container(
            key: const ValueKey('comment-input-bar'),
            // Keep the composer at the top of its design footprint. SafeArea
            // can still grow the bar for larger insets and scaled text.
            constraints: artworkRoot && keyboard == 0
                ? const BoxConstraints(minHeight: 98)
                : null,
            decoration: BoxDecoration(
              border: Border(top: BorderSide(color: colors.outlineVariant)),
              color: colors.surface,
            ),
            child: Align(
              alignment: Alignment.topCenter,
              heightFactor: 1,
              child: SafeArea(
                top: false,
                minimum: EdgeInsets.fromLTRB(
                  16,
                  novel ? (loggedIn ? 8 : 15) : 0,
                  10,
                  novel ? 8 : 0,
                ),
                child: blocked
                    ? Padding(
                        padding: const EdgeInsets.all(16),
                        child: Text(
                          l.blockDemoReason,
                          textAlign: TextAlign.center,
                        ),
                      )
                    : novel && !loggedIn
                    ? Padding(
                        padding: const EdgeInsets.only(right: 6),
                        child: SizedBox(
                          width: double.infinity,
                          child: FilledButton(
                            key: const ValueKey('comment-open-composer'),
                            style: novelCommentActionStyle(context),
                            onPressed: () => _compose(),
                            child: Text(l.commentsPageTitle4),
                          ),
                        ),
                      )
                    : Padding(
                        padding: EdgeInsets.symmetric(
                          vertical: novel ? 0 : 7.5,
                        ),
                        child: Row(
                          children: [
                            if (viewer != null)
                              ArtistAvatar(
                                artist: viewer,
                                size: 30,
                                minDecodeWidth: 90,
                              )
                            else
                              CircleAvatar(
                                radius: 15,
                                backgroundColor: colors.surfaceContainerHighest,
                                foregroundColor: colors.onSurfaceVariant,
                                child: const Icon(
                                  Icons.person_outline,
                                  size: 19,
                                ),
                              ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: TextButton(
                                key: const ValueKey('comment-open-composer'),
                                style: TextButton.styleFrom(
                                  backgroundColor:
                                      colors.brightness == Brightness.dark
                                      ? AppColors.commentInputDarkBackground
                                      : colors.surfaceContainerLow,
                                  alignment: Alignment.centerLeft,
                                  minimumSize: const Size(48, 36),
                                  tapTargetSize: MaterialTapTargetSize.padded,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 4,
                                  ),
                                  shape: StadiumBorder(
                                    side: colors.brightness == Brightness.dark
                                        ? const BorderSide(
                                            color:
                                                AppColors.commentInputDarkEdge,
                                          )
                                        : BorderSide.none,
                                  ),
                                  foregroundColor: colors.onSurfaceVariant,
                                  textStyle: const TextStyle(
                                    fontSize: 12,
                                    height: 17 / 12,
                                    fontWeight: FontWeight.w400,
                                    fontFamily: 'Noto Sans SC',
                                  ),
                                ).withoutPressOverlay(),
                                onPressed: () => _compose(focus: true),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  spacing: 9,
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
                                    AppGlyphIcon(
                                      AppGlyph.commentSmile,
                                      color: mutedIcon,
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
                                child: AppGlyphIcon(
                                  AppGlyph.send,
                                  size: 16,
                                  color: mutedIcon,
                                ),
                              ),
                            ),
                          ],
                        ),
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
                    constraints: BoxConstraints(minHeight: toolbarHeight),
                    padding: const EdgeInsets.only(right: 3),
                    child: Row(
                      children: [
                        IconButton(
                          tooltip: l.back,
                          alignment: Alignment.centerRight,
                          padding: const EdgeInsets.only(right: 10),
                          onPressed: () {
                            if (Navigator.canPop(context)) {
                              Navigator.pop(context);
                            } else {
                              GoRouter.maybeOf(context)?.go(
                                '/${query.resourcePath}/${Uri.encodeComponent(query.artworkId)}',
                              );
                            }
                          },
                          icon: Transform.translate(
                            offset: Offset(0, -titleLift),
                            child: const AppGlyphIcon(
                              AppGlyph.chevronLeft,
                              size: 22,
                            ),
                          ),
                        ),
                        Expanded(
                          child: Padding(
                            padding: EdgeInsets.only(bottom: 2 * titleLift),
                            child: Row(
                              children: [
                                Flexible(
                                  child: Transform.translate(
                                    offset: const Offset(-2, 0),
                                    // Let the row grow around enlarged text
                                    // instead of painting above the safe area.
                                    child: Padding(
                                      padding: const EdgeInsets.only(
                                        bottom: 0.5,
                                      ),
                                      child: Text(
                                        query.parentId == null
                                            ? l.commentsPageTitle
                                            : l.commentsPageTitle2,
                                        style: TextStyle(
                                          fontFamily: 'Noto Sans SC',
                                          fontSize: 17,
                                          height: 25 / 17,
                                          color: colors.onSurface,
                                          fontWeight: const FontWeight(425),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                                if (demo ||
                                    (query.parentId == null &&
                                        work?.commentCount != null)) ...[
                                  const SizedBox(width: 6),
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
                                          : NumberFormat.decimalPattern()
                                                .format(work!.commentCount!),
                                      style: TextStyle(
                                        fontSize: 10,
                                        fontFamily: demo
                                            ? 'Noto Sans SC'
                                            : 'Inter',
                                        fontWeight: demo
                                            ? FontWeight.w500
                                            : FontWeight.w400,
                                        height: 1.2,
                                        color: colors.onSurfaceVariant,
                                      ),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ),
                        IconButton(
                          tooltip: l.commentDisplayTitle,
                          onPressed: _display,
                          icon: Transform.translate(
                            offset: Offset(0, -titleLift),
                            child: const AppGlyphIcon(
                              AppGlyph.slidersHorizontal,
                              size: 22,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  CommentWorkHeader(
                    query: query.root,
                    work: work,
                    compact: demo,
                    contentLift: workLift,
                  ),
                  Divider(
                    height: 1,
                    thickness: 1,
                    color: colors.outlineVariant,
                  ),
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
                              AppGlyph.commentMessage,
                            ),
                            (
                              CommentFilter.author,
                              samples && query.parentId == null
                                  ? l.commentAuthorThreads
                                  : l.commentAuthorFilter,
                              AppGlyph.commentBrush,
                            ),
                            (
                              CommentFilter.stamps,
                              l.commentStampFilter,
                              AppGlyph.commentSmile,
                            ),
                          ])
                            Padding(
                              padding: EdgeInsets.only(
                                right: entry.$1 == CommentFilter.all ? 16 : 21,
                              ),
                              child: Semantics(
                                selected: display.filter == entry.$1,
                                child: TextButton(
                                  key: ValueKey(
                                    'comment-filter-${entry.$1.name}',
                                  ),
                                  style: TextButton.styleFrom(
                                    minimumSize: const Size(48, 48),
                                    alignment: Alignment.centerLeft,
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
                                              display.copyWith(
                                                filter: entry.$1,
                                              ),
                                            ),
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Row(
                                        mainAxisSize: MainAxisSize.min,
                                        spacing: 4,
                                        children: [
                                          AppGlyphIcon(
                                            entry.$3,
                                            size: 13,
                                            color: display.filter == entry.$1
                                                ? colors.primary
                                                : mutedIcon,
                                          ),
                                          Text(
                                            entry.$2,
                                            style: TextStyle(
                                              height: 19 / 13,
                                              fontWeight:
                                                  display.filter == entry.$1
                                                  ? const FontWeight(425)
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
                                          borderRadius: BorderRadius.circular(
                                            1,
                                          ),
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
                    child: artworkStatus
                        ? ArtworkCommentStatus(
                            error: state.initialError ?? state.refreshError,
                            reply: query.parentId != null,
                            hasCount: (work?.commentCount ?? 0) > 0,
                            canWrite:
                                loggedIn &&
                                !blocked &&
                                ref.watch(commentWriteAccessProvider(query)),
                            onRefresh: controller.refresh,
                          )
                        : novel &&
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
                                      if (!novel && state.refreshError != null)
                                        ArtworkCommentFailure(
                                          error: state.refreshError!,
                                          reply: query.parentId != null,
                                          onRetry: controller.refresh,
                                          placement: MessagePlacement.inline,
                                        )
                                      else if (novel &&
                                          (state.initialError != null ||
                                              state.refreshError != null))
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
                                      if (state.hasLoaded &&
                                          items.isEmpty &&
                                          (novel ||
                                              (filtered &&
                                                  !state.isRefreshing &&
                                                  !state.isLoadingMore &&
                                                  state.refreshError == null &&
                                                  state.loadMoreError == null &&
                                                  !state.cursorLoopDetected)))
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
                                            style: const TextStyle(
                                              fontSize: 11,
                                            ),
                                          ),
                                        ),
                                      if (state.loadMoreError != null && !novel)
                                        ArtworkCommentFailure(
                                          error: state.loadMoreError!,
                                          reply: query.parentId != null,
                                          placement: MessagePlacement.footer,
                                          onRetry: controller.loadMore,
                                        )
                                      else if (state.isLoadingMore)
                                        const Center(
                                          child: CircularProgressIndicator(),
                                        )
                                      else if (state.canLoadMore)
                                        SizedBox(
                                          width: sampleArtworkRoot
                                              ? double.infinity
                                              : null,
                                          child: TextButton(
                                            key: const ValueKey(
                                              'comment-load-more',
                                            ),
                                            style: sampleArtworkRoot
                                                ? TextButton.styleFrom(
                                                    minimumSize: const Size(
                                                      48,
                                                      40,
                                                    ),
                                                    padding:
                                                        const EdgeInsets.fromLTRB(
                                                          16,
                                                          10,
                                                          16,
                                                          14,
                                                        ),
                                                    tapTargetSize:
                                                        MaterialTapTargetSize
                                                            .shrinkWrap,
                                                    foregroundColor:
                                                        colors.primary,
                                                    textStyle: const TextStyle(
                                                      fontFamily:
                                                          'Noto Sans SC',
                                                      fontSize: 11,
                                                      height: 16 / 11,
                                                    ),
                                                  ).withoutPressOverlay()
                                                : null,
                                            onPressed: controller.loadMore,
                                            child: Text(
                                              key: const ValueKey(
                                                'comment-load-more-label',
                                              ),
                                              sampleArtworkRoot
                                                  ? l.commentViewAllCount(
                                                      NumberFormat.decimalPattern()
                                                          .format(
                                                            work!.commentCount!,
                                                          ),
                                                    )
                                                  : novel &&
                                                        state.loadMoreError !=
                                                            null
                                                  ? l.ncAppendRetry
                                                  : l.commentsPageChild3,
                                            ),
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
      ),
    );
  }
}

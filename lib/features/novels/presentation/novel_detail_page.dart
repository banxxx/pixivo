import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../../app/theme/app_theme.dart';
import '../../../shared/theme/artwork_action_theme.dart';
import '../../../shared/theme/collection_style.dart';
import '../../../shared/widgets/series_metadata.dart';
import '../../comments/presentation/sample_comment_preview.dart';
import '../../../core/errors/app_failure.dart';
import '../../auth/application/auth_providers.dart';
import '../../auth/application/login_recovery.dart';
import '../../content_control/application/content_control_providers.dart';
import '../../../shared/widgets/app_glyph.dart';
import '../../../shared/widgets/app_action_feedback.dart';
import '../../../shared/widgets/app_image.dart';
import '../../../shared/widgets/app_modal.dart';
import '../../../shared/widgets/reading_recovery.dart';
import '../../../shared/widgets/connection_empty_state.dart';
import '../../comments/domain/comment.dart';
import '../../comments/presentation/comments_page.dart';
import '../application/novel_action_scope.dart';
import '../application/novel_link_actions_provider.dart';
import '../application/novel_providers.dart';
import '../application/novel_reading_providers.dart';
import '../domain/novel.dart';
import '../domain/novel_link_actions.dart';
import 'novel_browse_page.dart';
import 'novel_detail_modals.dart';
import 'novel_widgets.dart';
import 'novel_loading.dart';
import '../../settings/application/app_preferences_provider.dart';
import '../../settings/application/bookmark_preferences.dart';
import '../../settings/application/interaction_preferences_provider.dart';
import '../../artworks/domain/bookmark_visibility.dart';

class NovelDetailPage extends ConsumerStatefulWidget {
  const NovelDetailPage({required this.id, super.key});
  final String id;
  @override
  ConsumerState<NovelDetailPage> createState() => _NovelDetailPageState();
}

class _NovelDetailPageState extends ConsumerState<NovelDetailPage> {
  Novel? _publicSource;
  String get id => widget.id;
  @override
  Widget build(BuildContext context) {
    final detail = ref.watch(novelDetailProvider(id));
    final recovery = ref.watch(loginRecoveryProvider);
    final retaining =
        recovery?.active == true &&
        ref
            .read(loginRecoveryProvider.notifier)
            .retains(
              '/novels/${Uri.encodeComponent(id)}',
              ref.watch(authStateProvider),
            );
    final current = detail.asData?.value;
    // Capture only public metadata already displayed without an active user.
    // Bookmark state and account-owned related modules are never snapshotted.
    if (current != null &&
        ref.read(currentUserIdProvider) == null &&
        current.visible &&
        current.xRestrict == 0 &&
        !current.isMuted) {
      _publicSource = Novel(
        id: current.id,
        title: current.title,
        author: current.author,
        caption: current.caption,
        cover: current.cover,
        tags: current.tags,
        seriesId: current.seriesId,
        seriesTitle: current.seriesTitle,
        textLength: current.textLength,
        bookmarkCount: current.bookmarkCount,
        aiType: current.aiType,
        createdAt: current.createdAt,
      );
    } else if (!retaining) {
      _publicSource = null;
    }
    final source = _publicSource;
    if (retaining &&
        source?.id == id &&
        {
          null,
          ArtworkContentGate.restoring,
        }.contains(ref.watch(novelGateProvider(source!)))) {
      return ArtworkActionTheme(
        child: _Detail(key: ValueKey(id), novel: source),
      );
    }
    return ArtworkActionTheme(
      child: detail.when(
        skipLoadingOnRefresh: false,
        loading: () => NovelDetailScaffold(
          body: const NovelDetailSkeleton(
            key: ValueKey('novel-detail-skeleton'),
          ),
          bottom: const NovelDetailSkeletonBottom(),
          actions: [
            IconButton(
              onPressed: null,
              tooltip: context.l10n.novelBookmarkEdit,
              icon: const AppGlyphIcon(AppGlyph.heartOutline, size: 22),
            ),
            IconButton(
              onPressed: null,
              tooltip: context.l10n.novelDetailMore,
              icon: const Icon(Icons.more_horiz, size: 22),
            ),
          ],
        ),
        error: (e, _) => NovelDetailScaffold(
          requireRealBack: true,
          body: NovelDetailFailure(
            error: e,
            retry: () => ref.invalidate(novelDetailProvider(id)),
            id: id,
          ),
        ),
        data: (novel) => ref.watch(novelGateProvider(novel)) == null
            ? _Detail(key: ValueKey(id), novel: novel)
            : NovelDetailScaffold(
                body: NovelGate(
                  novel: novel,
                  builder: (_) => const SizedBox.shrink(),
                ),
              ),
      ),
    );
  }
}

class NovelDetailScaffold extends StatelessWidget {
  const NovelDetailScaffold({
    required this.body,
    this.title,
    this.actions,
    this.bottom,
    this.requireRealBack = false,
    super.key,
  });
  final Widget body;
  final String? title;
  final List<Widget>? actions;
  final Widget? bottom;
  final bool requireRealBack;
  @override
  Widget build(BuildContext context) {
    final canGoBack =
        GoRouter.maybeOf(context)?.canPop() == true ||
        Navigator.of(context).canPop();
    final showBack = !requireRealBack || canGoBack;
    return Scaffold(
      appBar: AppBar(
        toolbarHeight: 52,
        titleSpacing: showBack ? 0 : 16,
        automaticallyImplyLeading: false,
        leadingWidth: 48,
        leading: showBack
            ? IconButton(
                key: const ValueKey('novel-detail-back'),
                tooltip: context.l10n.back,
                onPressed: () {
                  final router = GoRouter.maybeOf(context);
                  if (router?.canPop() == true) {
                    context.pop();
                  } else if (Navigator.of(context).canPop()) {
                    Navigator.pop(context);
                  } else {
                    router?.go('/novels');
                  }
                },
                icon: const AppGlyphIcon(AppGlyph.chevronLeft, size: 16),
              )
            : null,
        title: Text(
          title ?? context.l10n.novelDetailHeading,
          style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600),
        ),
        actions: actions,
      ),
      body: body,
      bottomNavigationBar: bottom,
    );
  }
}

class NovelDetailFailure extends StatelessWidget {
  const NovelDetailFailure({
    required this.error,
    required this.retry,
    required this.id,
    super.key,
  });
  final Object? error;
  final VoidCallback retry;
  final String id;
  @override
  Widget build(BuildContext context) {
    final failure = novelFailure(error);
    final kind = failure.kind;
    final unavailable = failure.isContentUnavailable;
    final login = kind == AppFailureKind.authenticationRequired;
    final l = context.l10n;
    if (kind == AppFailureKind.timeout || unavailable) {
      return SafeArea(
        top: false,
        child: Center(
          child: SingleChildScrollView(
            child: ConnectionEmptyState(
              keyPrefix: 'novel-service',
              primaryKey: const ValueKey('novel-detail-recovery'),
              icon: AppGlyphIcon(
                unavailable ? AppGlyph.lockKeyhole : AppGlyph.timer,
                size: 28,
              ),
              title: unavailable
                  ? l.serviceNovelRestrictedTitle
                  : l.serviceNovelTimeoutTitle,
              titleWeight: FontWeight.w700,
              message: unavailable
                  ? l.serviceNovelRestrictedBody
                  : l.serviceNovelTimeoutBody,
              primaryLabel: unavailable
                  ? l.contentBrowseRecommended
                  : l.novelReload,
              onPrimary: unavailable ? () => context.go('/novels') : retry,
              showSecondary: false,
              secondaryLabel: '',
              onSecondary: null,
            ),
          ),
        ),
      );
    }
    return ReadingRecovery(
      error: error,
      onRetry: retry,
      onLogin: () =>
          readingLogin(context, '/novels/${Uri.encodeComponent(id)}'),
      retryLabel: l.novelReload,
      builder: (issue) => SafeArea(
        top: false,
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(32),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 64,
                  height: 64,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: CollectionStyle.raised(context),
                    shape: BoxShape.circle,
                  ),
                  child: AppGlyphIcon(
                    issue.glyph,
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                    size: 28,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  login ? l.failureSignIn : l.novelDetailLoadFailed,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 18,
                    height: 1.3,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  login
                      ? l.artworkLoginMessageChildren2
                      : kind == AppFailureKind.rateLimited ||
                            failure.isAuthorizationRejection
                      ? issue.message
                      : l.novelDetailLoadMessage,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 11,
                    height: 1.5,
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 12),
                if (login || issue.label != null)
                  SizedBox(
                    width: 220,
                    child: FilledButton(
                      key: const ValueKey('novel-detail-recovery'),
                      onPressed: issue.action,
                      style: FilledButton.styleFrom(
                        minimumSize: const Size.fromHeight(48),
                        disabledForegroundColor: Theme.of(context)
                            .colorScheme
                            .onSurfaceVariant,
                      ),
                      child: Text(
                        login ? l.novelGoLogin : issue.label!,
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Detail extends ConsumerStatefulWidget {
  const _Detail({required this.novel, super.key});
  final Novel novel;
  @override
  ConsumerState<_Detail> createState() => _DetailState();
}

class _DetailState extends ConsumerState<_Detail> {
  final _scroll = ScrollController();
  double? _recoveryOffset;
  bool _expanded = false, _bookmarkBusy = false, _linkBusy = false;
  String? _notice;
  AppActionFeedbackTone _tone = AppActionFeedbackTone.success;
  Timer? _noticeTimer;
  Novel get n => widget.novel;
  NovelActionKey get _key => (kind: NovelActionKind.bookmark, id: n.id);
  void _showNotice(String text, {bool failed = false}) {
    _noticeTimer?.cancel();
    setState(() {
      _notice = text;
      _tone = failed
          ? AppActionFeedbackTone.failure
          : AppActionFeedbackTone.success;
    });
    _noticeTimer = Timer(const Duration(seconds: 4), () {
      if (mounted) setState(() => _notice = null);
    });
  }

  @override
  void dispose() {
    _scroll.dispose();
    _noticeTimer?.cancel();
    super.dispose();
  }

  Future<void> _bookmark({bool edit = false}) async {
    if (_bookmarkBusy) return;
    final scope = ref.read(novelActionScopeProvider);
    final before = ref.read(novelActionProvider(_key)).value ?? n.isBookmarked;
    final feedbackBefore = ref.read(bookmarkFeedbackProvider);
    setState(() => _bookmarkBusy = true);
    if (edit) {
      await editNovelBookmark(context, ref, n);
    } else {
      await toggleNovelBookmark(context, ref, n);
    }
    if (!mounted || scope != ref.read(novelActionScopeProvider)) return;
    setState(() => _bookmarkBusy = false);
    final state = ref.read(novelActionProvider(_key));
    if (ref.read(bookmarkFeedbackProvider) > feedbackBefore &&
        state.value == true &&
        before != true &&
        !state.uncertain &&
        state.failure == null) {
      _showNotice(
        state.detail?.visibility == BookmarkVisibility.private
            ? context.l10n.novelBookmarkSavedPrivate
            : context.l10n.novelBookmarkSavedPublic,
      );
    }
  }

  Future<void> _link(String action, BuildContext anchor) async {
    if (_linkBusy) return;
    final scope = ref.read(novelActionScopeProvider);
    final adapter = ref.read(novelLinkActionsProvider);
    if (adapter == null || ref.read(novelGateProvider(n)) != null) return;
    final box = anchor.findRenderObject() as RenderBox?;
    final point = box?.localToGlobal(Offset.zero);
    setState(() => _linkBusy = true);
    final l = context.l10n;
    String? message;
    try {
      if (action == 'copy') {
        await adapter.copyLink(n.id);
        message = l.novelDetailCopied;
      } else if (action == 'open') {
        if (!await adapter.open(n.id)) {
          message = l.novelDetailActionFailed;
        }
      } else if (box != null && point != null) {
        final result = await adapter.share(
          n.id,
          origin: (
            left: point.dx,
            top: point.dy,
            width: box.size.width,
            height: box.size.height,
          ),
        );
        if (result == NovelShareOutcome.unavailable) {
          message = l.novelDetailActionFailed;
        }
      }
    } catch (_) {
      if (mounted) message = l.novelDetailActionFailed;
    }
    if (!mounted) return;
    setState(() => _linkBusy = false);
    if (scope != ref.read(novelActionScopeProvider) ||
        !identical(adapter, ref.read(novelLinkActionsProvider))) {
      return;
    }
    if (message != null && ref.read(novelGateProvider(n)) == null) {
      _showNotice(message, failed: message == l.novelDetailActionFailed);
    }
  }

  Future<void> _more() async {
    final scope = ref.read(novelActionScopeProvider);
    final adapter = ref.read(novelLinkActionsProvider);
    final l = context.l10n;
    final result = await showAppBottomSheet<String>(
      context: context,
      builder: (sheetContext) => NovelModalGuard(
        novel: n,
        child: SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                title: Text(l.novelBookmarkEdit),
                onTap: () => Navigator.pop(sheetContext, 'bookmark'),
              ),
              ListTile(
                enabled: adapter != null,
                title: Text(l.novelDetailCopy),
                onTap: adapter == null
                    ? null
                    : () => Navigator.pop(sheetContext, 'copy'),
              ),
              ListTile(
                enabled: adapter != null,
                title: Text(l.novelDetailOfficial),
                onTap: adapter == null
                    ? null
                    : () => Navigator.pop(sheetContext, 'open'),
              ),
            ],
          ),
        ),
      ),
    );
    if (!mounted ||
        result == null ||
        scope != ref.read(novelActionScopeProvider) ||
        !identical(adapter, ref.read(novelLinkActionsProvider)) ||
        ref.read(novelGateProvider(n)) != null) {
      return;
    }
    if (result == 'bookmark') {
      await _bookmark(edit: true);
    } else {
      await _link(result, context);
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(loginRecoveryProvider, (old, next) {
      if (old == null && next?.active == true && _scroll.hasClients) {
        _recoveryOffset = _scroll.offset;
      }
      if (next?.phase == LoginRecoveryPhase.obsolete) _recoveryOffset = null;
    });
    ref.listen(novelActionScopeProvider, (_, _) {
      _noticeTimer?.cancel();
      _notice = null;
      _bookmarkBusy = false;
      _linkBusy = false;
    });
    final l = context.l10n, colors = Theme.of(context).colorScheme;
    final state = ref.watch(novelActionProvider(_key));
    final saved = state.value ?? n.isBookmarked;
    final prefs = ref.watch(appPreferencesProvider),
        range = ref.watch(bookmarkPreferencesProvider);
    final busy =
        _bookmarkBusy ||
        state.busy ||
        prefs.restoring ||
        prefs.restoreFailed ||
        range.isRestoring ||
        range.isSaving;
    final progress = ref.watch(novelReadingProvider).library?.forNovel(n.id);
    final large =
        MediaQuery.textScalerOf(context).scale(14) > 21 ||
        MediaQuery.sizeOf(context).width < 350;
    final actions = AppActionColors.of(context);
    final subdued = colors.onSurfaceVariant;
    final heart = Theme.of(context).brightness == Brightness.dark
        ? const Color(0xFFFF3E3E)
        : const Color(0xFFFF4D4F);
    Widget bookmarkIcon({bool bottom = false}) => AppGlyphIcon(
      saved == true ? AppGlyph.heartFilled : AppGlyph.heartOutline,
      size: bottom ? 19 : 22,
      color: saved == true
          ? heart
          : bottom
          ? subdued
          : colors.onSurface,
    );
    Widget tool({
      required String keyName,
      required Widget icon,
      required String label,
      VoidCallback? tap,
      VoidCallback? long,
    }) => InkWell(
      key: ValueKey(keyName),
      onTap: tap,
      onLongPress: long,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            icon,
            const SizedBox(height: 2),
            Text(
              label,
              style: TextStyle(
                fontSize: 9,
                color: keyName == 'novel-bookmark' && saved == true
                    ? heart
                    : subdued,
              ),
            ),
          ],
        ),
      ),
    );
    final tools = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        tool(
          keyName: 'novel-bookmark',
          icon: bookmarkIcon(bottom: true),
          label: saved == true ? l.bookmarked : l.bookmark,
          tap: busy || state.uncertain ? null : () => _bookmark(),
          long: busy ? null : () => _bookmark(edit: true),
        ),
        tool(
          keyName: 'novel-comments',
          icon: AppGlyphIcon(AppGlyph.commentMessage, size: 19, color: subdued),
          label: l.artworkDetailPageLabel,
          tap: () =>
              context.push('/novels/${Uri.encodeComponent(n.id)}/comments'),
        ),
        Builder(
          builder: (anchor) => tool(
            keyName: 'novel-share',
            icon: AppGlyphIcon(
              AppGlyph.shareOutline,
              size: 19,
              color: _linkBusy || ref.watch(novelLinkActionsProvider) == null
                  ? Theme.of(context).disabledColor
                  : subdued,
            ),
            label: l.novelDetailShare,
            tap: _linkBusy || ref.watch(novelLinkActionsProvider) == null
                ? null
                : () => _link('share', anchor),
          ),
        ),
      ],
    );
    final read = FilledButton.icon(
      key: const ValueKey('novel-read'),
      style: FilledButton.styleFrom(
        minimumSize: const Size(116, 48),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      ),
      onPressed: () =>
          context.push('/novels/${Uri.encodeComponent(n.id)}/read'),
      icon: const AppGlyphIcon(AppGlyph.book, size: 14),
      label: Text(
        progress == null ? l.novelDetailPageLabel : l.novelDetailPageLabel2,
      ),
    );
    return NovelDetailScaffold(
      actions: [
        IconButton(
          key: const ValueKey('novel-top-bookmark'),
          tooltip: l.novelBookmarkEdit,
          onPressed: busy ? null : () => _bookmark(edit: true),
          icon: bookmarkIcon(),
        ),
        IconButton(
          key: const ValueKey('novel-more'),
          tooltip: l.novelDetailMore,
          onPressed: _more,
          icon: const AppGlyphIcon(AppGlyph.more, size: 20),
        ),
      ],
      bottom: Container(
        key: const ValueKey('novel-detail-bottom'),
        decoration: BoxDecoration(
          color: colors.surface,
          border: Border(top: BorderSide(color: colors.outlineVariant)),
        ),
        // The one-pixel top border also contributes to Container padding.
        padding: EdgeInsets.fromLTRB(
          16,
          3,
          16,
          MediaQuery.paddingOf(context).bottom,
        ),
        child: large
            ? Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  tools,
                  SizedBox(width: double.infinity, child: read),
                ],
              )
            : Row(children: [tools, const Spacer(), read]),
      ),
      body: Column(
        children: [
          Expanded(
            child: NotificationListener<ScrollMetricsNotification>(
              onNotification: (_) {
                final target = _recoveryOffset;
                if (target != null) {
                  WidgetsBinding.instance.addPostFrameCallback((_) {
                    if (!mounted ||
                        !_scroll.hasClients ||
                        _recoveryOffset != target) {
                      return;
                    }
                    if (_scroll.position.maxScrollExtent >= target) {
                      if ((_scroll.offset - target).abs() > .1) {
                        _scroll.jumpTo(target);
                      }
                      if (ref.read(loginRecoveryProvider) == null) {
                        _recoveryOffset = null;
                      }
                    }
                  });
                }
                return false;
              },
              child: ListView(
                controller: _scroll,
                key: const PageStorageKey('novel-detail-scroll'),
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(6),
                        child: SizedBox(
                          key: const ValueKey('novel-detail-cover'),
                          width: large ? 72 : 96,
                          height: large ? 96 : 128,
                          child: n.cover == null
                              ? ColoredBox(
                                  color: colors.surfaceContainerHighest,
                                  child: const Icon(Icons.menu_book_outlined),
                                )
                              : AppImage(uri: n.cover),
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Wrap(
                              spacing: 6,
                              runSpacing: 3,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                Text(
                                  n.title,
                                  maxLines: 3,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 22,
                                    height: 1.45,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                Container(
                                  decoration: BoxDecoration(
                                    color: _novelTint(context),
                                    borderRadius: BorderRadius.circular(4),
                                  ),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 6,
                                    vertical: 2,
                                  ),
                                  child: Text(
                                    l.novelDetailHeading,
                                    style: TextStyle(
                                      fontSize: 9,
                                      height: 13 / 9,
                                      fontWeight: FontWeight.w500,
                                      color: _novelGold(context),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            if (n.seriesTitle?.isNotEmpty == true)
                              Text(
                                n.seriesTitle!,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 12,
                                  color: colors.onSurfaceVariant,
                                ),
                              ),
                            InkWell(
                              key: const ValueKey('novel-author'),
                              onTap: n.author.id == null
                                  ? null
                                  : () => context.push(
                                      '/artists/${Uri.encodeComponent(n.author.id!)}',
                                    ),
                              child: ConstrainedBox(
                                constraints: const BoxConstraints(
                                  minHeight: 40,
                                ),
                                child: Row(
                                  children: [
                                    CircleAvatar(
                                      radius: 12,
                                      child: n.author.avatarUrl == null
                                          ? const Icon(
                                              Icons.person_outline,
                                              size: 15,
                                            )
                                          : ClipOval(
                                              child: AppImage(
                                                uri: n.author.avatarUrl,
                                                placeholderKind:
                                                    AppImagePlaceholderKind
                                                        .avatar,
                                              ),
                                            ),
                                    ),
                                    const SizedBox(width: 6),
                                    Flexible(
                                      child: Text(
                                        n.author.name.isEmpty
                                            ? l.unknownArtist
                                            : n.author.name,
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ),
                                    if (!large && n.createdAt != null) ...[
                                      const SizedBox(width: 6),
                                      Flexible(
                                        child: Text(
                                          '· ${seriesDateLabel(context, n.createdAt!)}',
                                          style: TextStyle(
                                            fontSize: 9,
                                            color: subdued,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                            ),
                            if (large && n.createdAt != null)
                              Text(
                                seriesDateLabel(context, n.createdAt!),
                                style: TextStyle(fontSize: 9, color: subdued),
                              ),
                            Wrap(
                              spacing: 5,
                              runSpacing: 4,
                              children: [
                                for (final tag
                                    in n.tags
                                        .where((tag) => tag.trim().isNotEmpty)
                                        .take(6))
                                  InkWell(
                                    onTap: () => context.push(
                                      Uri(
                                        path: '/tags',
                                        queryParameters: {'name': tag},
                                      ).toString(),
                                    ),
                                    borderRadius: BorderRadius.circular(100),
                                    child: ConstrainedBox(
                                      constraints: const BoxConstraints(
                                        minHeight: 40,
                                        minWidth: 40,
                                      ),
                                      child: Center(
                                        widthFactor: 1,
                                        child: _NovelTag('#$tag'),
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                            Wrap(
                              spacing: 10,
                              runSpacing: 4,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                if (n.textLength case final length?)
                                  Text(
                                    l.novelDetailPageChildren2(
                                      seriesCountLabel(context, length),
                                    ),
                                    style: TextStyle(
                                      fontSize: 9,
                                      color: subdued,
                                    ),
                                  ),
                                if (n.bookmarkCount case final count?)
                                  Semantics(
                                    label: l.detailBookmarkCount(count),
                                    excludeSemantics: true,
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        AppGlyphIcon(
                                          AppGlyph.heartOutline,
                                          size: 12,
                                          color: subdued,
                                        ),
                                        const SizedBox(width: 3),
                                        Text(
                                          seriesCountLabel(context, count),
                                          style: TextStyle(
                                            fontSize: 9,
                                            color: subdued,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  _NovelCaption(
                    novel: n,
                    expanded: _expanded,
                    onToggle: () => setState(() => _expanded = !_expanded),
                  ),
                  if (state.failure != null || state.uncertain)
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            state.uncertain
                                ? l.novelBookmarkUncertain
                                : novelFailureLabel(state.failure),
                            style: TextStyle(fontSize: 11, color: colors.error),
                          ),
                        ),
                        TextButton(
                          onPressed: busy
                              ? null
                              : state.uncertain
                              ? ref
                                    .read(novelActionProvider(_key).notifier)
                                    .verify
                              : () => _bookmark(edit: true),
                          child: Text(
                            state.uncertain ? l.novelBookmarkVerify : l.retry,
                          ),
                        ),
                      ],
                    ),
                  if (n.seriesId != null) NovelDetailSeries(novel: n),
                  if (n.author.id != null) NovelDetailOthers(novel: n),
                  const SizedBox(height: 10),
                  InkWell(
                    onTap: () => context.push(
                      '/novels/${Uri.encodeComponent(n.id)}/comments',
                    ),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(minHeight: 48),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  l.artworkDetailPageLabel,
                                  style: const TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                              Text(
                                l.novelDetailAll,
                                style: TextStyle(
                                  fontSize: 9,
                                  color: actions.onSoft,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          NovelCommentPreview(id: n.id),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (_notice != null)
            SafeArea(
              top: false,
              bottom: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                child: Container(
                  key: const ValueKey('novel-detail-notice'),
                  constraints: const BoxConstraints(minHeight: 48),
                  decoration: BoxDecoration(
                    color: const Color(0xFF1F2430),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Semantics(
                    liveRegion: true,
                    child: AppActionFeedback(message: _notice!, tone: _tone),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

Color _novelTint(BuildContext context) => CollectionStyle.dark(context)
    ? const Color(0xFF353024)
    : const Color(0xFFFFF6E5);
Color _novelGold(BuildContext context) => CollectionStyle.dark(context)
    ? const Color(0xFFE6BC6D)
    : const Color(0xFFB7791F);

class _NovelTag extends StatelessWidget {
  const _NovelTag(this.text);
  final String text;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
    decoration: BoxDecoration(
      color: CollectionStyle.panel(context),
      borderRadius: BorderRadius.circular(100),
    ),
    child: Text(
      text,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: TextStyle(
        fontSize: 9,
        height: 13 / 9,
        color: Theme.of(context).colorScheme.onSurfaceVariant,
      ),
    ),
  );
}

class _NovelCaption extends StatelessWidget {
  const _NovelCaption({
    required this.novel,
    required this.expanded,
    required this.onToggle,
  });
  final Novel novel;
  final bool expanded;
  final VoidCallback onToggle;
  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final label = Text(
      novel.caption.isEmpty ? l.novelDetailPageChildren4 : novel.caption,
      key: const ValueKey('novel-caption'),
      maxLines: expanded ? null : 2,
      overflow: expanded ? TextOverflow.visible : TextOverflow.ellipsis,
      style: TextStyle(
        fontSize: 11,
        height: 1.65,
        color: Theme.of(context).colorScheme.onSurfaceVariant,
      ),
    );
    if (novel.caption.isEmpty) return label;
    final toggle = TextButton(
      key: const ValueKey('novel-caption-toggle'),
      style: TextButton.styleFrom(
        padding: EdgeInsets.zero,
        minimumSize: const Size(48, 48),
      ),
      onPressed: onToggle,
      child: Text(
        expanded ? l.novelCaptionCollapse : l.novelCaptionExpand,
        style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w400),
      ),
    );
    if (expanded || MediaQuery.textScalerOf(context).scale(11) > 16) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [label, toggle],
      );
    }
    return Row(
      children: [
        Expanded(child: label),
        const SizedBox(width: 4),
        toggle,
      ],
    );
  }
}

class NovelDetailSeries extends ConsumerWidget {
  const NovelDetailSeries({required this.novel, super.key});
  final Novel novel;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final id = novel.seriesId!;
    final info = ref.watch(novelSeriesProvider(id));
    final l = context.l10n;
    final series = info.asData?.value.series;
    final count = series?.masked == false ? series?.count : null;
    final colors = Theme.of(context).colorScheme;
    final actions = AppActionColors.of(context);
    void openSeries() =>
        context.push('/novel-series/${Uri.encodeComponent(id)}');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Material(
          color: CollectionStyle.dark(context)
              ? const Color(0xFF212833)
              : colors.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: BorderSide(
              color: CollectionStyle.dark(context)
                  ? colors.outlineVariant
                  : Colors.white,
            ),
          ),
          child: InkWell(
            key: const ValueKey('novel-series'),
            borderRadius: BorderRadius.circular(16),
            onTap: openSeries,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 1),
              child: Row(
                children: [
                  Container(
                    width: 30,
                    height: 30,
                    decoration: BoxDecoration(
                      color: _novelTint(context),
                      borderRadius: BorderRadius.circular(9),
                    ),
                    child: Icon(
                      Icons.local_library_outlined,
                      size: 15,
                      color: _novelGold(context),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          series?.masked == true ||
                                  novel.seriesTitle?.isNotEmpty != true
                              ? l.novelDetailSeries
                              : '${l.novelDetailSeries} · ${novel.seriesTitle}',
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        if (count != null)
                          Text(
                            l.novelSeriesCount(count.toString()),
                            style: TextStyle(
                              fontSize: 9,
                              color: colors.onSurfaceVariant,
                            ),
                          ),
                      ],
                    ),
                  ),
                  if (series?.masked == false)
                    TextButton(
                      key: const ValueKey('novel-series-watch'),
                      onPressed: openSeries,
                      style: TextButton.styleFrom(
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        minimumSize: const Size(48, 48),
                      ),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: actions.soft,
                          borderRadius: BorderRadius.circular(100),
                        ),
                        child: Text(
                          series?.watching == true
                              ? l.mangaSeriesPageLabel5
                              : l.novelSeriesPageChild,
                          style: TextStyle(
                            fontSize: 9,
                            height: 13 / 9,
                            fontWeight: FontWeight.w500,
                            color: actions.onSoft,
                          ),
                        ),
                      ),
                    ),
                  AppGlyphIcon(
                    AppGlyph.chevronRight,
                    size: 12,
                    color: colors.outline,
                  ),
                ],
              ),
            ),
          ),
        ),
        Row(
          children: [
            Expanded(
              child: Wrap(
                spacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(
                    l.novelDetailCatalog,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  if (count != null)
                    Text(
                      l.novelSeriesCount(count.toString()),
                      style: TextStyle(
                        fontSize: 9,
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                ],
              ),
            ),
            TextButton(
              key: const ValueKey('novel-catalog-all'),
              onPressed: openSeries,
              style: TextButton.styleFrom(
                padding: EdgeInsets.zero,
                alignment: Alignment.centerRight,
                minimumSize: const Size(48, 48),
              ),
              child: Text(
                l.novelDetailAll,
                style: const TextStyle(fontSize: 9),
              ),
            ),
          ],
        ),
        info.when(
          skipLoadingOnRefresh: false,
          loading: () => const NovelChapterSkeleton(),
          error: (e, _) => TextButton(
            key: const ValueKey('novel-series-retry'),
            onPressed: () => ref.invalidate(novelSeriesProvider(id)),
            child: Text(l.novelDetailModuleFailed),
          ),
          data: (result) => result.series.masked
              ? Text(
                  l.novelDetailUnavailable,
                  style: const TextStyle(fontSize: 11),
                )
              : Column(
                  children: [
                    for (final (index, chapter)
                        in result.chapters.items.take(3).indexed)
                      Consumer(
                        builder: (context, ref, _) {
                          final allowed =
                              ref.watch(novelGateProvider(chapter)) == null;
                          final reading =
                              allowed &&
                              ref
                                      .watch(novelReadingProvider)
                                      .library
                                      ?.forNovel(chapter.id) !=
                                  null;
                          return InkWell(
                            key: ValueKey('novel-chapter-${chapter.id}'),
                            onTap: allowed
                                ? () => context.push(
                                    '/novels/${Uri.encodeComponent(chapter.id)}/read',
                                  )
                                : null,
                            child: Container(
                              constraints: const BoxConstraints(minHeight: 48),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 4,
                              ),
                              child: Row(
                                children: [
                                  Text(
                                    (index + 1).toString().padLeft(2, '0'),
                                    style: TextStyle(
                                      fontSize: 10,
                                      color: colors.onSurfaceVariant,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Flexible(
                                    child: Text(
                                      allowed
                                          ? chapter.title
                                          : l.novelWidgetsTitle,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 11,
                                        color: allowed && chapter.id == novel.id
                                            ? actions.onSoft
                                            : colors.onSurface,
                                      ),
                                    ),
                                  ),
                                  if (allowed &&
                                      chapter.textLength != null) ...[
                                    const SizedBox(width: 8),
                                    Text(
                                      l.novelDetailPageChildren2(
                                        seriesCountLabel(
                                          context,
                                          chapter.textLength!,
                                        ),
                                      ),
                                      style: TextStyle(
                                        fontSize: 9,
                                        color: colors.onSurfaceVariant,
                                      ),
                                    ),
                                  ],
                                  const SizedBox(width: 8),
                                  if (reading)
                                    ReadingBadge(l.novelDetailReading)
                                  else if (allowed)
                                    AppGlyphIcon(
                                      AppGlyph.chevronRight,
                                      size: 12,
                                      color: colors.outline,
                                    ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                  ],
                ),
        ),
      ],
    );
  }
}

class NovelDetailOthers extends ConsumerWidget {
  const NovelDetailOthers({required this.novel, super.key});
  final Novel novel;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final query = NovelQuery(
      kind: NovelFeedKind.artist,
      userId: novel.author.id,
    );
    final state = ref.watch(novelFeedProvider(query));
    final items = state.items.where((n) => n.id != novel.id).take(2).toList();
    final l = context.l10n;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                l.novelAuthorOthers,
                style: TextStyle(
                  fontSize: 11,
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
            ),
            if (state.isInitialLoading)
              SizedBox(
                height: 48,
                child: Center(
                  child: Text(
                    l.browseTagsLoading,
                    style: TextStyle(
                      fontSize: 9,
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
              )
            else
              TextButton(
                key: const ValueKey('novel-author-others'),
                style: TextButton.styleFrom(
                  padding: EdgeInsets.zero,
                  alignment: Alignment.centerRight,
                  minimumSize: const Size(48, 48),
                ),
                onPressed: () => context.push(
                  '/novels/${Uri.encodeComponent(novel.id)}/author',
                ),
                child: Text(
                  l.novelDetailAll,
                  style: const TextStyle(fontSize: 9),
                ),
              ),
          ],
        ),
        if (state.isInitialLoading)
          const NovelOtherWorksSkeleton(key: ValueKey('novel-others-skeleton')),
        if (state.initialError != null)
          TextButton(
            key: const ValueKey('novel-others-retry'),
            onPressed: ref.read(novelFeedProvider(query).notifier).refresh,
            child: Text(l.novelDetailModuleFailed),
          ),
        if (items.isNotEmpty)
          MediaQuery.textScalerOf(context).scale(13) > 19
              ? Column(
                  children: [
                    for (final item in items)
                      NovelAuthorRow(novel: item, compact: true),
                  ],
                )
              : Row(
                  children: [
                    for (var i = 0; i < items.length; i++) ...[
                      if (i > 0) const SizedBox(width: 8),
                      Expanded(
                        child: NovelAuthorRow(novel: items[i], compact: true),
                      ),
                    ],
                  ],
                )
        else if (state.hasLoaded && !state.canLoadMore)
          Text(l.novelDetailNoOthers, style: const TextStyle(fontSize: 11)),
      ],
    );
  }
}

class NovelAuthorNovelsPage extends ConsumerWidget {
  const NovelAuthorNovelsPage({required this.id, super.key});
  final String id;
  @override
  Widget build(BuildContext context, WidgetRef ref) => ArtworkActionTheme(
    child: ref
        .watch(novelDetailProvider(id))
        .when(
          loading: () => NovelDetailScaffold(
            body: const Center(child: CircularProgressIndicator()),
          ),
          error: (e, _) => NovelDetailScaffold(
            body: NovelDetailFailure(
              error: e,
              retry: () => ref.invalidate(novelDetailProvider(id)),
              id: id,
            ),
          ),
          data: (n) => NovelDetailScaffold(
            title: ref.watch(novelGateProvider(n)) == null
                ? '${n.author.name} · ${context.l10n.novels}'
                : context.l10n.novelAuthorOthers,
            body: NovelGate(
              novel: n,
              builder: (_) => n.author.id == null
                  ? Center(child: Text(context.l10n.novelDetailNoOthers))
                  : NovelFeedList(
                      query: NovelQuery(
                        kind: NovelFeedKind.artist,
                        userId: n.author.id,
                      ),
                      itemBuilder: (_, item) => Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: NovelAuthorRow(novel: item),
                      ),
                    ),
            ),
          ),
        ),
  );
}

class NovelAuthorRow extends ConsumerWidget {
  const NovelAuthorRow({required this.novel, this.compact = false, super.key});
  final Novel novel;
  final bool compact;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final allowed = ref.watch(novelGateProvider(novel)) == null;
    final state = ref.watch(
      novelActionProvider((kind: NovelActionKind.bookmark, id: novel.id)),
    );
    final saved = state.value ?? novel.isBookmarked;
    final l = context.l10n;
    return Container(
      decoration: BoxDecoration(
        color: compact ? CollectionStyle.panel(context) : null,
        borderRadius: compact ? BorderRadius.circular(12) : null,
        border: compact
            ? null
            : Border(
                bottom: BorderSide(
                  color: Theme.of(context).colorScheme.outlineVariant
                      .withValues(alpha: .3),
                ),
              ),
      ),
      child: Row(
        children: [
          Expanded(
            child: InkWell(
              key: ValueKey('novel-${novel.id}'),
              onTap: () =>
                  context.push('/novels/${Uri.encodeComponent(novel.id)}'),
              child: Padding(
                padding: EdgeInsets.symmetric(
                  vertical: compact ? 8 : 10,
                  horizontal: compact ? 8 : 0,
                ),
                child: Row(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(compact ? 4 : 5),
                      child: SizedBox(
                        width: compact ? 40 : 56,
                        height: compact ? 56 : 76,
                        child: allowed && novel.cover != null
                            ? AppImage(uri: novel.cover)
                            : const Icon(Icons.menu_book_outlined),
                      ),
                    ),
                    SizedBox(width: compact ? 8 : 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            allowed ? novel.title : l.novelWidgetsTitle,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: compact ? 11 : 13,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          const SizedBox(height: 3),
                          if (allowed) ...[
                            if (!compact && novel.author.name.isNotEmpty)
                              Text(
                                novel.author.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 10,
                                  color: Theme.of(context)
                                      .colorScheme
                                      .onSurfaceVariant,
                                ),
                              ),
                            if (!compact && novel.tags.isNotEmpty)
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 3,
                                ),
                                child: Wrap(
                                  spacing: 5,
                                  runSpacing: 3,
                                  children: [
                                    for (final tag in novel.tags.take(3))
                                      _NovelTag(tag),
                                  ],
                                ),
                              ),
                            if (novel.textLength != null ||
                                novel.createdAt != null)
                              Text(
                                [
                                  if (novel.textLength case final length?)
                                    l.novelDetailPageChildren2(
                                      seriesCountLabel(context, length),
                                    ),
                                  if (novel.createdAt case final date?)
                                    seriesDateLabel(context, date),
                                ].join(' · '),
                                style: TextStyle(
                                  fontSize: 9,
                                  color: Theme.of(context)
                                      .colorScheme
                                      .onSurfaceVariant,
                                ),
                              ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          if (!compact)
            IconButton(
              tooltip: l.bookmark,
              onPressed: !allowed || state.busy || state.uncertain
                  ? null
                  : () => toggleNovelBookmark(context, ref, novel),
              icon: AppGlyphIcon(
                saved == true ? AppGlyph.heartFilled : AppGlyph.heartOutline,
                size: 14,
                color: saved == true
                    ? const Color(0xFFFF3E3E)
                    : AppColors.commentMutedIconFor(
                        Theme.of(context).brightness,
                      ),
              ),
            ),
        ],
      ),
    );
  }
}

class NovelCommentsPage extends ConsumerWidget {
  const NovelCommentsPage({required this.id, this.parentId, super.key});
  final String id;
  final String? parentId;
  AppBar _header(BuildContext context) => AppBar(
    toolbarHeight: 52,
    title: Text(context.l10n.novelDetailPageTitle3),
    leading: IconButton(
      key: const ValueKey('nc-gated-back'),
      tooltip: context.l10n.back,
      icon: const Icon(Icons.chevron_left),
      onPressed: () {
        if (Navigator.canPop(context)) {
          Navigator.pop(context);
        } else {
          context.go('/novels');
        }
      },
    ),
  );
  @override
  Widget build(BuildContext context, WidgetRef ref) => ref
      .watch(novelDetailProvider(id))
      .when(
        loading: () => Scaffold(
          appBar: _header(context),
          body: const Center(child: CircularProgressIndicator()),
        ),
        error: (error, _) => Scaffold(
          appBar: _header(context),
          body: NovelError(
            error,
            () => ref.invalidate(novelDetailProvider(id)),
          ),
        ),
        data: (novel) => ref.watch(novelGateProvider(novel)) == null
            ? CommentsPage(query: CommentQuery.novel(id, parentId: parentId))
            : Scaffold(
                appBar: _header(context),
                body: NovelGate(
                  novel: novel,
                  builder: (_) => CommentsPage(
                    query: CommentQuery.novel(id, parentId: parentId),
                  ),
                ),
              ),
      );
}

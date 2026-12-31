import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../../app/theme/app_theme.dart';
import '../../../shared/theme/collection_style.dart';
import '../../../shared/theme/app_press.dart';
import '../../../shared/widgets/app_glyph.dart';
import '../../../shared/widgets/app_action_feedback.dart';
import '../../../shared/widgets/app_modal.dart';
import '../../artworks/application/global_tag_actions.dart';
import '../../artworks/domain/global_tag_editor.dart';
import '../../artworks/presentation/widgets/global_tag_dialog.dart';
import '../../artworks/domain/bookmark_tag.dart';
import '../../artworks/domain/bookmark_visibility.dart';
import '../application/novel_action_scope.dart';
import '../application/novel_favorites_providers.dart';
import '../application/novel_tag_job.dart';
import 'novel_favorites_modals.dart';
import 'novel_favorites_widgets.dart';
import 'novel_tag_components.dart';
import 'novel_widgets.dart';

class NovelTagsPage extends ConsumerWidget {
  const NovelTagsPage({
    this.initialVisibility = BookmarkVisibility.public,
    super.key,
  });
  final BookmarkVisibility initialVisibility;
  @override
  Widget build(BuildContext context, WidgetRef ref) => _Manager(
    key: ValueKey((ref.watch(novelActionScopeProvider), initialVisibility)),
    initial: initialVisibility,
  );
}

class _Manager extends ConsumerStatefulWidget {
  const _Manager({required this.initial, super.key});
  final BookmarkVisibility initial;
  @override
  ConsumerState<_Manager> createState() => _ManagerState();
}

class _ManagerState extends ConsumerState<_Manager> {
  late BookmarkVisibility _visibility = widget.initial;
  late final _scope = ref.read(novelActionScopeProvider);
  final _search = TextEditingController();
  NovelTagJobState? _completion;
  Timer? _feedbackTimer;
  @override
  void dispose() {
    _feedbackTimer?.cancel();
    _search.dispose();
    super.dispose();
  }

  String get _base => '/novels/bookmarks/tags?visibility=${_visibility.name}';

  bool _currentCompletion(NovelTagJobState completed) {
    if (!mounted ||
        _scope != ref.read(novelActionScopeProvider) ||
        _visibility != completed.visibility) {
      return false;
    }
    final current = ref.read(novelTagJobProvider);
    return current.complete && identical(current.identity, completed.identity);
  }

  void _queueCompletion(NovelTagJobState job) {
    if (!job.completionPending ||
        job.visibility != _visibility ||
        ModalRoute.of(context)?.isCurrent == false) {
      return;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_currentCompletion(job) ||
          ModalRoute.of(context)?.isCurrent == false) {
        return;
      }
      final completed = ref
          .read(novelTagJobProvider.notifier)
          .takeCompletion(job.identity);
      if (completed == null) return;
      _feedbackTimer?.cancel();
      setState(() => _completion = completed);
      if (!MediaQuery.accessibleNavigationOf(context)) {
        _feedbackTimer = Timer(const Duration(seconds: 4), () {
          if (mounted) setState(() => _completion = null);
        });
      }
    });
  }

  void _viewCompletion(NovelTagJobState completed) {
    if (!_currentCompletion(completed) || !identical(_completion, completed)) {
      return;
    }
    _feedbackTimer?.cancel();
    setState(() => _completion = null);
    context.push(
      Uri(
        path: '/novels/bookmarks',
        queryParameters: {
          'visibility': completed.visibility.name,
          'tag': completed.tag,
        },
      ).toString(),
    );
  }

  void _add() {
    if (ref.read(novelTagJobProvider).unresolved) {
      context.push('/novels/bookmarks/tags/progress');
    } else {
      context.push('/novels/bookmarks/tags/new?visibility=${_visibility.name}');
    }
  }

  Future<void> _menu(BookmarkTag tag) async {
    final provider = globalTagActionsProvider(TagCollection.novels);
    final actions = ref.read(provider);
    final visibility = _visibility;
    bool current() =>
        mounted &&
        _scope == ref.read(novelActionScopeProvider) &&
        _visibility == visibility &&
        identical(actions, ref.read(provider)) &&
        ModalRoute.isCurrentOf(context) == true;
    final operation = await showAppBottomSheet<TagOperation>(
      context: context,
      barrierColor: CollectionStyle.scrim(context),
      showDragHandle: false,
      backgroundColor: Colors.transparent,
      builder: (_) => NovelFavoriteGuard(
        scope: _scope,
        child: NovelTagActions(
          tag: tag,
          visibility: visibility,
          demo: actions != null,
          pending: actions?.pendingFor(visibility) != null,
        ),
      ),
    );
    if (!mounted || operation == null || actions == null || !current()) return;
    if (actions.needsLoginPreview) {
      final resume = await Navigator.of(context).push<bool>(
        MaterialPageRoute(
          builder: (_) => NovelFavoriteGuard(
            scope: _scope,
            child: _TagLoginPreview(visibility: visibility),
          ),
        ),
      );
      if (!mounted || !current() || resume != true) return;
      actions.completeLoginPreview();
    }
    if (!mounted || !current()) return;
    final saved = await showGlobalTagDialog(context, actions, (
      visibility: visibility,
      source: tag.name,
      replacement: operation == TagOperation.rename ? tag.name : null,
    ));
    if (saved && current()) {
      _feedbackTimer?.cancel();
      setState(() {
        _completion = null;
        _search.clear();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n,
        c = Theme.of(context).colorScheme,
        p = novelFavoriteTagsProvider(_visibility),
        s = ref.watch(p),
        job = ref.watch(novelTagJobProvider);
    final large = MediaQuery.textScalerOf(context).scale(14) > 21;
    final controller = ref.read(p.notifier), guest = _scope.user == null;
    final typing = MediaQuery.viewInsetsOf(context).bottom > 0;
    _queueCompletion(job);
    final completed = _completion;
    final search = _search.text.trim().toLowerCase();
    final tags = s.items
        .where((t) => t.name.toLowerCase().contains(search))
        .toList();
    final failed = s.initialError != null || s.refreshError != null;
    final showStatus =
        tags.isEmpty &&
        !s.isRefreshing &&
        !s.isLoadingMore &&
        s.loadMoreError == null &&
        !s.cursorLoopDetected &&
        (s.nextCursor == null || search.isNotEmpty || failed);
    return Scaffold(
      appBar: novelTagsHeader(
        context,
        title: l.ntTitle,
        back: () {
          if (context.canPop()) {
            context.pop();
          } else {
            context.go('/novels/bookmarks?visibility=${_visibility.name}');
          }
        },
        actions: [
          IconButton(
            key: const ValueKey('nt-add'),
            tooltip: l.tagsAddTooltip,
            onPressed: guest || job.busy ? null : _add,
            icon: Container(
              width: 32,
              height: 32,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppActionColors.of(context).soft,
              ),
              child: AppGlyphIcon(
                AppGlyph.plus,
                size: 18,
                color: AppActionColors.of(context).onSoft,
              ),
            ),
          ),
          const SizedBox(width: 16),
        ],
      ),
      bottomNavigationBar: Container(
        key: const ValueKey('nt-footer'),
        padding: EdgeInsets.fromLTRB(
          16,
          6,
          16,
          MediaQuery.paddingOf(context).bottom,
        ),
        constraints: BoxConstraints(minHeight: 57 + (large ? 16 : 0)),
        child: Text(
          l.ntMenuHint,
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 9, color: c.onSurfaceVariant),
        ),
      ),
      body: guest
          ? NovelFavoriteStatus(
              title: l.nfGuest,
              message: l.nfGuestHint,
              action: l.novelGoLogin,
              onAction: () => context.push(
                Uri(
                  path: '/login',
                  queryParameters: {'next': _base},
                ).toString(),
              ),
            )
          : Stack(
              fit: StackFit.expand,
              children: [
                Column(
                  children: [
                    NovelTagRange(
                      value: _visibility,
                      onChanged: (v) => setState(() {
                        _feedbackTimer?.cancel();
                        _completion = null;
                        _visibility = v;
                        _search.clear();
                      }),
                    ),
                    if (!typing || job.unresolved)
                      NovelTagBanner(
                        demo:
                            ref.watch(
                              globalTagActionsProvider(TagCollection.novels),
                            ) !=
                            null,
                        uncertain: job.uncertain,
                        onPending: job.unresolved
                            ? () => context.push(
                                '/novels/bookmarks/tags/progress',
                              )
                            : null,
                      ),
                    PendingTagCheck(
                      collection: TagCollection.novels,
                      visibility: _visibility,
                    ),
                    SizedBox(
                      key: const ValueKey('nt-search-wrap'),
                      height: large ? 76 : 52,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 6,
                        ),
                        child: TextField(
                          key: const ValueKey('nt-search'),
                          controller: _search,
                          onChanged: (_) => setState(() {}),
                          style: const TextStyle(fontSize: 10),
                          decoration:
                              CollectionStyle.field(
                                context,
                                l.ntTagSearch,
                                search: true,
                              ).copyWith(
                                prefixIcon: Center(
                                  child: AppGlyphIcon(
                                    AppGlyph.search,
                                    size: 15,
                                    color: c.onSurfaceVariant,
                                  ),
                                ),
                                prefixIconConstraints:
                                    const BoxConstraints.tightFor(
                                      width: 36,
                                      height: 40,
                                    ),
                                suffixIcon: _search.text.isEmpty
                                    ? null
                                    : IconButton(
                                        key: const ValueKey('nt-clear'),
                                        onPressed: () =>
                                            setState(_search.clear),
                                        tooltip: l.clear,
                                        icon: const Icon(
                                          Icons.highlight_off,
                                          size: 16,
                                        ),
                                      ),
                              ),
                        ),
                      ),
                    ),
                    if (!typing)
                      SizedBox(
                        key: const ValueKey('nt-summary'),
                        height: large ? 48 : 34,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Flexible(
                                child: Text(
                                  s.hasLoaded && tags.isEmpty
                                      ? (_visibility ==
                                                BookmarkVisibility.private
                                            ? l.privateVisibility
                                            : l.publicVisibility)
                                      : s.hasLoaded
                                      ? l.ntLoadedTags(
                                          s.items.length.toString(),
                                        )
                                      : l.ntCountUnknown,
                                  style: TextStyle(
                                    fontSize: 9,
                                    color: c.onSurfaceVariant,
                                  ),
                                ),
                              ),
                              Text(
                                l.ntOrder,
                                style: TextStyle(
                                  fontSize: 9,
                                  color: c.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    Expanded(
                      child: s.isInitialLoading
                          ? const Center(child: CircularProgressIndicator())
                          : showStatus
                          ? NovelFavoriteStatus(
                              tags: true,
                              title: failed
                                  ? l.bookmarkTagsSheetTitle3
                                  : search.isNotEmpty
                                  ? l.ntNoMatch
                                  : l.ntEmpty,
                              message: failed
                                  ? l.nfFailureHint
                                  : search.isNotEmpty
                                  ? l.favoritesNoLoadedTagMatch
                                  : l.ntEmptyHint,
                              action: failed
                                  ? l.novelReload
                                  : search.isNotEmpty
                                  ? l.ntClearSearch
                                  : l.ntAdd,
                              onAction: failed
                                  ? controller.refresh
                                  : search.isNotEmpty
                                  ? () => setState(_search.clear)
                                  : _add,
                            )
                          : RefreshIndicator(
                              onRefresh: controller.refresh,
                              child: ListView(
                                key: ValueKey(('nt-list', _visibility)),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                ),
                                physics: const AlwaysScrollableScrollPhysics(),
                                children: [
                                  if (s.isRefreshing)
                                    const LinearProgressIndicator(),
                                  if (s.refreshError != null)
                                    NovelError(
                                      s.refreshError,
                                      controller.refresh,
                                    ),
                                  for (final tag in tags)
                                    NovelTagListRow(
                                      tag: tag,
                                      visibility: _visibility,
                                      onMenu: () => _menu(tag),
                                      onOpen: () => context.push(
                                        Uri(
                                          path: '/novels/bookmarks',
                                          queryParameters: {
                                            'visibility': _visibility.name,
                                            'tag': tag.name,
                                          },
                                        ).toString(),
                                      ),
                                    ),
                                ],
                              ),
                            ),
                    ),
                    NovelFavoriteFooter(
                      state: s,
                      actionKey: const ValueKey('nt-more'),
                      onRefresh: controller.refresh,
                      onLoadMore: controller.loadMore,
                      emptyHint: tags.isEmpty && search.isEmpty
                          ? l.favoritesMoreTagsHint
                          : null,
                    ),
                  ],
                ),
                if (completed != null && _currentCompletion(completed))
                  AppPositionedFeedback(
                    child: Semantics(
                      liveRegion: true,
                      child: Material(
                        key: const ValueKey('nt-success'),
                        color: CollectionStyle.dark(context)
                            ? const Color(0xff394352)
                            : const Color(0xff1f2430),
                        borderRadius: BorderRadius.circular(12),
                        child: Row(
                          children: [
                            Expanded(
                              child: AppActionFeedback(
                                message: l.ntConfirmedTag(
                                  completed.added.length.toString(),
                                  completed.tag,
                                ),
                              ),
                            ),
                            Padding(
                              padding: const EdgeInsets.only(right: 1),
                              child: TextButton(
                                key: const ValueKey('nt-success-view'),
                                style: TextButton.styleFrom(
                                  minimumSize: const Size(48, 48),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                  ),
                                  foregroundColor: const Color(0xff7fa6ff),
                                  textStyle: Theme.of(context)
                                      .textTheme
                                      .bodySmall!
                                      .copyWith(fontSize: 11, height: 16 / 11),
                                ).withoutPressOverlay(),
                                onPressed: () => _viewCompletion(completed),
                                child: Text(l.ntViewConfirmed),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
              ],
            ),
    );
  }
}

class _TagLoginPreview extends StatelessWidget {
  const _TagLoginPreview({required this.visibility});
  final BookmarkVisibility visibility;
  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).colorScheme, l = context.l10n;
    final large = MediaQuery.textScalerOf(context).scale(14) > 21;
    Widget button(bool primary) => SizedBox(
      width: 220,
      child: FilledButton(
        key: ValueKey(primary ? 'nt-login-preview' : 'nt-login-later'),
        onPressed: () => Navigator.pop(context, primary),
        style: CollectionStyle.button(context, secondary: !primary, size: 14),
        child: Text(
          primary ? l.tagDemoLoginButton : l.tagDemoLater,
          textAlign: TextAlign.center,
        ),
      ),
    );
    return Scaffold(
      appBar: novelTagsHeader(
        context,
        title: l.ntTitle,
        back: () => Navigator.pop(context, false),
      ),
      body: SafeArea(
        top: false,
        bottom: false,
        child: LayoutBuilder(
          builder: (context, box) {
            final footer = MediaQuery.paddingOf(context).bottom + 23;
            return SingleChildScrollView(
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: box.maxHeight),
                child: IntrinsicHeight(
                  child: Column(
                    children: [
                      NovelTagRange(value: visibility),
                      const NovelTagBanner(demo: true),
                      Container(
                        alignment: Alignment.centerLeft,
                        constraints: BoxConstraints(minHeight: large ? 48 : 34),
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: DefaultTextStyle(
                          style: Theme.of(context).textTheme.bodySmall!
                              .copyWith(fontSize: 9, color: c.onSurfaceVariant),
                          child: Row(
                            children: [
                              Expanded(child: Text(l.ntAwaitingLogin)),
                              const SizedBox(width: 8),
                              Text(l.ntOrder),
                            ],
                          ),
                        ),
                      ),
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 24,
                            vertical: 16,
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            spacing: 12,
                            children: [
                              Container(
                                width: 64,
                                height: 64,
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: CollectionStyle.raised(context),
                                ),
                                child: Icon(
                                  Icons.login_rounded,
                                  size: 28,
                                  color: c.onSurfaceVariant,
                                ),
                              ),
                              Text(
                                l.tagDemoLoginTitle,
                                style: const TextStyle(
                                  fontSize: 18,
                                  height: 26 / 18,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              Text(
                                l.tagDemoLoginDescription,
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 10,
                                  height: 1.6,
                                  color: c.onSurfaceVariant,
                                ),
                              ),
                              button(true),
                              button(false),
                            ],
                          ),
                        ),
                      ),
                      ConstrainedBox(
                        constraints: BoxConstraints(
                          minHeight: footer < 57 ? 57 : footer,
                        ),
                        child: Padding(
                          padding: EdgeInsets.fromLTRB(
                            16,
                            6,
                            16,
                            MediaQuery.paddingOf(context).bottom,
                          ),
                          child: Text(
                            l.ntNoChanges,
                            style: TextStyle(
                              fontSize: 9,
                              color: c.onSurfaceVariant,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

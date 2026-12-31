import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../../shared/theme/collection_style.dart';
import '../../../shared/widgets/app_glyph.dart';
import '../../../shared/widgets/app_frosted_modal_surface.dart';
import '../../../shared/widgets/app_modal.dart';
import '../../auth/application/auth_providers.dart';
import '../application/artwork_feed_controller.dart';
import '../application/artwork_feed_state.dart';
import '../application/bookmark_controller.dart';
import '../application/favorites_scope.dart';
import '../domain/artwork.dart';
import '../domain/bookmark_tags_query.dart';
import '../domain/bookmark_visibility.dart';
import '../domain/feed_query.dart';
import 'widgets/artwork_feed_view.dart';
import 'widgets/artwork_grid.dart';
import 'widgets/artwork_login_message.dart';
import 'widgets/bookmark_tags_sheet.dart';
import 'widgets/favorites_components.dart';

class BookmarksPage extends ConsumerStatefulWidget {
  const BookmarksPage({
    this.initialVisibility = BookmarkVisibility.public,
    this.initialTag,
    super.key,
  });
  final BookmarkVisibility initialVisibility;
  final String? initialTag;
  @override
  ConsumerState<BookmarksPage> createState() => _BookmarksPageState();
}

class _BookmarksPageState extends ConsumerState<BookmarksPage> {
  late BookmarkVisibility _visibility = widget.initialVisibility;
  late String? _tag = widget.initialTag;
  final _selected = <String>{};
  final _retained = <String, Artwork>{};
  bool _selecting = false, _removing = false, _choosing = false;
  int _operation = 0;
  bool get _busy => _removing || _choosing;

  @override
  void didUpdateWidget(covariant BookmarksPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialVisibility != widget.initialVisibility ||
        oldWidget.initialTag != widget.initialTag) {
      _operation++;
      _visibility = widget.initialVisibility;
      _tag = widget.initialTag;
      _clearSelection();
      _removing = false;
      _choosing = false;
    }
  }

  void _clearSelection() {
    _selected.clear();
    _retained.clear();
    _selecting = false;
  }

  bool _current(FavoritesScope scope, int operation) =>
      mounted &&
      operation == _operation &&
      scope == ref.read(favoritesScopeProvider);

  void _back() {
    if (_busy) return;
    if (_selecting) {
      setState(_clearSelection);
    } else if (context.canPop()) {
      context.pop();
    } else {
      context.go('/profile');
    }
  }

  Future<void> _chooseTag(String userId) async {
    if (_busy) return;
    final scope = ref.read(favoritesScopeProvider), operation = ++_operation;
    setState(() => _choosing = true);
    try {
      final result = await showAppBottomSheet<BookmarkTagFilter>(
        context: context,
        barrierColor: CollectionStyle.scrim(context),
        showDragHandle: false,
        backgroundColor: Colors.transparent,
        builder: (_) => FavoritesScopeGuard(
          scope: scope,
          child: BookmarkTagsSheet(
            query: BookmarkTagsQuery(userId: userId, visibility: _visibility),
            selectedTag: _tag,
            allowManage: true,
          ),
        ),
      );
      if (!mounted || !_current(scope, operation) || result == null) return;
      if (result.manage) {
        context.push('/bookmarks/tags?visibility=${_visibility.name}');
      } else {
        setState(() {
          _tag = result.tag;
          _clearSelection();
        });
      }
    } finally {
      if (_current(scope, operation)) setState(() => _choosing = false);
    }
  }

  Future<void> _removeSelected(
    List<Artwork> items, {
    bool reconcileOnly = false,
  }) async {
    if (_busy || _selected.isEmpty) return;
    final scope = ref.read(favoritesScopeProvider), operation = ++_operation;
    final ids = List<String>.of(_selected);
    final snapshots = {for (final item in items) item.id: item};
    setState(() => _choosing = true);
    try {
      if (!reconcileOnly) {
        final confirmed = await showAppDialog<bool>(
          context: context,
          barrierColor: CollectionStyle.scrim(context),
          builder: (context) => FavoritesScopeGuard(
            scope: scope,
            child: Dialog(
              backgroundColor: Colors.transparent,
              elevation: 0,
              insetPadding: const EdgeInsets.symmetric(
                horizontal: 20,
                vertical: 24,
              ),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 320),
                child: AppFrostedModalSurface(
                  elevatedFrost: true,
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          context.l10n.bookmarksPageTitle,
                          style: favoritesText(
                            context,
                            20,
                            weight: FontWeight.w400,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          context.l10n.bookmarksPageContent('${ids.length}'),
                          style: favoritesText(context, 13),
                        ),
                        const SizedBox(height: 16),
                        CollectionDialogActions(
                          cancel: FilledButton(
                            style: CollectionStyle.button(
                              context,
                              secondary: true,
                              size: 12,
                            ),
                            onPressed: () => Navigator.pop(context, false),
                            child: Text(context.l10n.back),
                          ),
                          confirm: FilledButton(
                            key: const ValueKey('favorites-confirm-remove'),
                            style: CollectionStyle.button(
                              context,
                              destructive: true,
                              size: 12,
                            ),
                            onPressed: () => Navigator.pop(context, true),
                            child: Text(context.l10n.bookmarksPageChild),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
        if (!_current(scope, operation) || confirmed != true) return;
      }
      if (!_current(scope, operation)) return;
      setState(() {
        _choosing = false;
        _removing = true;
        for (final id in ids) {
          if (snapshots[id] case final artwork?) _retained[id] = artwork;
        }
      });
      final controller = ref.read(bookmarkControllerProvider.notifier);
      for (final id in ids) {
        if (!_current(scope, operation)) return;
        final snapshot = snapshots[id];
        if (snapshot != null) controller.seed(snapshot);
        final before = ref.read(bookmarkProvider(id));
        if (before.needsConfirmation || reconcileOnly) {
          if (before.needsConfirmation) await controller.reconcile(id);
        } else {
          await controller.setBookmarked(id, false);
        }
        if (!_current(scope, operation)) return;
        final result = ref.read(bookmarkProvider(id));
        setState(() {
          if (result.confirmedBookmarked == false &&
              !result.needsConfirmation) {
            _selected.remove(id);
            _retained.remove(id);
          }
        });
      }
      if (!mounted || !_current(scope, operation)) return;
      if (_selected.isEmpty) {
        setState(_clearSelection);
      } else {
        final unresolved = _selected
            .where((id) => ref.read(bookmarkProvider(id)).needsConfirmation)
            .length;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              unresolved > 0
                  ? context.l10n.favoritesUnknownResult('$unresolved')
                  : context.l10n.bookmarksPageContent2('${_selected.length}'),
            ),
          ),
        );
      }
    } finally {
      if (_current(scope, operation)) {
        setState(() {
          _choosing = false;
          _removing = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(favoritesScopeProvider, (_, _) {
      _operation++;
      setState(() {
        _clearSelection();
        _removing = false;
        _choosing = false;
        _tag = null;
        _visibility = BookmarkVisibility.public;
      });
    });
    final s = context.l10n;
    final userId = ref.watch(currentUserIdProvider);
    final scope = ref.watch(favoritesScopeProvider);
    if (userId == null) {
      return Scaffold(
        appBar: AppBar(
          title: Text(s.myBookmarks),
          leading: IconButton(
            tooltip: s.back,
            onPressed: _back,
            icon: const AppGlyphIcon(AppGlyph.chevronLeft, size: 22),
          ),
        ),
        body: const ArtworkLoginMessage(),
      );
    }
    final query = FeedQuery.bookmarks(
      userId: userId,
      visibility: _visibility,
      tag: _tag,
    );
    final feed = ref.watch(artworkFeedProvider(query));
    final controller = ref.read(artworkFeedProvider(query).notifier);
    final bookmarks = ref.watch(bookmarkControllerProvider);
    final items = {for (final item in feed.items) item.id: item, ..._retained}
        .values
        .where((item) {
          final value = bookmarks[item.id];
          return value?.confirmedBookmarked != false ||
              value?.needsConfirmation == true;
        })
        .toList();
    if (!_busy) _selected.retainAll(items.map((a) => a.id).toSet());
    final unknown = _selected
        .where((id) => bookmarks[id]?.needsConfirmation == true)
        .length;
    final visible = ArtworkFeedState(
      items: items,
      nextCursor: feed.nextCursor,
      hasLoaded: feed.hasLoaded || items.isNotEmpty,
      isInitialLoading: feed.isInitialLoading && items.isEmpty,
      isRefreshing: feed.isRefreshing,
      isLoadingMore: feed.isLoadingMore,
      initialError: items.isEmpty ? feed.initialError : null,
      refreshError:
          feed.refreshError ?? (items.isNotEmpty ? feed.initialError : null),
      loadMoreError: feed.loadMoreError,
      requiresManualLoad: feed.requiresManualLoad,
      cursorLoopDetected: feed.cursorLoopDetected,
      snapshotSavedAt: feed.snapshotSavedAt,
    );
    return PopScope(
      canPop: !_selecting && !_busy,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && !_busy) setState(_clearSelection);
      },
      child: Scaffold(
        appBar: AppBar(
          key: const ValueKey('favorites-header'),
          toolbarHeight: 52,
          titleSpacing: 0,
          leadingWidth: _selecting
              ? 38 + MediaQuery.textScalerOf(context).scale(13) * 2
              : 48,
          centerTitle: _selecting,
          leading: _selecting
              ? TextButton(
                  key: const ValueKey('favorites-cancel-selection'),
                  onPressed: _busy ? null : () => setState(_clearSelection),
                  child: Text(s.cancel, style: const TextStyle(fontSize: 13)),
                )
              : IconButton(
                  tooltip: s.back,
                  onPressed: _back,
                  icon: const AppGlyphIcon(AppGlyph.chevronLeft, size: 22),
                ),
          title: Text(
            _selecting
                ? s.bookmarksPageTitle2('${_selected.length}')
                : s.myBookmarks,
            style: favoritesText(
              context,
              _selecting ? 15 : 17,
              weight: _selecting ? FontWeight.w500 : FontWeight.w400,
            ),
          ),
          actions: [
            if (items.isNotEmpty)
              TextButton(
                key: ValueKey(
                  _selecting ? 'bookmarks-select-all' : 'bookmarks-select',
                ),
                onPressed: _busy
                    ? null
                    : () => setState(() {
                        if (_selecting) {
                          _selected.addAll(items.map((a) => a.id));
                        } else {
                          _selecting = true;
                        }
                      }),
                child: Text(
                  _selecting ? s.bookmarksPageChild2 : s.bookmarksPageChild3,
                  style: TextStyle(fontSize: _selecting ? 13 : 11),
                ),
              ),
          ],
        ),
        bottomNavigationBar: !_selecting
            ? null
            : SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 6, 16, 0),
                  child: FilledButton(
                    key: const ValueKey('bookmarks-remove-selected'),
                    style: CollectionStyle.button(context, destructive: true),
                    onPressed: _busy || _selected.isEmpty || unknown > 0
                        ? null
                        : () => _removeSelected(items),
                    child: Text(
                      _removing
                          ? s.bookmarksPageChild4
                          : s.bookmarksPageChild5('${_selected.length}'),
                    ),
                  ),
                ),
              ),
        body: SafeArea(
          top: false,
          child: ArtworkFeedView(
            state: visible,
            onRefresh: _busy ? () async {} : controller.refresh,
            onLoadMore: controller.loadMore,
            automaticLoadingEnabled: !_selecting && !_busy,
            scrollKey: const PageStorageKey('bookmarks-scroll'),
            scrollIdentity: (query, controller, scope),
            slivers: [
              SliverToBoxAdapter(
                child: FavoritesFilters(
                  visibility: _visibility,
                  tag: _tag,
                  onVisibility: _busy
                      ? null
                      : (v) => setState(() {
                          _visibility = v;
                          _tag = null;
                          _clearSelection();
                        }),
                  onTag: _busy ? null : () => _chooseTag(userId),
                ),
              ),
              if (unknown > 0)
                SliverToBoxAdapter(
                  child: Padding(
                    key: const ValueKey('favorites-unknown-result'),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 8,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          s.favoritesUnknownResult('$unknown'),
                          style: favoritesText(context, 12),
                        ),
                        TextButton(
                          key: const ValueKey('favorites-reconcile'),
                          onPressed: _busy
                              ? null
                              : () =>
                                    _removeSelected(items, reconcileOnly: true),
                          child: Text(s.favoritesReconcile),
                        ),
                      ],
                    ),
                  ),
                ),
              ArtworkFeedSliver(
                state: visible,
                onRefresh: controller.refresh,
                onLoadMore: controller.loadMore,
                emptyTitle: _tag != null
                    ? s.bookmarksPageEmptyTitle2
                    : _visibility == BookmarkVisibility.private
                    ? s.nfEmptyPrivate
                    : s.bookmarksPageEmptyTitle,
                emptyMessage: _tag != null
                    ? s.bookmarksPageTagHint
                    : _visibility == BookmarkVisibility.private
                    ? s.nfPrivateHint
                    : s.bookmarksPageEmptyMessage,
                initialErrorTitle: s.nfFailure,
                partialEmptyMessage: s.favoritesMoreHint,
                artworkSliver: ArtworkGrid(
                  artworks: items,
                  selectedIds: _selecting ? _selected : null,
                  selectionEnabled: !_busy,
                  onSelectionChanged: (id) => setState(() {
                    if (!_selected.add(id)) _selected.remove(id);
                  }),
                ),
              ),
              const SliverToBoxAdapter(child: SizedBox(height: 24)),
            ],
          ),
        ),
      ),
    );
  }
}

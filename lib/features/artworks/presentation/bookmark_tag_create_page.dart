import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../../shared/theme/collection_style.dart';
import '../../../shared/widgets/app_modal.dart';
import '../../content_control/application/content_control_providers.dart';
import '../application/artwork_feed_controller.dart';
import '../application/artwork_feed_state.dart';
import '../application/bookmark_controller.dart';
import '../application/bookmark_tag_capacity.dart';
import '../application/bookmark_tags_controller.dart';
import '../application/favorites_scope.dart';
import '../domain/artwork.dart';
import '../domain/bookmark_tags_query.dart';
import '../domain/bookmark_visibility.dart';
import '../domain/feed_query.dart';
import 'widgets/artwork_feed_view.dart';
import 'widgets/artwork_grid.dart';
import 'widgets/artwork_login_message.dart';
import 'widgets/bookmark_tag_components.dart';
import 'widgets/favorites_components.dart';

class BookmarkTagCreatePage extends ConsumerStatefulWidget {
  const BookmarkTagCreatePage({
    this.initialVisibility = BookmarkVisibility.public,
    super.key,
  });
  final BookmarkVisibility initialVisibility;
  @override
  ConsumerState<BookmarkTagCreatePage> createState() =>
      _BookmarkTagCreatePageState();
}

class _BookmarkTagCreatePageState extends ConsumerState<BookmarkTagCreatePage> {
  final _name = TextEditingController();
  final _scroll = ScrollController();
  final _selected = <String>{}, _full = <String>{};
  final _retained = <String, Artwork>{};
  late BookmarkVisibility _visibility = widget.initialVisibility;
  bool _busy = false;
  bool _awaitingConfirmation = false;
  int _operation = 0;
  String? _error, _pendingTag;
  @override
  void dispose() {
    _name.dispose();
    _scroll.dispose();
    super.dispose();
  }

  bool _current(FavoritesScope scope, int op) =>
      mounted && op == _operation && scope == ref.read(favoritesScopeProvider);
  void _reset() {
    _selected.clear();
    _full.clear();
    _retained.clear();
    _error = null;
    _pendingTag = null;
  }

  void _back() {
    if (_busy) return;
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/bookmarks/tags?visibility=${_visibility.name}');
    }
  }

  Future<bool?> _confirm(FavoritesScope scope, int op, Widget child) async {
    setState(() => _awaitingConfirmation = true);
    try {
      return await showAppDialog<bool>(
        context: context,
        barrierColor: CollectionStyle.scrim(context),
        builder: (_) => FavoritesScopeGuard(scope: scope, child: child),
      );
    } finally {
      if (_current(scope, op)) {
        setState(() => _awaitingConfirmation = false);
      }
    }
  }

  Future<void> _reconcile() async {
    if (_busy) return;
    final scope = ref.read(favoritesScopeProvider), op = ++_operation;
    final ids = List.of(_selected);
    setState(() => _busy = true);
    try {
      final controller = ref.read(bookmarkControllerProvider.notifier);
      for (final id in ids) {
        if (!_current(scope, op)) return;
        if (ref.read(bookmarkProvider(id)).needsConfirmation) {
          await controller.reconcile(id);
        }
        if (!_current(scope, op)) return;
        final value = ref.read(bookmarkProvider(id));
        if (!value.needsConfirmation &&
            value.error == null &&
            value.confirmedBookmarked == true &&
            value.tags?.contains(_pendingTag) == true) {
          setState(() {
            _selected.remove(id);
            _retained.remove(id);
          });
        }
      }
      if (!_current(scope, op)) return;
      final unknown = _selected.any(
        (id) => ref.read(bookmarkProvider(id)).needsConfirmation,
      );
      setState(() {
        _error = unknown
            ? context.l10n.tagsUnknown
            : _selected.isEmpty
            ? null
            : context.l10n.bookmarkTagCreatePageSave6('${_selected.length}');
        if (!unknown) _pendingTag = null;
      });
      if (_selected.isEmpty) {
        _busy = false;
        _back();
      }
    } finally {
      if (_current(scope, op)) setState(() => _busy = false);
    }
  }

  Future<void> _save(String userId, List<Artwork> items) async {
    if (_busy ||
        _selected.any(
          (id) => ref.read(bookmarkProvider(id)).needsConfirmation,
        )) {
      return;
    }
    final name = _name.text.trim();
    if (_scroll.hasClients) _scroll.jumpTo(0);
    if (name.isEmpty || _selected.isEmpty || RegExp(r'\s').hasMatch(name)) {
      setState(
        () => _error = name.isEmpty
            ? context.l10n.bookmarkTagCreatePageSave
            : _selected.isEmpty
            ? context.l10n.bookmarkTagCreatePageSave2
            : context.l10n.bookmarkTagCreatePageSave3,
      );
      return;
    }
    FocusScope.of(context).unfocus();
    final scope = ref.read(favoritesScopeProvider), op = ++_operation;
    final ids = Set<String>.of(_selected);
    final snapshots = {
      for (final item in items)
        if (ids.contains(item.id)) item.id: item,
    };
    setState(() {
      _busy = true;
      _error = null;
      _retained.addAll(snapshots);
    });
    try {
      final capacity = await ref.read(bookmarkTagCapacityProvider)(
        ids,
        name,
        _visibility,
      );
      if (!mounted || !_current(scope, op) || capacity.cancelled) return;
      setState(
        () => _full
          ..clear()
          ..addAll(capacity.full),
      );
      if (capacity.unreadable.isNotEmpty) {
        setState(() => _error = context.l10n.tagsPreflightFailed);
        return;
      }
      if (capacity.full.isNotEmpty) {
        final remove = await _confirm(
          scope,
          op,
          BookmarkTagLimit(
            works: [
              for (final id in capacity.full)
                if (snapshots[id] != null) snapshots[id]!,
            ],
            remaining: ids.length - capacity.full.length,
          ),
        );
        if (!mounted || !_current(scope, op) || remove != true) return;
        setState(() {
          _selected.removeAll(capacity.full);
          _retained.removeWhere((id, _) => capacity.full.contains(id));
          _full.clear();
        });
        ids.removeAll(capacity.full);
        if (ids.isEmpty) return;
      }
      final tags = ref.read(
        bookmarkTagsProvider(
          BookmarkTagsQuery(userId: userId, visibility: _visibility),
        ),
      );
      final same = tags.items.where((tag) => tag.name == name);
      final confirm = await _confirm(
        scope,
        op,
        BookmarkTagConfirm(
          name: name,
          visibility: _visibility,
          count: ids.length,
          existing: same.isEmpty ? null : same.first,
        ),
      );
      if (!_current(scope, op) || confirm != true) return;
      _pendingTag = name;
      final result = await ref
          .read(bookmarkControllerProvider.notifier)
          .addTagToBookmarks(ids, name, requiredVisibility: _visibility);
      if (!mounted || !_current(scope, op) || result.cancelled) return;
      setState(() {
        _selected.removeAll(result.successfulIds);
        _retained.removeWhere((id, _) => result.successfulIds.contains(id));
        final unknown = _selected.any(
          (id) => ref.read(bookmarkProvider(id)).needsConfirmation,
        );
        _error = unknown
            ? context.l10n.tagsUnknown
            : _selected.isEmpty
            ? null
            : context.l10n.bookmarkTagCreatePageSave6('${_selected.length}');
        if (!unknown) _pendingTag = null;
      });
      if (_selected.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(context.l10n.bookmarkTagCreatePageContent2)),
        );
        _busy = false;
        _back();
      }
    } finally {
      if (_current(scope, op)) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(
      favoritesScopeProvider,
      (_, _) => setState(() {
        _operation++;
        _reset();
        _busy = false;
        _awaitingConfirmation = false;
        _name.clear();
        _visibility = BookmarkVisibility.public;
      }),
    );
    final scope = ref.watch(favoritesScopeProvider),
        s = context.l10n,
        c = Theme.of(context).colorScheme;
    final bookmarks = ref.watch(bookmarkControllerProvider);
    final unknown = _selected.any(
      (id) => bookmarks[id]?.needsConfirmation == true,
    );
    final userId = scope.userId;
    final query = userId == null
        ? null
        : FeedQuery.bookmarks(userId: userId, visibility: _visibility);
    final feed = query == null ? null : ref.watch(artworkFeedProvider(query));
    final controller = query == null
        ? null
        : ref.read(artworkFeedProvider(query).notifier);
    final items = {
      for (final item in feed?.items ?? <Artwork>[]) item.id: item,
      ..._retained,
    }.values.toList();
    if (userId != null) {
      ref.watch(
        bookmarkTagsProvider(
          BookmarkTagsQuery(userId: userId, visibility: _visibility),
        ),
      );
    }
    final bar = AppBar(
      toolbarHeight: 52,
      leadingWidth:
          60 +
          (MediaQuery.textScalerOf(context).scale(13) - 13).clamp(0, 40) * 2,
      centerTitle: true,
      leading: TextButton(
        onPressed: _busy ? null : _back,
        child: Text(s.cancel, style: const TextStyle(fontSize: 13)),
      ),
      title: Text(
        s.bookmarkTagCreatePageTitle3,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: favoritesText(context, 15, weight: FontWeight.w500),
      ),
      actions: [
        TextButton(
          key: const ValueKey('bookmark-tag-create-save'),
          onPressed: userId == null || _busy || unknown
              ? null
              : () => _save(userId, items),
          child: Text(s.tagsSave, style: const TextStyle(fontSize: 13)),
        ),
        const SizedBox(width: 4),
      ],
    );
    if (userId == null) {
      return Scaffold(appBar: bar, body: const ArtworkLoginMessage());
    }
    final visible = ArtworkFeedState(
      items: items,
      hasLoaded: feed!.hasLoaded || items.isNotEmpty,
      nextCursor: feed.nextCursor,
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
      canPop: !_busy,
      child: Scaffold(
        appBar: bar,
        body: SafeArea(
          top: false,
          child: ArtworkFeedView(
            scrollController: _scroll,
            state: visible,
            onRefresh: _busy ? () async {} : controller!.refresh,
            onLoadMore: controller!.loadMore,
            automaticLoadingEnabled: !_busy && _selected.isEmpty,
            scrollKey: const PageStorageKey('bookmark-tag-create-scroll'),
            scrollIdentity: (scope, query),
            slivers: [
              if (_busy && !_awaitingConfirmation)
                SliverToBoxAdapter(
                  child: LinearProgressIndicator(semanticsLabel: s.tagsAdding),
                ),
              SliverToBoxAdapter(
                child: Padding(
                  key: const ValueKey('tag-name-wrap'),
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        s.bookmarkTagCreatePageLabelText,
                        style: favoritesText(context, 10, secondary: true),
                      ),
                      const SizedBox(height: 8),
                      Stack(
                        alignment: Alignment.centerRight,
                        children: [
                          TextField(
                            key: const ValueKey('bookmark-tag-name'),
                            controller: _name,
                            enabled: !_busy && !unknown,
                            style: favoritesText(context, 14),
                            onChanged: (_) => setState(() {
                              _full.clear();
                            }),
                            decoration: CollectionStyle.field(
                              context,
                              s.tagsNameHint,
                              clearable: true,
                            ),
                          ),
                          if (_name.text.isNotEmpty)
                            IconButton(
                              tooltip: s.clear,
                              onPressed: _busy || unknown
                                  ? null
                                  : () => setState(() {
                                      _name.clear();
                                      _full.clear();
                                    }),
                              icon: Icon(
                                Icons.highlight_off,
                                size: 15,
                                color: c.onSurfaceVariant,
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        s.bookmarkTagCreatePageHelperText,
                        style: favoritesText(context, 9, secondary: true),
                      ),
                    ],
                  ),
                ),
              ),
              SliverToBoxAdapter(
                child: TagVisibilityTabs(
                  value: _visibility,
                  onChanged: _busy || unknown
                      ? null
                      : (v) => setState(() {
                          _visibility = v;
                          _reset();
                        }),
                ),
              ),
              if (_error != null)
                SliverToBoxAdapter(
                  child: Padding(
                    key: const ValueKey('tag-create-error'),
                    padding: const EdgeInsets.all(16),
                    child: Text(
                      _error!,
                      style: favoritesText(
                        context,
                        12,
                      ).copyWith(color: c.error),
                    ),
                  ),
                ),
              if (unknown)
                SliverToBoxAdapter(
                  child: TextButton(
                    key: const ValueKey('tag-reconcile'),
                    onPressed: _busy ? null : _reconcile,
                    child: Text(s.tagsReconcile),
                  ),
                ),
              if (_full.isNotEmpty && !_awaitingConfirmation)
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Text(
                      s.tagsLimitTitle,
                      style: favoritesText(
                        context,
                        12,
                      ).copyWith(color: c.error),
                    ),
                  ),
                ),
              SliverToBoxAdapter(
                child: Padding(
                  key: const ValueKey('tag-pick-header'),
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 8,
                    children: [
                      Text(s.tagsPick, style: favoritesText(context, 11)),
                      Wrap(
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text(
                            s.bookmarksPageTitle2('${_selected.length}'),
                            style: favoritesText(context, 9, secondary: true),
                          ),
                          if (items.isNotEmpty)
                            TextButton(
                              style: TextButton.styleFrom(
                                padding: const EdgeInsetsDirectional.only(
                                  start: 8,
                                ),
                                minimumSize: const Size(48, 48),
                              ),
                              key: const ValueKey('tag-select-loaded'),
                              onPressed: _busy || unknown
                                  ? null
                                  : () => setState(
                                      () => _selected.addAll(
                                        items.map((a) => a.id),
                                      ),
                                    ),
                              child: Text(
                                s.bookmarkTagCreatePageChild4,
                                style: const TextStyle(fontSize: 10),
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              ArtworkFeedSliver(
                state: visible,
                onRefresh: controller.refresh,
                onLoadMore: controller.loadMore,
                emptyTitle: s.bookmarkTagCreatePageEmptyTitle,
                partialEmptyMessage: s.favoritesMoreHint,
                initialErrorTitle: s.nfFailure,
                artworkSliver: ArtworkGrid(
                  artworks: items,
                  mainAxisSpacing: 10,
                  cardBuilder: (artwork) => Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      ArtworkCard(
                        artwork: artwork,
                        presentation: ArtworkCardPresentation.tagPicker,
                        bottomSpacing: 0,
                        selected: _selected.contains(artwork.id),
                        onSelectionChanged: _busy || unknown
                            ? null
                            : () => setState(() {
                                if (!_selected.add(artwork.id)) {
                                  _selected.remove(artwork.id);
                                  _retained.remove(artwork.id);
                                }
                                _full.remove(artwork.id);
                              }),
                      ),
                      if (_full.contains(artwork.id) && !_awaitingConfirmation)
                        Padding(
                          padding: const EdgeInsets.all(4),
                          child: Text(
                            ref.watch(artworkContentGateProvider(artwork)) ==
                                    null
                                ? '${artwork.title} · ${s.bookmarkTagCreatePageSave5}'
                                : s.bookmarkTagCreatePageSave5,
                            style: favoritesText(
                              context,
                              10,
                            ).copyWith(color: c.error),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

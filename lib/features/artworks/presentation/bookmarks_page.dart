import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../auth/application/auth_providers.dart';
import '../application/artwork_account_scope.dart';
import '../application/artwork_feed_controller.dart';
import '../application/bookmark_controller.dart';
import '../domain/artwork.dart';
import '../domain/bookmark_tags_query.dart';
import '../domain/bookmark_visibility.dart';
import '../domain/feed_query.dart';
import 'widgets/artwork_feed_view.dart';
import 'widgets/artwork_grid.dart';
import 'widgets/artwork_login_message.dart';
import 'widgets/bookmark_tags_sheet.dart';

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
  final _failedItems = <String, Artwork>{};
  bool _selecting = false;
  bool _removing = false;

  @override
  void didUpdateWidget(covariant BookmarksPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialVisibility != widget.initialVisibility ||
        oldWidget.initialTag != widget.initialTag) {
      _visibility = widget.initialVisibility;
      _tag = widget.initialTag;
      _clearSelection();
    }
  }

  void _clearSelection() {
    _selected.clear();
    _failedItems.clear();
    _selecting = false;
  }

  void _back() {
    if (_selecting && !_removing) {
      setState(_clearSelection);
    } else if (context.canPop()) {
      context.pop();
    } else {
      context.go('/profile');
    }
  }

  Future<void> _chooseTag(String userId) async {
    final scope = ref.read(artworkAccountScopeProvider);
    final result = await showModalBottomSheet<BookmarkTagFilter>(
      context: context,
      useSafeArea: true,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (context) => BookmarkTagsSheet(
        query: BookmarkTagsQuery(userId: userId, visibility: _visibility),
        selectedTag: _tag,
      ),
    );
    if (!mounted ||
        result == null ||
        scope != ref.read(artworkAccountScopeProvider) ||
        userId != ref.read(currentUserIdProvider)) {
      return;
    }
    setState(() {
      _tag = result.tag;
      _clearSelection();
    });
  }

  Future<void> _removeSelected(List<Artwork> items) async {
    final scope = ref.read(artworkAccountScopeProvider);
    final userId = ref.read(currentUserIdProvider);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(context.l10n.bookmarksPageTitle),
        content: Text(
          context.l10n.bookmarksPageContent((_selected.length).toString()),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(context.l10n.back),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(context.l10n.bookmarksPageChild),
          ),
        ],
      ),
    );
    if (!mounted ||
        confirmed != true ||
        scope != ref.read(artworkAccountScopeProvider) ||
        userId != ref.read(currentUserIdProvider)) {
      return;
    }
    setState(() => _removing = true);
    final snapshots = {for (final item in items) item.id: item};
    final controller = ref.read(bookmarkControllerProvider.notifier);
    for (final id in List.of(_selected)) {
      if (!mounted ||
          scope != ref.read(artworkAccountScopeProvider) ||
          userId != ref.read(currentUserIdProvider)) {
        return;
      }
      final artwork = snapshots[id];
      if (artwork != null) controller.seed(artwork);
      await controller.setBookmarked(id, false);
      if (!mounted ||
          scope != ref.read(artworkAccountScopeProvider) ||
          userId != ref.read(currentUserIdProvider)) {
        return;
      }
      final result = ref.read(bookmarkProvider(id));
      if (result.confirmedBookmarked == false && !result.needsConfirmation) {
        _selected.remove(id);
        _failedItems.remove(id);
      } else if (artwork != null) {
        _failedItems[id] = artwork;
      }
    }
    if (!mounted) return;
    setState(() {
      _removing = false;
      if (_selected.isEmpty) _clearSelection();
    });
    if (_selected.isNotEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            context.l10n.bookmarksPageContent2((_selected.length).toString()),
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(artworkAccountScopeProvider, (_, _) {
      if (!mounted) return;
      setState(() {
        _clearSelection();
        _removing = false;
      });
    });
    final userId = ref.watch(currentUserIdProvider);
    final scope = ref.watch(artworkAccountScopeProvider);
    if (userId == null) {
      return Scaffold(
        appBar: AppBar(
          title: Text(context.l10n.myBookmarks),
          leading: BackButton(onPressed: _back),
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
    final items = {
      for (final item in feed.items) item.id: item,
      ..._failedItems,
    }.values.toList();
    return PopScope(
      canPop: !_selecting && !_removing,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && !_removing) setState(_clearSelection);
      },
      child: Scaffold(
        appBar: AppBar(
          leading: _selecting
              ? IconButton(
                  tooltip: context.l10n.bookmarksPageTooltip,
                  onPressed: _removing ? null : () => setState(_clearSelection),
                  icon: const Icon(Icons.close),
                )
              : BackButton(onPressed: _back),
          title: Text(
            _selecting
                ? context.l10n.bookmarksPageTitle2(
                    (_selected.length).toString(),
                  )
                : context.l10n.myBookmarks,
          ),
          actions: [
            TextButton(
              key: ValueKey(
                _selecting ? 'bookmarks-select-all' : 'bookmarks-select',
              ),
              onPressed: _removing || items.isEmpty
                  ? null
                  : () => setState(() {
                      if (_selecting) {
                        _selected.addAll(items.map((item) => item.id));
                      } else {
                        _selecting = true;
                      }
                    }),
              child: Text(
                _selecting
                    ? context.l10n.bookmarksPageChild2
                    : context.l10n.bookmarksPageChild3,
              ),
            ),
          ],
        ),
        bottomNavigationBar: _selecting
            ? SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                  child: FilledButton(
                    key: const ValueKey('bookmarks-remove-selected'),
                    onPressed: _removing || _selected.isEmpty
                        ? null
                        : () => _removeSelected(items),
                    child: Text(
                      _removing
                          ? context.l10n.bookmarksPageChild4
                          : context.l10n.bookmarksPageChild5(
                              (_selected.length).toString(),
                            ),
                    ),
                  ),
                ),
              )
            : null,
        body: SafeArea(
          top: false,
          child: ArtworkFeedView(
            state: feed,
            onRefresh: controller.refresh,
            onLoadMore: controller.loadMore,
            scrollKey: const PageStorageKey('bookmarks-scroll'),
            scrollIdentity: (query, controller, scope),
            slivers: [
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                  child: Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      for (final visibility in BookmarkVisibility.values)
                        ChoiceChip(
                          key: ValueKey(
                            'bookmarks-visibility-${visibility.name}',
                          ),
                          showCheckmark:
                              visibility != BookmarkVisibility.private,
                          label: Text(
                            visibility == BookmarkVisibility.public
                                ? context.l10n.publicVisibility
                                : context.l10n.privateVisibility,
                          ),
                          avatar: visibility == BookmarkVisibility.private
                              ? const Icon(Icons.lock_outline, size: 16)
                              : null,
                          selected: _visibility == visibility,
                          onSelected: _removing
                              ? null
                              : (_) => setState(() {
                                  _visibility = visibility;
                                  _tag = null;
                                  _clearSelection();
                                }),
                        ),
                      ActionChip(
                        key: const ValueKey('bookmark-tags-filter'),
                        label: Text(_tag ?? context.l10n.bookmarkTagsPageTitle),
                        avatar: const Icon(Icons.filter_list, size: 18),
                        onPressed: _removing ? null : () => _chooseTag(userId),
                      ),
                      Text(
                        context.l10n.bookmarksPageChildren,
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                      TextButton(
                        onPressed: _removing
                            ? null
                            : () => context.push(
                                '/bookmarks/tags?visibility=${_visibility.name}',
                              ),
                        child: Text(context.l10n.bookmarksPageChild6),
                      ),
                    ],
                  ),
                ),
              ),
              ArtworkFeedSliver(
                state: feed,
                onRefresh: controller.refresh,
                onLoadMore: controller.loadMore,
                emptyTitle: _tag == null
                    ? context.l10n.bookmarksPageEmptyTitle
                    : context.l10n.bookmarksPageEmptyTitle2,
                emptyMessage: context.l10n.bookmarksPageEmptyMessage,
                artworkSliver: ArtworkGrid(
                  artworks: items,
                  selectedIds: _selecting ? _selected : null,
                  selectionEnabled: !_removing,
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

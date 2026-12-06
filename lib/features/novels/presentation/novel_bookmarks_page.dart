import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../artworks/application/artwork_account_scope.dart';
import '../../artworks/domain/bookmark_visibility.dart';
import '../../auth/application/auth_providers.dart';
import '../application/novel_providers.dart';
import '../domain/novel.dart';
import 'novel_widgets.dart';

class NovelBookmarksPage extends ConsumerStatefulWidget {
  const NovelBookmarksPage({super.key});
  @override
  ConsumerState<NovelBookmarksPage> createState() => _NovelBookmarksPageState();
}

class _NovelBookmarksPageState extends ConsumerState<NovelBookmarksPage> {
  BookmarkVisibility _visibility = BookmarkVisibility.public;
  String? _tag;
  bool _selecting = false, _busy = false;
  final _selected = <String>{};
  String? _result;
  Future<void> _remove() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(
          context.l10n.novelBookmarksPageTitle((_selected.length).toString()),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(context.l10n.back),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(context.l10n.removeBookmark),
          ),
        ],
      ),
    );
    if (!mounted || confirmed != true) return;
    setState(() => _busy = true);
    final scope = ref.read(artworkAccountScopeProvider);
    var success = 0;
    final failed = <String>{};
    for (final id in _selected.toList()) {
      if (!mounted || ref.read(artworkAccountScopeProvider) != scope) return;
      final ok = await ref
          .read(
            novelActionProvider((kind: NovelActionKind.bookmark, id: id))
                .notifier,
          )
          .set(false);
      if (ok) {
        success++;
      } else {
        failed.add(id);
      }
    }
    if (mounted) {
      setState(() {
        _busy = false;
        _selected
          ..clear()
          ..addAll(failed);
        _result = context.l10n.novelBookmarksPageRemove2(
          (success).toString(),
          (failed.isEmpty
                  ? ''
                  : context.l10n.novelBookmarksPageRemove(
                      (failed.length).toString(),
                    ))
              .toString(),
        );
      });
    }
  }

  Future<void> _chooseTag() async {
    final result = await showModalBottomSheet<String>(
      context: context,
      useSafeArea: true,
      builder: (context) => _NovelTags(visibility: _visibility),
    );
    if (mounted && result != null) {
      setState(() {
        _tag = result.isEmpty ? null : result;
        _selected.clear();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(currentUserIdProvider);
    if (user == null) {
      return Scaffold(
        appBar: AppBar(title: Text(context.l10n.novelBookmarksPageTitle2)),
        body: Center(child: Text(context.l10n.novelBookmarksPageChild)),
      );
    }
    final query = NovelQuery(
      kind: NovelFeedKind.bookmarks,
      userId: user,
      visibility: _visibility,
      tag: _tag,
    );
    final state = ref.watch(novelFeedProvider(query));
    final controller = ref.read(novelFeedProvider(query).notifier);
    return Scaffold(
      appBar: AppBar(
        title: Text(context.l10n.novelBookmarksPageTitle2),
        actions: [
          TextButton(
            onPressed: _busy
                ? null
                : () => setState(() {
                    _selecting = !_selecting;
                    _selected.clear();
                  }),
            child: Text(
              _selecting ? context.l10n.done : context.l10n.bookmarksPageChild3,
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                SegmentedButton<BookmarkVisibility>(
                  segments: [
                    ButtonSegment(
                      value: BookmarkVisibility.public,
                      label: Text(context.l10n.publicVisibility),
                    ),
                    ButtonSegment(
                      value: BookmarkVisibility.private,
                      label: Text(context.l10n.privateVisibility),
                    ),
                  ],
                  selected: {_visibility},
                  onSelectionChanged: _busy
                      ? null
                      : (v) => setState(() {
                          _visibility = v.single;
                          _tag = null;
                          _selected.clear();
                        }),
                ),
                ActionChip(
                  label: Text(_tag ?? context.l10n.bookmarkTagsSheetTitle2),
                  onPressed: _busy ? null : _chooseTag,
                ),
              ],
            ),
          ),
          if (_result != null)
            Padding(padding: const EdgeInsets.all(8), child: Text(_result!)),
          if (_selecting)
            TextButton(
              onPressed: _busy || _selected.isEmpty ? null : _remove,
              child: Text(
                _busy
                    ? context.l10n.novelBookmarksPageChild2
                    : context.l10n.novelBookmarksPageChild3(
                        (_selected.length).toString(),
                      ),
              ),
            ),
          Expanded(
            child: RefreshIndicator(
              onRefresh: controller.refresh,
              child: ListView.builder(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(16),
                itemCount: state.items.length + 2,
                itemBuilder: (context, index) {
                  if (index == 0) {
                    return Column(
                      children: [
                        if (state.isInitialLoading || state.isRefreshing)
                          const LinearProgressIndicator(),
                        if (state.initialError != null ||
                            state.refreshError != null)
                          NovelError(
                            state.initialError ?? state.refreshError,
                            controller.refresh,
                          ),
                        if (state.hasLoaded && state.items.isEmpty)
                          Text(context.l10n.novelBookmarksPageChildren),
                      ],
                    );
                  }
                  if (index <= state.items.length) {
                    final novel = state.items[index - 1];
                    return NovelRow(
                      novel: novel,
                      selected: _selecting
                          ? _selected.contains(novel.id)
                          : null,
                      onSelect: _selecting
                          ? () => setState(() {
                              if (!_busy && !_selected.remove(novel.id)) {
                                _selected.add(novel.id);
                              }
                            })
                          : null,
                    );
                  }
                  return Column(
                    children: [
                      if (state.loadMoreError != null)
                        Text(novelFailureLabel(state.loadMoreError)),
                      if (state.canLoadMore)
                        TextButton(
                          onPressed: state.isLoadingMore
                              ? null
                              : controller.loadMore,
                          child: Text(context.l10n.novelBookmarksPageChild4),
                        ),
                    ],
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _NovelTags extends ConsumerWidget {
  const _NovelTags({required this.visibility});
  final BookmarkVisibility visibility;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(novelTagsProvider(visibility));
    final controller = ref.read(novelTagsProvider(visibility).notifier);
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Text(
          context.l10n.novelBookmarksPageChildren2,
          style: Theme.of(context).textTheme.titleLarge,
        ),
        ListTile(
          title: Text(context.l10n.bookmarkTagsSheetTitle2),
          onTap: () => Navigator.pop(context, ''),
        ),
        if (state.isInitialLoading) const LinearProgressIndicator(),
        for (final tag in state.items)
          ListTile(
            title: Text(tag.name),
            trailing: tag.count == null ? null : Text('${tag.count}'),
            onTap: () => Navigator.pop(context, tag.name),
          ),
        if (state.initialError != null)
          NovelError(state.initialError, controller.refresh),
        if (state.loadMoreError != null)
          Text(novelFailureLabel(state.loadMoreError)),
        if (state.canLoadMore)
          TextButton(
            onPressed: state.isLoadingMore ? null : controller.loadMore,
            child: Text(context.l10n.novelBookmarksPageChild5),
          ),
        Text(context.l10n.novelBookmarksPageChildren3),
      ],
    );
  }
}

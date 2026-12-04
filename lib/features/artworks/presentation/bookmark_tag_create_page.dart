import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/errors/app_failure.dart';
import '../../auth/application/auth_providers.dart';
import '../application/artwork_account_scope.dart';
import '../application/artwork_feed_controller.dart';
import '../application/bookmark_controller.dart';
import '../application/bookmark_tags_controller.dart';
import '../domain/artwork.dart';
import '../domain/bookmark_tags_query.dart';
import '../domain/bookmark_visibility.dart';
import '../domain/feed_query.dart';
import 'widgets/artwork_feed_view.dart';
import 'widgets/artwork_grid.dart';
import 'widgets/artwork_login_message.dart';
import 'widgets/bookmark_edit_sheet.dart';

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
  final _selected = <String>{};
  final _failures = <String>{};
  final _retained = <String, Artwork>{};
  final _failureMessages = <String, String>{};
  late BookmarkVisibility _visibility = widget.initialVisibility;
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  void _back() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/bookmarks/tags?visibility=${_visibility.name}');
    }
  }

  Future<void> _save(String userId, List<Artwork> items) async {
    final name = _name.text.trim();
    if (name.isEmpty || _selected.isEmpty || RegExp(r'\s').hasMatch(name)) {
      setState(
        () => _error = name.isEmpty
            ? '请输入标签名称'
            : _selected.isEmpty
            ? '至少选择一件已收藏作品'
            : '当前收藏接口不能保留标签内空格',
      );
      return;
    }
    final scope = ref.read(artworkAccountScopeProvider);
    final tags = ref.read(
      bookmarkTagsProvider(
        BookmarkTagsQuery(userId: userId, visibility: _visibility),
      ),
    );
    final existing = tags.items.any((tag) => tag.name == name);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(existing ? '已存在同名标签' : '添加收藏标签？'),
        content: Text(
          '将“$name”加入所选 ${_selected.length} 件作品，同名标签会合并。每件作品最多 10 个收藏标签。',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('返回修改'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('确认添加'),
          ),
        ],
      ),
    );
    if (!mounted ||
        confirmed != true ||
        scope != ref.read(artworkAccountScopeProvider)) {
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
      _retained.addAll({
        for (final item in items)
          if (_selected.contains(item.id)) item.id: item,
      });
    });
    final result = await ref
        .read(bookmarkControllerProvider.notifier)
        .addTagToBookmarks(List.of(_selected), name);
    if (!mounted || scope != ref.read(artworkAccountScopeProvider)) return;
    if (result.cancelled) {
      setState(() {
        _saving = false;
        _selected.clear();
        _failures.clear();
        _retained.clear();
        _failureMessages.clear();
        _error = '账号状态已变化，请重新选择作品';
      });
      return;
    }
    setState(() {
      _saving = false;
      _selected.removeAll(result.successfulIds);
      _retained.removeWhere((id, _) => result.successfulIds.contains(id));
      _failures
        ..clear()
        ..addAll(result.failures.keys);
      _failureMessages.clear();
      for (final entry in result.failures.entries) {
        final detail = ref.read(bookmarkProvider(entry.key));
        _failureMessages[entry.key] =
            entry.value.kind == AppFailureKind.invalidData &&
                (detail.tags?.length ?? 0) >= 10
            ? '标签已满 10/10'
            : bookmarkFailureText(entry.value);
      }
      if (_failures.isNotEmpty) {
        _error = '${_failures.length} 件作品未添加，已保留选择。请检查标签数量或重试。';
      }
    });
    if (_failures.isEmpty) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('收藏标签已保存')));
      _back();
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(artworkAccountScopeProvider, (_, _) {
      if (!mounted) return;
      setState(() {
        _selected.clear();
        _failures.clear();
        _retained.clear();
        _failureMessages.clear();
        _saving = false;
        _name.clear();
        _error = null;
      });
    });
    final userId = ref.watch(currentUserIdProvider);
    final appBar = AppBar(
      title: const Text('新增收藏标签'),
      leading: BackButton(onPressed: _saving ? null : _back),
    );
    if (userId == null) {
      return Scaffold(appBar: appBar, body: const ArtworkLoginMessage());
    }
    final query = FeedQuery.bookmarks(userId: userId, visibility: _visibility);
    final scope = ref.watch(artworkAccountScopeProvider);
    final feed = ref.watch(artworkFeedProvider(query));
    final controller = ref.read(artworkFeedProvider(query).notifier);
    ref.watch(
      bookmarkTagsProvider(
        BookmarkTagsQuery(userId: userId, visibility: _visibility),
      ),
    );
    final items = {
      for (final item in feed.items) item.id: item,
      ..._retained,
    }.values.toList();
    return PopScope(
      canPop: !_saving,
      child: Scaffold(
        appBar: appBar,
        bottomNavigationBar: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
            child: FilledButton(
              key: const ValueKey('bookmark-tag-create-save'),
              onPressed: _saving ? null : () => _save(userId, items),
              child: Text(_saving ? '正在保存' : '保存标签 · 已选 ${_selected.length} 项'),
            ),
          ),
        ),
        body: SafeArea(
          top: false,
          child: ArtworkFeedView(
            state: feed,
            onRefresh: controller.refresh,
            onLoadMore: controller.loadMore,
            scrollKey: const PageStorageKey('bookmark-tag-create-scroll'),
            scrollIdentity: (query, controller, scope),
            slivers: [
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      TextField(
                        key: const ValueKey('bookmark-tag-name'),
                        controller: _name,
                        enabled: !_saving,
                        decoration: const InputDecoration(
                          labelText: '标签名称',
                          helperText: '选择已收藏作品，每件作品最多 10 个标签',
                        ),
                      ),
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 8,
                        runSpacing: 4,
                        children: [
                          for (final visibility in BookmarkVisibility.values)
                            ChoiceChip(
                              label: Text(
                                visibility == BookmarkVisibility.public
                                    ? '公开收藏'
                                    : '私密收藏',
                              ),
                              selected: _visibility == visibility,
                              onSelected: _saving
                                  ? null
                                  : (_) => setState(() {
                                      _visibility = visibility;
                                      _selected.clear();
                                      _failures.clear();
                                      _retained.clear();
                                      _failureMessages.clear();
                                    }),
                            ),
                          TextButton(
                            onPressed: _saving
                                ? null
                                : () => setState(
                                    () => _selected.addAll(
                                      items.map((item) => item.id),
                                    ),
                                  ),
                            child: const Text('全选已加载作品'),
                          ),
                        ],
                      ),
                      if (_error != null)
                        Padding(
                          padding: const EdgeInsets.only(top: 12),
                          child: Text(
                            _error!,
                            style: TextStyle(
                              color: Theme.of(context).colorScheme.error,
                            ),
                          ),
                        ),
                      for (final entry in _failureMessages.entries)
                        Padding(
                          padding: const EdgeInsets.only(top: 8),
                          child: Text(
                            '${_retained[entry.key]?.title ?? '作品'} · ${entry.value}',
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              ArtworkFeedSliver(
                state: feed,
                onRefresh: controller.refresh,
                onLoadMore: controller.loadMore,
                emptyTitle: '暂无可选择的收藏作品',
                artworkSliver: ArtworkGrid(
                  artworks: items,
                  selectedIds: _selected,
                  selectionEnabled: !_saving,
                  onSelectionChanged: (id) => setState(() {
                    if (!_selected.add(id)) _selected.remove(id);
                  }),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

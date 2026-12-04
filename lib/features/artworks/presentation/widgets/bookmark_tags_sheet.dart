import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../shared/widgets/page_header.dart';
import '../../../auth/application/auth_providers.dart';
import '../../application/bookmark_tags_controller.dart';
import '../../domain/bookmark_tags_query.dart';
import 'bookmark_edit_sheet.dart';

final class BookmarkTagFilter {
  const BookmarkTagFilter(this.tag);

  final String? tag;
}

class BookmarkTagsSheet extends StatelessWidget {
  const BookmarkTagsSheet({required this.query, this.selectedTag, super.key});

  final BookmarkTagsQuery query;
  final String? selectedTag;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: MediaQuery.sizeOf(context).height * .65,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Text('收藏标签', style: Theme.of(context).textTheme.titleLarge),
          ),
          Expanded(
            child: BookmarkTagsList(
              query: query,
              selectedTag: selectedTag,
              includeAll: true,
              onSelected: (tag) =>
                  Navigator.pop(context, BookmarkTagFilter(tag)),
            ),
          ),
        ],
      ),
    );
  }
}

class BookmarkTagsList extends ConsumerWidget {
  const BookmarkTagsList({
    required this.query,
    required this.onSelected,
    this.selectedTag,
    this.includeAll = false,
    this.showLoadedCount = false,
    super.key,
  });

  final BookmarkTagsQuery query;
  final ValueChanged<String?> onSelected;
  final String? selectedTag;
  final bool includeAll;
  final bool showLoadedCount;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (ref.watch(currentUserIdProvider) != query.userId) {
      return const PageMessage(title: '账号已变化，请重新打开收藏标签');
    }
    final state = ref.watch(bookmarkTagsProvider(query));
    final controller = ref.read(bookmarkTagsProvider(query).notifier);
    return NotificationListener<ScrollNotification>(
      onNotification: (notification) {
        if (notification.depth == 0 &&
            notification is ScrollUpdateNotification &&
            (notification.scrollDelta ?? 0) > 0 &&
            state.canAutoLoadMore &&
            notification.metrics.extentAfter < 200) {
          unawaited(controller.loadMore(automatic: true));
        }
        return false;
      },
      child: RefreshIndicator(
        onRefresh: controller.refresh,
        child: ListView(
          key: PageStorageKey(('bookmark-tags', query, controller)),
          physics: const AlwaysScrollableScrollPhysics(),
          children: [
            if (includeAll)
              ListTile(
                title: const Text('全部标签'),
                selected: selectedTag == null,
                onTap: () => onSelected(null),
              ),
            if (state.isInitialLoading)
              const Padding(
                padding: EdgeInsets.all(32),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (state.initialError != null)
              PageMessage(
                title: '收藏标签加载失败',
                message: bookmarkFailureText(state.initialError),
                action: TextButton(
                  onPressed: controller.refresh,
                  child: const Text('重试标签'),
                ),
              )
            else ...[
              if (state.isRefreshing) const LinearProgressIndicator(),
              if (state.refreshError != null)
                ListTile(
                  title: const Text('标签刷新失败'),
                  trailing: TextButton(
                    onPressed: controller.refresh,
                    child: const Text('重试刷新'),
                  ),
                ),
              if (state.items.isEmpty) const PageMessage(title: '暂无收藏标签'),
              for (final tag in state.items)
                ListTile(
                  key: ValueKey('bookmark-filter-tag-${tag.name}'),
                  title: Text(tag.name),
                  trailing: tag.count == null ? null : Text('${tag.count}'),
                  selected: selectedTag == tag.name,
                  onTap: () => onSelected(tag.name),
                ),
              if (state.isLoadingMore)
                const Padding(
                  padding: EdgeInsets.all(20),
                  child: Center(child: CircularProgressIndicator()),
                )
              else if (state.cursorLoopDetected)
                TextButton(
                  onPressed: controller.refresh,
                  child: const Text('重新刷新标签'),
                )
              else if (state.loadMoreError != null)
                TextButton(
                  onPressed: () => controller.loadMore(),
                  child: const Text('重试更多标签'),
                )
              else if (state.canLoadMore)
                TextButton(
                  onPressed: () => controller.loadMore(),
                  child: Text(state.requiresManualLoad ? '继续加载标签' : '加载更多标签'),
                ),
              if (showLoadedCount)
                Padding(
                  padding: const EdgeInsets.all(20),
                  child: Text(
                    state.nextCursor == null
                        ? '${state.items.length} 个标签'
                        : '已加载 ${state.items.length} 个标签',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ),
            ],
          ],
        ),
      ),
    );
  }
}

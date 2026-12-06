import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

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
            child: Text(
              context.l10n.bookmarkTagsPageTitle,
              style: Theme.of(context).textTheme.titleLarge,
            ),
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
      return PageMessage(title: context.l10n.bookmarkTagsSheetTitle);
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
                title: Text(context.l10n.bookmarkTagsSheetTitle2),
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
                title: context.l10n.bookmarkTagsSheetTitle3,
                message: bookmarkFailureText(state.initialError),
                action: TextButton(
                  onPressed: controller.refresh,
                  child: Text(context.l10n.bookmarkTagsSheetChild),
                ),
              )
            else ...[
              if (state.isRefreshing) const LinearProgressIndicator(),
              if (state.refreshError != null)
                ListTile(
                  title: Text(context.l10n.bookmarkTagsSheetTitle4),
                  trailing: TextButton(
                    onPressed: controller.refresh,
                    child: Text(context.l10n.retryRefresh),
                  ),
                ),
              if (state.items.isEmpty)
                PageMessage(title: context.l10n.bookmarkTagsSheetTitle5),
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
                  child: Text(context.l10n.bookmarkTagsSheetChild2),
                )
              else if (state.loadMoreError != null)
                TextButton(
                  onPressed: () => controller.loadMore(),
                  child: Text(context.l10n.bookmarkTagsSheetChild3),
                )
              else if (state.canLoadMore)
                TextButton(
                  onPressed: () => controller.loadMore(),
                  child: Text(
                    state.requiresManualLoad
                        ? context.l10n.bookmarkTagsSheetChild4
                        : context.l10n.bookmarkTagsSheetChild5,
                  ),
                ),
              if (showLoadedCount)
                Padding(
                  padding: const EdgeInsets.all(20),
                  child: Text(
                    state.nextCursor == null
                        ? context.l10n.bookmarkTagsSheetChild6(
                            (state.items.length).toString(),
                          )
                        : context.l10n.bookmarkTagsSheetChild7(
                            (state.items.length).toString(),
                          ),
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

import 'dart:async';
import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../../../shared/theme/collection_style.dart';
import '../../../../shared/widgets/page_header.dart';
import '../../../../shared/widgets/app_sheet_close_button.dart';
import '../../../../shared/widgets/app_frosted_modal_surface.dart';
import '../../../../shared/widgets/app_glyph.dart';
import '../../domain/bookmark_visibility.dart';
import 'favorites_components.dart';
import '../../../auth/application/auth_providers.dart';
import '../../application/bookmark_tags_controller.dart';
import '../../domain/bookmark_tags_query.dart';
import 'bookmark_edit_sheet.dart';

final class BookmarkTagFilter {
  const BookmarkTagFilter(this.tag) : manage = false;
  const BookmarkTagFilter.manage() : tag = null, manage = true;

  final String? tag;
  final bool manage;
}

class BookmarkTagsSheet extends ConsumerStatefulWidget {
  const BookmarkTagsSheet({
    required this.query,
    this.selectedTag,
    this.allowManage = false,
    super.key,
  });
  final BookmarkTagsQuery query;
  final String? selectedTag;
  final bool allowManage;
  @override
  ConsumerState<BookmarkTagsSheet> createState() => _BookmarkTagsSheetState();
}

class _BookmarkTagsSheetState extends ConsumerState<BookmarkTagsSheet> {
  String _search = '';
  @override
  Widget build(BuildContext context) {
    final s = context.l10n, c = Theme.of(context).colorScheme;
    if (ref.watch(currentUserIdProvider) != widget.query.userId) {
      return PageMessage(
        placement: MessagePlacement.section,
        title: s.bookmarkTagsSheetTitle,
      );
    }
    final state = ref.watch(bookmarkTagsProvider(widget.query));
    final controller = ref.read(bookmarkTagsProvider(widget.query).notifier);
    final search = _search.trim().toLowerCase();
    final scope = widget.query.visibility == BookmarkVisibility.public
        ? s.publicVisibility
        : s.privateVisibility;
    final tags = state.items
        .where((t) => t.name.toLowerCase().contains(search))
        .toList();
    final keyboard = MediaQuery.viewInsetsOf(context).bottom;
    final available =
        (MediaQuery.sizeOf(context).height -
                keyboard -
                MediaQuery.paddingOf(context).top)
            .clamp(120.0, double.infinity);
    Widget row(String? tag, int? count) {
      final selected = widget.selectedTag == tag;
      return Semantics(
        selected: selected,
        child: InkWell(
          key: ValueKey(
            tag == null ? 'favorites-all-tags' : 'bookmark-filter-tag-$tag',
          ),
          onTap: () => Navigator.pop(context, BookmarkTagFilter(tag)),
          child: Container(
            constraints: const BoxConstraints(minHeight: 48),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    tag ?? s.bookmarkTagsSheetTitle2,
                    style: favoritesText(context, 11),
                  ),
                ),
                if (count != null) ...[
                  const SizedBox(width: 12),
                  Text(
                    '$count',
                    style: favoritesText(context, 9, secondary: true),
                  ),
                ],
                if (selected) ...[
                  const SizedBox(width: 8),
                  AppGlyphIcon(AppGlyph.check, size: 14, color: c.primary),
                ],
              ],
            ),
          ),
        ),
      );
    }

    return Padding(
      padding: EdgeInsets.only(bottom: keyboard),
      child: SizedBox(
        height: math.min(available, 534.0),
        child: AppFrostedModalSurface(
          key: const ValueKey('favorites-tags-sheet'),
          sheet: true,
          elevatedFrost: true,
          child: Column(
            children: [
              SizedBox(
                height: 22,
                child: Center(
                  child: Container(
                    width: 36,
                    height: 4,
                    decoration: BoxDecoration(
                      color: c.outlineVariant,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
              ),
              Expanded(
                child: NotificationListener<ScrollNotification>(
                  onNotification: (n) {
                    if (search.isEmpty &&
                        n.depth == 0 &&
                        n is ScrollUpdateNotification &&
                        (n.scrollDelta ?? 0) > 0 &&
                        n.metrics.extentAfter < 120 &&
                        state.canAutoLoadMore) {
                      unawaited(controller.loadMore(automatic: true));
                    }
                    return false;
                  },
                  child: RefreshIndicator(
                    onRefresh: controller.refresh,
                    child: SingleChildScrollView(
                      key: const ValueKey('favorites-tags-scroll'),
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: EdgeInsets.fromLTRB(
                        20,
                        0,
                        20,
                        keyboard > 0
                            ? 16
                            : math.max(
                                16,
                                MediaQuery.viewPaddingOf(context).bottom,
                              ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  s.bookmarkTagsPageTitle,
                                  style: favoritesText(
                                    context,
                                    24,
                                    weight: FontWeight.w400,
                                  ),
                                ),
                              ),
                              AppSheetCloseButton(
                                buttonKey: const ValueKey(
                                  'favorites-tags-close',
                                ),
                                tooltip: s.close,
                                elevatedFrost: true,
                                onPressed: () => Navigator.pop(context),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Text(
                            state.hasLoaded
                                ? s.favoritesTagsScope(
                                    scope,
                                    state.items.length.toString(),
                                  )
                                : '$scope · ${s.tagsCountUnknown}',
                            style: favoritesText(context, 9, secondary: true),
                          ),
                          const SizedBox(height: 8),
                          TextField(
                            key: const ValueKey('favorites-tags-search'),
                            style: favoritesText(context, 10),
                            onChanged: (value) =>
                                setState(() => _search = value),
                            decoration:
                                CollectionStyle.field(
                                  context,
                                  s.favoritesSearchLoadedTags,
                                  search: true,
                                  inset: true,
                                ).copyWith(
                                  prefixIconConstraints: const BoxConstraints(
                                    minWidth: 32,
                                  ),
                                  prefixIcon: Center(
                                    widthFactor: 1,
                                    heightFactor: 1,
                                    child: AppGlyphIcon(
                                      AppGlyph.search,
                                      size: 13,
                                      color: c.onSurfaceVariant,
                                    ),
                                  ),
                                ),
                          ),
                          const SizedBox(height: 8),
                          Container(
                            key: const ValueKey('favorites-tags-list'),
                            decoration: BoxDecoration(
                              color: CollectionStyle.panel(context),
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: Column(
                              children: [
                                row(null, null),
                                if (state.isInitialLoading)
                                  const Padding(
                                    padding: EdgeInsets.all(20),
                                    child: CircularProgressIndicator(),
                                  )
                                else if (state.initialError != null)
                                  PageMessage(
                                    placement: MessagePlacement.section,
                                    title: s.bookmarkTagsSheetTitle3,
                                    message: bookmarkFailureText(
                                      state.initialError,
                                    ),
                                    action: TextButton(
                                      key: const ValueKey(
                                        'favorites-tags-refresh',
                                      ),
                                      onPressed: controller.refresh,
                                      child: Text(s.retry),
                                    ),
                                  )
                                else ...[
                                  if (state.isRefreshing)
                                    const LinearProgressIndicator(),
                                  if (state.refreshError != null)
                                    TextButton(
                                      key: const ValueKey(
                                        'favorites-tags-refresh',
                                      ),
                                      onPressed: controller.refresh,
                                      child: Text(s.retryRefresh),
                                    ),
                                  if (tags.isEmpty &&
                                      !state.isLoadingMore &&
                                      !state.isRefreshing &&
                                      state.refreshError == null &&
                                      state.loadMoreError == null &&
                                      !state.cursorLoopDetected)
                                    Padding(
                                      padding: const EdgeInsets.all(16),
                                      child: Text(
                                        search.isNotEmpty
                                            ? s.favoritesNoLoadedTagMatch
                                            : state.canLoadMore
                                            ? s.favoritesMoreTagsHint
                                            : s.bookmarkTagsSheetTitle5,
                                        textAlign: TextAlign.center,
                                        style: favoritesText(
                                          context,
                                          12,
                                          secondary: true,
                                        ),
                                      ),
                                    ),
                                  for (final tag in tags)
                                    row(tag.name, tag.count),
                                  if (state.isLoadingMore)
                                    const Padding(
                                      padding: EdgeInsets.all(16),
                                      child: CircularProgressIndicator(),
                                    )
                                  else if (state.cursorLoopDetected &&
                                      !state.isRefreshing &&
                                      state.refreshError == null)
                                    TextButton(
                                      onPressed: controller.refresh,
                                      child: Text(s.bookmarkTagsSheetChild2),
                                    )
                                  else if (state.canLoadMore)
                                    TextButton(
                                      key: const ValueKey(
                                        'favorites-tags-load-more',
                                      ),
                                      onPressed: () => controller.loadMore(),
                                      child: Text(
                                        state.loadMoreError != null
                                            ? s.bookmarkTagsSheetChild3
                                            : s.bookmarkTagsSheetChild5,
                                        style: const TextStyle(fontSize: 10),
                                      ),
                                    ),
                                ],
                              ],
                            ),
                          ),
                          if (widget.allowManage)
                            TextButton(
                              key: const ValueKey('favorites-manage-tags'),
                              onPressed: () => Navigator.pop(
                                context,
                                const BookmarkTagFilter.manage(),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    s.bookmarksPageChild6,
                                    style: const TextStyle(fontSize: 10),
                                  ),
                                  const SizedBox(width: 4),
                                  const AppGlyphIcon(
                                    AppGlyph.chevronRight,
                                    size: 11,
                                  ),
                                ],
                              ),
                            ),
                          Text(
                            s.favoritesTagsSource,
                            style: favoritesText(context, 9, secondary: true),
                          ),
                        ],
                      ),
                    ),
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
      return PageMessage(
        placement: MessagePlacement.section,
        title: context.l10n.bookmarkTagsSheetTitle,
      );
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
                placement: MessagePlacement.section,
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
              if (state.items.isEmpty &&
                  !state.isLoadingMore &&
                  !state.isRefreshing &&
                  state.refreshError == null &&
                  state.loadMoreError == null &&
                  !state.cursorLoopDetected)
                PageMessage(
                  placement: MessagePlacement.section,
                  glyph: AppGlyph.tag,
                  title: state.canLoadMore
                      ? context.l10n.favoritesMoreTagsHint
                      : context.l10n.bookmarkTagsSheetTitle5,
                ),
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
              else if (state.cursorLoopDetected &&
                  !state.isRefreshing &&
                  state.refreshError == null)
                TextButton(
                  onPressed: controller.refresh,
                  child: Text(context.l10n.bookmarkTagsSheetChild2),
                )
              else if (state.loadMoreError != null && state.canLoadMore)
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

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../../shared/widgets/app_frosted_modal_surface.dart';
import '../../../shared/widgets/app_glyph.dart';
import '../../../shared/widgets/app_image.dart';
import '../../artworks/application/artwork_account_scope.dart';
import '../../artworks/domain/feed_query.dart';
import '../../novels/application/novel_providers.dart';
import '../../novels/domain/novel.dart';
import '../../novels/presentation/novel_browse_page.dart';
import '../../novels/presentation/novel_widgets.dart';
import 'search_empty_state.dart';
import 'search_result_chrome.dart';

class SearchNovelResults extends StatelessWidget {
  const SearchNovelResults({
    required this.query,
    required this.onSort,
    required this.onEditWord,
    required this.onReset,
    super.key,
  });
  final NovelQuery query;
  final ValueChanged<SearchSort> onSort;
  final VoidCallback onEditWord, onReset;
  @override
  Widget build(BuildContext context) => NovelFeedList(
    query: query,
    header: SearchResultMeta(
      label: context.l10n.searchNovelResultsFor(query.word),
      action: SearchSortButton(
        value: query.oldestFirst
            ? SearchSort.dateAscending
            : SearchSort.dateDescending,
        onChanged: onSort,
        novel: true,
      ),
    ),
    emptyBuilder: (hasMore) => SearchEmptyState(
      title: context.l10n.searchNoNovels,
      onEditWord: onEditWord,
      onReset:
          query.oldestFirst ||
              query.target != NovelSearchTarget.partialMatchForTags
          ? onReset
          : null,
      partial: hasMore,
    ),
    itemBuilder: (_, novel) => SearchNovelRow(novel: novel),
  );
}

class SearchNovelRow extends ConsumerWidget {
  const SearchNovelRow({required this.novel, super.key});
  final Novel novel;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n, colors = Theme.of(context).colorScheme;
    final gate = ref.watch(novelGateProvider(novel));
    final provider = novelActionProvider((
      kind: NovelActionKind.bookmark,
      id: novel.id,
    ));
    final action = ref.watch(provider);
    final saved = action.value ?? novel.isBookmarked;
    final large = MediaQuery.textScalerOf(context).scale(13) > 19;
    Widget detail() => InkWell(
      key: ValueKey('novel-${novel.id}'),
      onTap: () => context.push('/novels/${Uri.encodeComponent(novel.id)}'),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: SizedBox(
              key: ValueKey('search-novel-cover-${novel.id}'),
              width: 56,
              height: 76,
              child: gate == null && novel.cover != null
                  ? AppImage(uri: novel.cover)
                  : const Icon(Icons.menu_book_outlined),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  gate == null ? novel.title : l.novelWidgetsTitle,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 13,
                    height: 19 / 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  gate == null
                      ? (novel.author.name.isEmpty
                            ? l.unknownArtist
                            : novel.author.name)
                      : l.novelWidgetsSubtitle2,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 10,
                    height: 1.4,
                    color: colors.onSurfaceVariant,
                  ),
                ),
                if (gate == null) ...[
                  if (novel.tags.isNotEmpty) ...[
                    const SizedBox(height: 3),
                    Wrap(
                      spacing: 5,
                      runSpacing: 3,
                      children: [
                        for (final tag in novel.tags.take(2))
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: colors.surfaceContainerLow,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              tag,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 9,
                                height: 14 / 9,
                                color: colors.onSurfaceVariant,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ],
                  const SizedBox(height: 3),
                  Text(
                    novel.textLength == null
                        ? l.novelDetailPageChildren
                        : l.novelDetailPageChildren2(
                            novel.textLength.toString(),
                          ),
                    style: TextStyle(
                      fontSize: 9,
                      height: 13 / 9,
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
    final bookmark = gate != null
        ? const SizedBox.shrink()
        : SizedBox(
            width: large ? null : 48,
            child: Tooltip(
              message: action.uncertain || action.failure != null
                  ? l.novelDetailPageChild3
                  : saved == true
                  ? l.removeBookmark
                  : l.bookmark,
              child: Semantics(
                button: true,
                toggled: saved == true,
                child: InkWell(
                  key: ValueKey('search-novel-bookmark-${novel.id}'),
                  onTap: action.busy
                      ? null
                      : () async {
                          if (action.uncertain || action.failure != null) {
                            await ref.read(provider.notifier).verify();
                          } else {
                            await toggleNovelBookmark(context, ref, novel);
                          }
                        },
                  onLongPress: action.busy || action.uncertain
                      ? null
                      : () => editNovelBookmark(context, ref, novel),
                  child: Container(
                    constraints: const BoxConstraints(
                      minWidth: 48,
                      minHeight: 48,
                    ),
                    alignment: Alignment.center,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (action.busy)
                          const SizedBox.square(
                            dimension: 14,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        else
                          AppGlyphIcon(
                            action.uncertain || action.failure != null
                                ? AppGlyph.refresh
                                : saved == true
                                ? AppGlyph.heartFilled
                                : AppGlyph.heartOutline,
                            size: 14,
                            color: saved == true
                                ? colors.primary
                                : colors.onSurfaceVariant,
                          ),
                        if (novel.bookmarkCount != null) ...[
                          const SizedBox(height: 3),
                          Text(
                            novel.bookmarkCount.toString(),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 10,
                              color: colors.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ),
          );
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        children: [
          Container(
            key: ValueKey('search-novel-row-${novel.id}'),
            constraints: const BoxConstraints(minHeight: 96),
            padding: const EdgeInsets.symmetric(vertical: 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (large) ...[
                  detail(),
                  Align(alignment: Alignment.centerRight, child: bookmark),
                ] else
                  Row(
                    children: [
                      Expanded(child: detail()),
                      const SizedBox(width: 4),
                      bookmark,
                    ],
                  ),
                if (action.failure != null && gate == null)
                  Text(
                    novelFailureLabel(action.failure),
                    style: TextStyle(fontSize: 10, color: colors.error),
                  ),
              ],
            ),
          ),
          const Divider(height: 1, thickness: 1),
        ],
      ),
    );
  }
}

class SearchNovelTargetSheet extends ConsumerWidget {
  const SearchNovelTargetSheet({required this.target, super.key});
  final NovelSearchTarget target;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    void close() => WidgetsBinding.instance.addPostFrameCallback((_) {
      if (context.mounted && ModalRoute.of(context)?.isCurrent == true) {
        Navigator.pop(context);
      }
    });
    ref.listen(artworkAccountScopeProvider, (_, _) => close());
    ref.listen(novelRepositoryProvider, (_, _) => close());
    final l = context.l10n;
    return AppFrostedModalSurface(
      sheet: true,
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          key: const ValueKey('search-novel-target-sheet'),
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                l.novelBrowsePageLabelText,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
              ),
              for (final entry in NovelSearchTarget.values)
                ListTile(
                  key: ValueKey('search-novel-target-${entry.name}'),
                  selected: entry == target,
                  title: Text(switch (entry) {
                    NovelSearchTarget.partialMatchForTags =>
                      l.novelBrowsePageChild,
                    NovelSearchTarget.exactMatchForTags =>
                      l.novelBrowsePageChild2,
                    NovelSearchTarget.text => l.novelBrowsePageChild3,
                    NovelSearchTarget.keyword => l.novelBrowsePageChild4,
                  }),
                  trailing: entry == target
                      ? const AppGlyphIcon(AppGlyph.check)
                      : null,
                  onTap: () => Navigator.pop(context, entry),
                ),
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: Text(l.cancel),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

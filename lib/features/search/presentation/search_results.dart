import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../application/demo_search_order.dart';
import '../../artists/application/artist_list_controller.dart';
import '../../artists/domain/artist_query.dart';
import '../../artists/presentation/artist_avatar.dart';
import '../../artworks/application/artwork_account_scope.dart';
import '../../artworks/application/artwork_feed_controller.dart';
import '../../artworks/domain/feed_query.dart';
import '../../artworks/presentation/widgets/artwork_feed_view.dart';
import '../../artworks/presentation/widgets/artwork_grid.dart';
import '../../content_control/application/content_control_providers.dart';
import '../application/search_filters.dart';
import 'search_empty_state.dart';
import 'search_result_chrome.dart';

class SearchResults extends ConsumerWidget {
  const SearchResults({
    required this.query,
    required this.scope,
    required this.filters,
    required this.manga,
    required this.onTag,
    required this.onArtists,
    required this.onFilter,
    required this.onSort,
    required this.onReset,
    required this.onEditWord,
    super.key,
  });
  final SearchFeedQuery query;
  final ArtworkAccountScope scope;
  final SearchFilters filters;
  final bool manga;
  final ValueChanged<String> onTag;
  final VoidCallback onArtists, onFilter;
  final ValueChanged<SearchSort> onSort;
  final VoidCallback onReset, onEditWord;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final source = ref.watch(artworkFeedProvider(query));
    final state = projectSearchFeed(source, filters, manga: manga);
    final order = ref.watch(demoSearchOrderProvider(query));
    final controller = ref.read(artworkFeedProvider(query).notifier);
    final artists = ref.watch(
      artistListProvider(ArtistQuery.search(query.word)),
    );
    final tags = <String>{
      for (final artwork in state.items.where(
        (a) => ref.watch(artworkContentGateProvider(a)) == null,
      ))
        for (final tag in artwork.tags) tag.name,
    }.take(6).toList();
    final l = context.l10n, colors = Theme.of(context).colorScheme;
    return ArtworkFeedView(
      state: state,
      onRefresh: controller.refresh,
      onLoadMore: controller.loadMore,
      scrollKey: const PageStorageKey('search-scroll'),
      scrollIdentity: (
        query,
        controller,
        scope,
        manga,
        filters.ai,
        filters.minBookmarks,
        filters.maxBookmarks,
        order,
      ),
      slivers: [
        SliverToBoxAdapter(
          child: SearchResultMeta(
            label:
                state.hasLoaded &&
                    state.items.isEmpty &&
                    state.initialError == null
                ? (state.nextCursor != null || state.snapshotSavedAt != null
                      ? l.searchLoadedEmpty
                      : l.searchNoResults)
                : l.searchResultsFor(query.word),
            action:
                state.hasLoaded &&
                    state.items.isEmpty &&
                    filters.activeCount > 0
                ? TextButton(
                    onPressed: onFilter,
                    child: Text(
                      l.searchFilterCount(filters.activeCount.toString()),
                      style: const TextStyle(fontSize: 10),
                    ),
                  )
                : SearchSortButton(
                    query: query,
                    value: filters.sort,
                    onChanged: onSort,
                  ),
          ),
        ),
        if (tags.isNotEmpty)
          SliverToBoxAdapter(
            child: SingleChildScrollView(
              key: const ValueKey('search-related-tags'),
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  for (final tag in tags)
                    Padding(
                      padding: const EdgeInsets.only(right: 6),
                      child: InkWell(
                        key: ValueKey('search-result-tag-$tag'),
                        onTap: () => onTag(tag),
                        borderRadius: BorderRadius.circular(20),
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(
                            minWidth: 48,
                            minHeight: 48,
                          ),
                          child: Center(
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                color: colors.surfaceContainerLow,
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 4,
                                ),
                                child: Text(
                                  '#$tag',
                                  style: TextStyle(
                                    fontSize: 10,
                                    height: 1.4,
                                    color: colors.onSurfaceVariant,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        if (state.items.isNotEmpty)
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          l.searchMatchingArtists,
                          style: TextStyle(
                            fontSize: 10,
                            color: colors.onSurfaceVariant,
                          ),
                        ),
                      ),
                      TextButton(
                        key: const ValueKey('search-all-artists'),
                        onPressed: onArtists,
                        child: Text(
                          l.searchAllArtists,
                          style: const TextStyle(fontSize: 10),
                        ),
                      ),
                    ],
                  ),
                  if (artists.isInitialLoading) const LinearProgressIndicator(),
                  if (artists.initialError != null)
                    Align(
                      alignment: Alignment.centerLeft,
                      child: TextButton(
                        onPressed: ref
                            .read(
                              artistListProvider(ArtistQuery.search(query.word))
                                  .notifier,
                            )
                            .refresh,
                        child: Text(l.retry),
                      ),
                    ),
                  if (artists.items.isNotEmpty)
                    SizedBox(
                      key: const ValueKey('search-related-artists'),
                      height:
                          (MediaQuery.textScalerOf(context).scale(11) * 2 + 30)
                              .clamp(52.0, double.infinity),
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        itemCount: artists.items.take(3).length,
                        separatorBuilder: (_, _) => const SizedBox(width: 10),
                        itemBuilder: (context, index) {
                          final item = artists.items[index], a = item.artist;
                          return InkWell(
                            key: ValueKey('search-related-artist-${a.id}'),
                            onTap: a.id == null || a.id!.isEmpty
                                ? null
                                : () => context.push(
                                    '/artists/${Uri.encodeComponent(a.id!)}',
                                  ),
                            child: Container(
                              width:
                                  (MediaQuery.textScalerOf(context).scale(11) *
                                              7 +
                                          33)
                                      .clamp(110.0, double.infinity),
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: colors.surfaceContainerLow,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Row(
                                children: [
                                  ArtistAvatar(artist: a, size: 30),
                                  const SizedBox(width: 6),
                                  Expanded(
                                    child: Text(
                                      a.name.isEmpty ? l.unknownArtist : a.name,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(fontSize: 11),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  const SizedBox(height: 6),
                  if (manga ||
                      filters.ai != SearchAi.all ||
                      filters.minBookmarks != null ||
                      filters.maxBookmarks != null)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Text(
                        l.searchLocalNotice,
                        style: TextStyle(
                          fontSize: 10,
                          height: 1.5,
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ArtworkFeedSliver(
          state: state,
          onRefresh: controller.refresh,
          onLoadMore: controller.loadMore,
          emptyTitle: l.searchPageEmptyTitle,
          emptyMessage: l.searchPageEmptyMessage,
          emptyWidget: SearchEmptyState(
            title: l.searchNoArtworks,
            partial: state.nextCursor != null || state.snapshotSavedAt != null,
            snapshot: state.snapshotSavedAt != null,
            onEditWord: onEditWord,
            onReset: filters.activeCount > 0 ? onReset : null,
            onTag: onTag,
          ),
          artworkSliver: ArtworkGrid(
            artworks: orderSamples(
              state.items,
              order,
              (item) => item.bookmarkCount,
            ),
            cardBuilder: (art) => ArtworkCard(artwork: art, showAiBadge: true),
          ),
        ),
        const SliverToBoxAdapter(child: SizedBox(height: 24)),
      ],
    );
  }
}

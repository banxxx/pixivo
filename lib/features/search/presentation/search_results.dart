import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../../shared/widgets/app_chip_label.dart';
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
import '../../../shared/widgets/page_header.dart';
import 'search_empty_state.dart';
import 'search_failure.dart';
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
    final error =
        state.initialError ?? state.refreshError ?? state.loadMoreError;
    final noMatches =
        state.hasLoaded &&
        state.items.isEmpty &&
        error == null &&
        !state.isRefreshing &&
        !state.isLoadingMore;
    Future<void> refresh() async {
      if (!searchRetryBlocked(ref, error)) await controller.refresh();
    }

    Future<void> loadMore({bool automatic = false}) async {
      if (!searchRetryBlocked(ref, error)) {
        await controller.loadMore(automatic: automatic);
      }
    }

    return ArtworkFeedView(
      state: state,
      onRefresh: refresh,
      onLoadMore: loadMore,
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
            label: noMatches
                ? (state.nextCursor != null || state.snapshotSavedAt != null
                      ? l.searchLoadedEmpty
                      : l.searchNoResults)
                : l.searchResultsFor(query.word),
            action:
                state.hasLoaded &&
                    state.items.isEmpty &&
                    filters.activeCount > 0
                ? TextButton(
                    style: TextButton.styleFrom(
                      alignment: Alignment.centerRight,
                      padding: EdgeInsets.zero,
                      minimumSize: const Size(48, 48),
                    ),
                    onPressed: onFilter,
                    child: Text(
                      l.searchFilterCount(filters.activeCount.toString()),
                      style: const TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w400,
                      ),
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
            child: Align(
              alignment: Alignment.centerLeft,
              heightFactor: MediaQuery.textScalerOf(context).scale(10) <= 14
                  ? 36 / 48
                  : 1,
              child: SingleChildScrollView(
                key: const ValueKey('search-related-tags'),
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Row(
                  children: [
                    for (final tag in tags)
                      Semantics(
                        selected: tag == query.word,
                        button: true,
                        child: InkWell(
                          key: ValueKey('search-result-tag-$tag'),
                          onTap: () => onTag(tag),
                          borderRadius: BorderRadius.circular(20),
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(
                              minWidth: 48,
                              minHeight: 48,
                            ),
                            child: Padding(
                              padding: const EdgeInsetsDirectional.only(end: 6),
                              child: Center(
                                child: AppChipLabel(
                                  selected: tag == query.word,
                                  horizontalPadding: 10,
                                  child: Text(
                                    '#$tag',
                                    style: TextStyle(
                                      fontSize: 10,
                                      height: 1.4,
                                      fontWeight: tag == query.word
                                          ? FontWeight.w600
                                          : FontWeight.w400,
                                      color: tag == query.word
                                          ? colors.primary
                                          : colors.onSurfaceVariant,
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
          ),
        if (state.items.isNotEmpty)
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.only(bottom: 6),
                          child: Text(
                            l.searchRelatedArtists,
                            style: TextStyle(
                              fontSize: 10,
                              height: 1.4,
                              color: colors.onSurfaceVariant,
                            ),
                          ),
                        ),
                      ),
                      Align(
                        heightFactor:
                            MediaQuery.textScalerOf(context).scale(10) <= 14
                            ? 20 / 48
                            : 1,
                        child: TextButton(
                          key: const ValueKey('search-all-artists'),
                          style: TextButton.styleFrom(
                            padding: const EdgeInsets.only(bottom: 6),
                            alignment: Alignment.centerRight,
                            foregroundColor: colors.primary,
                          ),
                          onPressed: onArtists,
                          child: Text(
                            l.searchAllArtists,
                            style: const TextStyle(
                              fontSize: 9,
                              height: 13 / 9,
                              fontWeight: FontWeight.w400,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  if (artists.isInitialLoading) const LinearProgressIndicator(),
                  if (artists.initialError case final problem?)
                    SearchFailure(
                      error: problem,
                      title: l.artistLoadFailed,
                      loginTitle: l.artistFailureMessageTitle,
                      placement: MessagePlacement.footer,
                      onRetry: ref
                          .read(
                            artistListProvider(ArtistQuery.search(query.word))
                                .notifier,
                          )
                          .refresh,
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
                                  const SizedBox(width: 7),
                                  Expanded(
                                    child: Text(
                                      a.name.isEmpty ? l.unknownArtist : a.name,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontSize: 10,
                                        height: 1.4,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  const SizedBox(height: 4),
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
          onRefresh: refresh,
          onLoadMore: loadMore,
          failureBuilder: (error, placement, title, retry, onRetry) =>
              SearchFailure(
                error: error,
                placement: placement,
                title: title,
                retryLabel: retry,
                onRetry: onRetry,
                loginTitle: l.artworkLoginMessageChildren2,
              ),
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
            cardBuilder: (art) => ArtworkCard(
              artwork: art,
              bottomSpacing: 0,
              showAiBadge: true,
              showBlockedBadge: true,
            ),
          ),
        ),
        const SliverToBoxAdapter(child: SizedBox(height: 24)),
      ],
    );
  }
}

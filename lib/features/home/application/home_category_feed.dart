import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../artworks/application/artwork_feed_state.dart';
import '../../artworks/application/visible_artwork_feed_provider.dart';
import '../../artworks/domain/artwork.dart';
import '../../artworks/domain/feed_query.dart';
import '../../settings/domain/interaction_preferences.dart';

FeedQuery homeFeedQuery(StartupDestination category) => FeedQuery.recommended(
  contentType: category == StartupDestination.manga
      ? ArtworkContentType.manga
      : ArtworkContentType.illustration,
);

final homeCategoryFeedProvider = Provider.autoDispose
    .family<ArtworkFeedState, StartupDestination>((ref, category) {
      final feed = ref.watch(
        visibleArtworkFeedProvider(homeFeedQuery(category)),
      );
      if (category != StartupDestination.animation &&
          category != StartupDestination.illustration) {
        return feed;
      }
      final kind = category == StartupDestination.animation
          ? ArtworkKind.ugoira
          : ArtworkKind.illustration;
      final items = feed.items
          .where((v) => v.kind == kind)
          .toList(growable: false);
      // The API's illustration stream includes animation. Filter locally while
      // retaining its cursor and explicit load-more when a page has no matches.
      return ArtworkFeedState(
        items: items,
        nextCursor: feed.nextCursor,
        hasLoaded: feed.hasLoaded,
        isInitialLoading: feed.isInitialLoading,
        isRefreshing: feed.isRefreshing,
        isLoadingMore: feed.isLoadingMore,
        initialError: feed.initialError,
        refreshError: feed.refreshError,
        loadMoreError: feed.loadMoreError,
        requiresManualLoad:
            feed.requiresManualLoad ||
            (items.isEmpty && feed.nextCursor != null),
        cursorLoopDetected: feed.cursorLoopDetected,
        snapshotSavedAt: feed.snapshotSavedAt,
      );
    });

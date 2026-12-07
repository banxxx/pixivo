import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../artworks/application/artwork_feed_controller.dart';
import '../../artworks/application/artwork_feed_state.dart';
import '../../artworks/domain/feed_query.dart';

/// A local view of the already permitted following feed. Never relaxes content
/// controls and never treats a filtered empty page as the end of pagination.
final discoveryFollowingProvider = Provider.autoDispose
    .family<ArtworkFeedState, bool>((ref, restrictedOnly) {
      final feed = ref.watch(artworkFeedProvider(const FeedQuery.following()));
      if (!restrictedOnly) return feed;
      final items = feed.items
          .where((a) => (a.ageRestriction ?? 0) > 0)
          .toList();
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
        cursorLoopDetected: feed.cursorLoopDetected,
        snapshotSavedAt: feed.snapshotSavedAt,
        requiresManualLoad:
            feed.requiresManualLoad ||
            (items.isEmpty && feed.nextCursor != null),
      );
    });

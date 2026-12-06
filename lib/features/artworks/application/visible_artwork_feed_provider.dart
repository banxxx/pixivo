import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../content_control/application/content_control_providers.dart';
import '../domain/feed_query.dart';
import 'artwork_feed_controller.dart';
import 'artwork_feed_state.dart';
import 'bookmark_controller.dart';

/// Derive visibility without discarding loaded pages or resetting scroll state.
/// A pending bookmark stays visible until its write has been confirmed.
final visibleArtworkFeedProvider = Provider.autoDispose
    .family<ArtworkFeedState, FeedQuery>((ref, query) {
      final feed = ref.watch(artworkFeedProvider(query));
      if (query is! RecommendedFeedQuery ||
          !ref.watch(
            contentControlsProvider.select(
              (state) => state.value.hideBookmarked,
            ),
          )) {
        return feed;
      }
      final bookmarks = ref.watch(bookmarkControllerProvider);
      final visible = feed.items
          .where((item) {
            final state = bookmarks[item.id];
            final confirmed = state?.hasSnapshot == true
                ? state!.confirmedBookmarked
                : item.isBookmarked;
            return confirmed != true;
          })
          .toList(growable: false);
      return ArtworkFeedState(
        items: visible,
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
            (visible.isEmpty && feed.nextCursor != null),
        cursorLoopDetected: feed.cursorLoopDetected,
        snapshotSavedAt: feed.snapshotSavedAt,
      );
    });

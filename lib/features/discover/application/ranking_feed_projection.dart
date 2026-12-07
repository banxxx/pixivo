import '../../artworks/application/artwork_feed_state.dart';

/// Local visibility only. It cannot reveal content removed by shared policy.
/// Preserve errors, snapshot age and the original cursor, including empty pages.
ArtworkFeedState rankingVisibleFeed(
  ArtworkFeedState source, {
  required bool showAi,
}) {
  if (showAi) return source;
  final items = source.items.where((item) => !item.isAiGenerated).toList();
  return ArtworkFeedState(
    items: items,
    nextCursor: source.nextCursor,
    hasLoaded: source.hasLoaded,
    isInitialLoading: source.isInitialLoading,
    isRefreshing: source.isRefreshing,
    isLoadingMore: source.isLoadingMore,
    initialError: source.initialError,
    refreshError: source.refreshError,
    loadMoreError: source.loadMoreError,
    cursorLoopDetected: source.cursorLoopDetected,
    snapshotSavedAt: source.snapshotSavedAt,
    requiresManualLoad:
        source.requiresManualLoad ||
        (items.isEmpty && source.nextCursor != null),
  );
}

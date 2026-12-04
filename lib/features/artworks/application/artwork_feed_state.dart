import '../../../core/errors/app_failure.dart';
import '../../../core/pagination/page_cursor.dart';
import '../domain/artwork.dart';

final class ArtworkFeedState {
  ArtworkFeedState({
    List<Artwork> items = const [],
    this.nextCursor,
    this.hasLoaded = false,
    this.isInitialLoading = false,
    this.isRefreshing = false,
    this.isLoadingMore = false,
    this.initialError,
    this.refreshError,
    this.loadMoreError,
    this.requiresManualLoad = false,
    this.cursorLoopDetected = false,
  }) : items = List.unmodifiable(items);

  final List<Artwork> items;
  final PageCursor? nextCursor;
  final bool hasLoaded;
  final bool isInitialLoading;
  final bool isRefreshing;
  final bool isLoadingMore;
  final AppFailure? initialError;
  final AppFailure? refreshError;
  final AppFailure? loadMoreError;
  final bool requiresManualLoad;
  final bool cursorLoopDetected;

  bool get canLoadMore =>
      hasLoaded &&
      nextCursor != null &&
      !cursorLoopDetected &&
      !isInitialLoading &&
      !isRefreshing &&
      !isLoadingMore;

  bool get canAutoLoadMore =>
      canLoadMore &&
      !requiresManualLoad &&
      loadMoreError == null &&
      refreshError == null;
}

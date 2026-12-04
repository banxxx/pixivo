import '../errors/app_failure.dart';
import 'page_cursor.dart';

final class PageListState<T> {
  PageListState({
    List<T> items = const [],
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
    this.snapshotSavedAt,
  }) : items = List.unmodifiable(items);

  final List<T> items;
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
  final DateTime? snapshotSavedAt;

  bool get canLoadMore =>
      hasLoaded &&
      snapshotSavedAt == null &&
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

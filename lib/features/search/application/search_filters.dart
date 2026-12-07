import '../../artworks/domain/feed_query.dart';
import '../../artworks/application/artwork_feed_state.dart';
import '../../artworks/domain/artwork.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';

enum SearchAi { all, nonAi, generated }

enum SearchPeriod { all, day, week, month, custom }

final searchClockProvider = Provider<DateTime Function()>(
  (ref) => DateTime.now,
);
DateTime searchCalendarToday(DateTime now) {
  final japan = now.toUtc().add(const Duration(hours: 9));
  return DateTime.utc(japan.year, japan.month, japan.day);
}

String searchDateText(DateTime date) =>
    '${date.year.toString().padLeft(4, '0')}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
DateTime? parseSearchDate(String text) {
  if (!RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(text)) return null;
  final date = DateTime.tryParse('${text}T00:00:00Z');
  return date != null && date.year > 0 && searchDateText(date) == text
      ? date
      : null;
}

(String?, String?) searchPeriodDates(SearchPeriod period, DateTime today) {
  if (period == SearchPeriod.all || period == SearchPeriod.custom) {
    return (null, null);
  }
  final days = switch (period) {
    SearchPeriod.day => 1,
    SearchPeriod.week => 7,
    _ => 30,
  };
  return (
    searchDateText(today.subtract(Duration(days: days - 1))),
    searchDateText(today),
  );
}

class SearchFilters {
  const SearchFilters({
    this.target = SearchTarget.partialMatchForTags,
    this.sort = SearchSort.dateDescending,
    this.startDate,
    this.endDate,
    this.ai = SearchAi.all,
    this.minBookmarks,
    this.maxBookmarks,
  });

  final SearchTarget target;
  final SearchSort sort;
  final String? startDate;
  final String? endDate;
  final SearchAi ai;
  final int? minBookmarks, maxBookmarks;

  SearchFeedQuery queryFor(String word) => SearchFeedQuery(
    word: word,
    target: target,
    sort: sort,
    startDate: startDate,
    endDate: endDate,
    showAi: switch (ai) {
      SearchAi.all => null,
      SearchAi.nonAi => false,
      SearchAi.generated => true,
    },
  );

  bool get hasDateRange => startDate != null || endDate != null;

  int get activeCount =>
      (target != SearchTarget.partialMatchForTags ? 1 : 0) +
      (sort != SearchSort.dateDescending ? 1 : 0) +
      (hasDateRange ? 1 : 0) +
      (ai != SearchAi.all ? 1 : 0) +
      (minBookmarks != null || maxBookmarks != null ? 1 : 0);

  SearchFilters withSort(SearchSort value) => SearchFilters(
    target: target,
    sort: value,
    startDate: startDate,
    endDate: endDate,
    ai: ai,
    minBookmarks: minBookmarks,
    maxBookmarks: maxBookmarks,
  );
}

/// Local projection preserves the source cursor and already applied content
/// policy. An empty visible page must not automatically drain subsequent pages.
ArtworkFeedState projectSearchFeed(
  ArtworkFeedState source,
  SearchFilters filters, {
  required bool manga,
}) {
  final items = source.items.where((a) {
    if (manga ? a.kind != ArtworkKind.manga : a.kind == ArtworkKind.manga) {
      return false;
    }
    if (filters.ai == SearchAi.generated && !a.isAiGenerated) return false;
    if (filters.ai == SearchAi.nonAi && a.aiType != 1) return false;
    final count = a.bookmarkCount;
    if (filters.minBookmarks != null &&
        (count == null || count < filters.minBookmarks!)) {
      return false;
    }
    if (filters.maxBookmarks != null &&
        (count == null || count > filters.maxBookmarks!)) {
      return false;
    }
    return true;
  }).toList();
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

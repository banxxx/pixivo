import '../../artworks/domain/feed_query.dart';

class SearchFilters {
  const SearchFilters({
    this.target = SearchTarget.partialMatchForTags,
    this.sort = SearchSort.dateDescending,
    this.startDate,
    this.endDate,
  });

  final SearchTarget target;
  final SearchSort sort;
  final String? startDate;
  final String? endDate;

  SearchFeedQuery queryFor(String word) => SearchFeedQuery(
    word: word,
    target: target,
    sort: sort,
    startDate: startDate,
    endDate: endDate,
  );

  bool get hasDateRange => startDate != null || endDate != null;
}

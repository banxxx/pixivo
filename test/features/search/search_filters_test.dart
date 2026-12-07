import 'package:flutter_test/flutter_test.dart';
import 'package:pixivo/core/errors/app_failure.dart';
import 'package:pixivo/features/artworks/application/artwork_feed_state.dart';
import 'package:pixivo/features/artworks/domain/artwork.dart';
import 'package:pixivo/features/artworks/domain/feed_query.dart';
import 'package:pixivo/features/search/application/search_filters.dart';

import '../../support/search_fakes.dart';

void main() {
  test(
    'inclusive Japanese calendar presets cross years and validate leap dates',
    () {
      final today = searchCalendarToday(DateTime.utc(2026, 12, 31, 15));
      expect(searchDateText(today), '2027-01-01');
      expect(searchPeriodDates(SearchPeriod.day, today), (
        '2027-01-01',
        '2027-01-01',
      ));
      expect(searchPeriodDates(SearchPeriod.week, today), (
        '2026-12-26',
        '2027-01-01',
      ));
      expect(searchPeriodDates(SearchPeriod.month, today), (
        '2026-12-03',
        '2027-01-01',
      ));
      expect(searchPeriodDates(SearchPeriod.all, today), (null, null));
      expect(parseSearchDate('2026-02-29'), isNull);
      expect(parseSearchDate('2028-02-29'), DateTime.utc(2028, 2, 29));
      expect(parseSearchDate('2026-2-01'), isNull);
      expect(parseSearchDate('0000-01-01'), isNull);
    },
  );
  test('local bookmark ranges do not invent query parameters', () {
    const a = SearchFilters(minBookmarks: 100, maxBookmarks: 900);
    expect(a.queryFor('夜景'), const SearchFilters().queryFor('夜景'));
    expect(
      const SearchFilters(ai: SearchAi.generated).queryFor('夜景').showAi,
      isTrue,
    );
    expect(
      const SearchFilters(ai: SearchAi.nonAi).queryFor('夜景').showAi,
      isFalse,
    );
    expect(
      const SearchFilters(
        target: SearchTarget.titleAndCaption,
        sort: SearchSort.dateAscending,
        startDate: '2026-01-02',
      ).queryFor('夜景'),
      SearchFeedQuery(
        word: '夜景',
        target: SearchTarget.titleAndCaption,
        sort: SearchSort.dateAscending,
        startDate: '2026-01-02',
      ),
    );
  });
  test('types AI and counts project inclusively without mutating source', () {
    final source = ArtworkFeedState(
      items: searchDetails.map((d) => d.artwork).toList(),
      hasLoaded: true,
    );
    expect(
      projectSearchFeed(
        source,
        const SearchFilters(),
        manga: true,
      ).items.map((a) => a.kind),
      [ArtworkKind.manga],
    );
    expect(
      projectSearchFeed(
        source,
        const SearchFilters(
          ai: SearchAi.generated,
          minBookmarks: 300,
          maxBookmarks: 300,
        ),
        manga: false,
      ).items.map((a) => a.id),
      ['synthetic-search-2'],
    );
    expect(
      projectSearchFeed(
        source,
        const SearchFilters(ai: SearchAi.generated),
        manga: false,
      ).items,
      hasLength(2),
    );
    expect(
      projectSearchFeed(
        source,
        const SearchFilters(ai: SearchAi.nonAi),
        manga: false,
      ).items.map((a) => a.id),
      ['synthetic-search-0', 'synthetic-search-4', 'synthetic-search-5'],
    );
    expect(source.items, hasLength(6));
    expect(
      projectSearchFeed(
        ArtworkFeedState(
          items: [searchDetail(9, aiType: null).artwork],
          hasLoaded: true,
        ),
        const SearchFilters(ai: SearchAi.nonAi),
        manga: false,
      ).items,
      isEmpty,
    );
  });
  test(
    'empty local projection retains manual cursor without automatic draining',
    () {
      const cursor = SearchCursor(2);
      final source = ArtworkFeedState(
        items: [searchDetail(0).artwork],
        hasLoaded: true,
        nextCursor: cursor,
      );
      final result = projectSearchFeed(
        source,
        const SearchFilters(),
        manga: true,
      );
      expect(result.items, isEmpty);
      expect(result.nextCursor, same(cursor));
      expect(result.canLoadMore, isTrue);
      expect(result.canAutoLoadMore, isFalse);
      expect(source.requiresManualLoad, isFalse);
    },
  );
  test('projection retains snapshot failure and operation state', () {
    const failure = AppFailure(AppFailureKind.network);
    final saved = DateTime.utc(2026, 12, 1);
    final source = ArtworkFeedState(
      items: [searchDetail(0).artwork],
      hasLoaded: true,
      isRefreshing: true,
      isLoadingMore: true,
      initialError: failure,
      refreshError: failure,
      loadMoreError: failure,
      cursorLoopDetected: true,
      snapshotSavedAt: saved,
      requiresManualLoad: true,
    );
    final result = projectSearchFeed(
      source,
      const SearchFilters(),
      manga: false,
    );
    expect(result.snapshotSavedAt, saved);
    expect(result.initialError, same(failure));
    expect(result.refreshError, same(failure));
    expect(result.loadMoreError, same(failure));
    expect(result.cursorLoopDetected, isTrue);
    expect(result.isRefreshing, isTrue);
    expect(result.isLoadingMore, isTrue);
    expect(result.requiresManualLoad, isTrue);
    expect(result.canLoadMore, isFalse);
  });
}

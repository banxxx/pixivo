import 'package:flutter_test/flutter_test.dart';
import 'package:pixivo/core/errors/app_failure.dart';
import 'package:pixivo/core/pagination/page_cursor.dart';
import 'package:pixivo/features/artworks/application/artwork_feed_state.dart';
import 'package:pixivo/features/artworks/domain/feed_query.dart';
import 'package:pixivo/features/discover/application/ranking_feed_projection.dart';
import 'package:pixivo/features/discover/domain/ranking_filters.dart';
import 'package:pixivo/features/novels/domain/novel.dart';

import '../../../support/rankings_fakes.dart';

class Cursor implements PageCursor {
  const Cursor();
}

void main() {
  test('unsupported combinations cannot produce a fallback query', () {
    expect(
      const RankingFilters(
        type: RankingType.manga,
        period: RankingMode.month,
      ).mode,
      isNull,
    );
    expect(
      const RankingFilters(category: RankingCategory.original).mode,
      isNull,
    );
    expect(
      const RankingFilters(
        period: RankingMode.week,
        category: RankingCategory.male,
      ).mode,
      isNull,
    );
    expect(const RankingFilters(period: RankingMode.weekRookie).mode, isNull);
  });
  test('novel filters map only to registered novel rankings', () {
    expect(
      const RankingFilters(type: RankingType.novels).novelRanking,
      NovelRanking.day,
    );
    expect(
      const RankingFilters(
        type: RankingType.novels,
        period: RankingMode.week,
      ).novelRanking,
      NovelRanking.week,
    );
    expect(
      const RankingFilters(
        type: RankingType.novels,
        period: RankingMode.month,
      ).novelRanking,
      NovelRanking.month,
    );
    expect(
      const RankingFilters(
        type: RankingType.novels,
        period: RankingMode.week,
        category: RankingCategory.newcomer,
      ).novelRanking,
      NovelRanking.weekRookie,
    );
    for (final filters in [
      const RankingFilters(
        type: RankingType.novels,
        category: RankingCategory.male,
      ),
      const RankingFilters(
        type: RankingType.novels,
        category: RankingCategory.female,
      ),
      const RankingFilters(
        type: RankingType.novels,
        category: RankingCategory.original,
      ),
      const RankingFilters(
        type: RankingType.novels,
        period: RankingMode.month,
        category: RankingCategory.newcomer,
      ),
    ]) {
      expect(filters.novelRanking, isNull);
      expect(filters.isSupported, isFalse);
    }
  });
  test('novel ranking routes preserve every supported mode', () {
    for (final ranking in NovelRanking.values) {
      expect(
        novelRankingFromRouteValue(novelRankingRouteValue(ranking)),
        ranking,
      );
    }
    expect(novelRankingFromRouteValue('unsupported'), NovelRanking.day);
  });
  test('local AI exclusion retains original cursor, failures and manual continuation', () {
    const cursor = Cursor();
    const failure = AppFailure(AppFailureKind.network);
    final source = ArtworkFeedState(
      items: [rankingDetail(0, ai: true).artwork],
      hasLoaded: true,
      nextCursor: cursor,
      refreshError: failure,
      loadMoreError: failure,
    );
    final visible = rankingVisibleFeed(source, showAi: false);
    expect(visible.items, isEmpty);
    expect(visible.nextCursor, same(cursor));
    expect(visible.refreshError, same(failure));
    expect(visible.loadMoreError, same(failure));
    expect(visible.requiresManualLoad, isTrue);
    expect(visible.canAutoLoadMore, isFalse);
    expect(source.items, hasLength(1));
  });
  test(
    'projection preserves source order, unknown AI metadata and snapshots',
    () {
      final saved = DateTime.utc(2026, 12, 1);
      final source = ArtworkFeedState(
        items: [rankingDetail(0, ai: true).artwork, rankingDetail(2).artwork],
        hasLoaded: true,
        snapshotSavedAt: saved,
        cursorLoopDetected: true,
      );
      final visible = rankingVisibleFeed(source, showAi: false);
      expect(visible.items.single.id, 'synthetic-ranking-2');
      expect(visible.snapshotSavedAt, saved);
      expect(visible.cursorLoopDetected, isTrue);
      expect(visible.canLoadMore, isFalse);
      expect(rankingVisibleFeed(source, showAi: true), same(source));
    },
  );
}

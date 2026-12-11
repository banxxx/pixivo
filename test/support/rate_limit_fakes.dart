import 'package:pixivo/core/errors/app_failure.dart';
import 'package:pixivo/core/network/cancellation_signal.dart';
import 'package:pixivo/core/pagination/page_cursor.dart';
import 'package:pixivo/core/pagination/page_result.dart';
import 'package:pixivo/features/artworks/domain/artwork.dart';
import 'package:pixivo/features/artworks/domain/feed_query.dart';
import 'package:pixivo/features/novels/domain/novel.dart';

import 'offline_recovery_fakes.dart';
import 'novel_ranking_fakes.dart';

const syntheticRateLimit = AppFailure(
  AppFailureKind.rateLimited,
  retryAfter: Duration(seconds: 42),
);

class LimitedArtworks extends OfflineArtworks {
  AppFailure? limit = syntheticRateLimit;
  @override
  Future<PageResult<Artwork>> fetchFeed(
    FeedQuery query, {
    PageCursor? cursor,
    CancellationSignal? cancellation,
  }) {
    if (limit != null) {
      requests.add((query, cursor, cancellation));
      return Future.error(limit!);
    }
    return super.fetchFeed(query, cursor: cursor, cancellation: cancellation);
  }
}

class LimitedRanking extends RankingRemote {
  AppFailure? limit;
  bool onlyMore = false;
  @override
  Future<PageResult<Novel>> fetch(
    NovelQuery q, {
    PageCursor? cursor,
    CancellationSignal? cancellation,
  }) {
    if (limit != null && (!onlyMore || cursor != null)) {
      queries.add(q);
      cursors.add(cursor);
      signals.add(cancellation);
      return Future.error(limit!);
    }
    return super.fetch(q, cursor: cursor, cancellation: cancellation);
  }
}

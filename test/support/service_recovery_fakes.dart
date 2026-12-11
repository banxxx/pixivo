import 'package:pixivo/core/errors/app_failure.dart';
import 'package:pixivo/core/network/cancellation_signal.dart';
import 'package:pixivo/core/pagination/page_cursor.dart';
import 'package:pixivo/core/pagination/page_result.dart';
import 'package:pixivo/features/artworks/domain/bookmark_detail.dart';
import 'package:pixivo/features/novels/domain/novel.dart';

import 'novel_detail_fakes.dart';
import 'novel_ranking_fakes.dart';

/// Synthetic stale readbacks exercise uncertainty without storage or accounts.
class ServiceDetailRemote extends DetailRemote {
  int bookmarkReads = 0;
  BookmarkDetail? readback;
  @override
  Future<BookmarkDetail> bookmarkDetail(
    String id, {
    CancellationSignal? cancellation,
  }) {
    bookmarkReads++;
    if (readback != null) return Future.value(readback);
    return super.bookmarkDetail(id, cancellation: cancellation);
  }
}

class ServiceRankingRemote extends RankingRemote {
  AppFailureKind? failure = AppFailureKind.invalidData;
  @override
  Future<PageResult<Novel>> fetch(
    NovelQuery q, {
    PageCursor? cursor,
    CancellationSignal? cancellation,
  }) {
    if (failure != null && gate == null) {
      queries.add(q);
      cursors.add(cursor);
      signals.add(cancellation);
      return Future.error(AppFailure(failure!));
    }
    return super.fetch(q, cursor: cursor, cancellation: cancellation);
  }
}

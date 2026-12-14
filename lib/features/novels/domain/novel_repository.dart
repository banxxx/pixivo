import '../../../core/network/cancellation_signal.dart';
import '../../../core/pagination/page_cursor.dart';
import '../../../core/pagination/page_result.dart';
import '../../artworks/domain/bookmark_detail.dart';
import '../../artworks/domain/bookmark_tag.dart';
import '../../artworks/domain/bookmark_visibility.dart';
import 'novel.dart';

final class NovelSeriesResult {
  const NovelSeriesResult(
    this.series,
    this.chapters, {
    this.skippedChapters = false,
  });
  final NovelSeries series;
  final PageResult<Novel> chapters;

  /// A malformed or repeated row was omitted when mapping the response.
  final bool skippedChapters;
}

abstract interface class NovelRepository {
  Future<PageResult<Novel>> fetch(
    NovelQuery query, {
    PageCursor? cursor,
    CancellationSignal? cancellation,
  });
  Future<Novel> detail(String id, {CancellationSignal? cancellation});
  Future<NovelDocument> document(String id, {CancellationSignal? cancellation});
  Future<NovelSeriesResult> series(
    String id, {
    PageCursor? cursor,
    CancellationSignal? cancellation,
  });
  Future<PageResult<NovelSeries>> watchlist({
    PageCursor? cursor,
    CancellationSignal? cancellation,
  });
  Future<void> setWatching(
    String id,
    bool value, {
    CancellationSignal? cancellation,
  });
  Future<BookmarkDetail> bookmarkDetail(
    String id, {
    CancellationSignal? cancellation,
  });
  Future<void> bookmark(
    String id,
    bool value, {
    BookmarkVisibility visibility = BookmarkVisibility.public,
    List<String> tags = const [],
    CancellationSignal? cancellation,
  });
  Future<PageResult<BookmarkTag>> bookmarkTags(
    String userId,
    BookmarkVisibility visibility, {
    PageCursor? cursor,
    CancellationSignal? cancellation,
  });
}

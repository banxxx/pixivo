import '../../../core/network/cancellation_signal.dart';
import '../../../core/pagination/page_cursor.dart';
import '../../../core/pagination/page_result.dart';
import 'artwork.dart';
import 'artwork_detail.dart';
import 'bookmark_visibility.dart';
import 'feed_query.dart';

abstract interface class ArtworkRepository {
  Future<PageResult<Artwork>> fetchFeed(
    FeedQuery query, {
    PageCursor? cursor,
    CancellationSignal? cancellation,
  });

  Future<ArtworkDetail> getDetail(
    String artworkId, {
    CancellationSignal? cancellation,
  });

  Future<void> addBookmark(
    String artworkId, {
    required BookmarkVisibility visibility,
    List<String> tags = const [],
    CancellationSignal? cancellation,
  });

  Future<void> removeBookmark(
    String artworkId, {
    CancellationSignal? cancellation,
  });
}

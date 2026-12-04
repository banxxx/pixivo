import '../../../core/network/cancellation_signal.dart';
import '../../../core/pagination/page_cursor.dart';
import '../../../core/pagination/page_result.dart';
import '../../artworks/domain/bookmark_visibility.dart';
import 'artist_detail.dart';
import 'artist_preview.dart';
import 'artist_query.dart';

abstract interface class ArtistRepository {
  Future<ArtistDetail> getDetail(
    String artistId, {
    CancellationSignal? cancellation,
  });

  Future<PageResult<ArtistPreview>> fetchArtists(
    ArtistQuery query, {
    PageCursor? cursor,
    CancellationSignal? cancellation,
  });

  Future<void> addFollow(
    String artistId, {
    required BookmarkVisibility visibility,
    CancellationSignal? cancellation,
  });

  Future<void> removeFollow(
    String artistId, {
    CancellationSignal? cancellation,
  });
}

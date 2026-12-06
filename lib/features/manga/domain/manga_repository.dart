import '../../../core/network/cancellation_signal.dart';
import '../../../core/pagination/page_cursor.dart';
import '../../../core/pagination/page_result.dart';
import '../../artworks/domain/artist.dart';
import '../../artworks/domain/artwork.dart';

final class MangaSeries {
  const MangaSeries({
    required this.id,
    required this.title,
    this.caption = '',
    this.artist = const Artist(),
    this.workCount,
    this.watchlistAdded,
    this.firstArtworkId,
  });
  final String id;
  final String title;
  final String caption;
  final Artist artist;
  final int? workCount;
  final bool? watchlistAdded;
  final String? firstArtworkId;
}

/// Inaccessible chapters retain their position and never become another chapter.
final class MangaChapter {
  const MangaChapter({required this.id, required this.title, this.artwork});
  final String id;
  final String title;
  final Artwork? artwork;
  bool get available => artwork != null;
}

final class MangaSeriesPage {
  const MangaSeriesPage({required this.series, required this.chapters});
  final MangaSeries series;

  /// Server sequence, newest to oldest; reversing display never changes this.
  final PageResult<MangaChapter> chapters;
}

final class MangaWatchEntry {
  const MangaWatchEntry({
    required this.id,
    required this.title,
    this.artist = const Artist(),
    this.publishedCount,
    this.latestArtworkId,
    this.updatedAt,
    this.maskText,
  });
  final String id;
  final String title;
  final Artist artist;
  final int? publishedCount;
  final String? latestArtworkId;
  final DateTime? updatedAt;
  final String? maskText;
}

abstract interface class MangaRepository {
  Future<PageResult<MangaSeries>> fetchArtistSeries(
    String artistId, {
    PageCursor? cursor,
    CancellationSignal? cancellation,
  });
  Future<MangaSeriesPage> fetchSeries(
    String seriesId, {
    PageCursor? cursor,
    CancellationSignal? cancellation,
  });
  Future<PageResult<MangaWatchEntry>> fetchWatchlist({
    PageCursor? cursor,
    CancellationSignal? cancellation,
  });
  Future<void> setWatching(
    String seriesId,
    bool watching, {
    CancellationSignal? cancellation,
  });
}

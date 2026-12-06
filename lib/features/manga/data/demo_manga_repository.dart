import '../../../core/errors/app_failure.dart';
import '../../../core/network/cancellation_signal.dart';
import '../../../core/pagination/page_cursor.dart';
import '../../../core/pagination/page_result.dart';
import '../../artworks/data/demo_artworks.dart';
import '../domain/manga_repository.dart';

final class DemoMangaRepository implements MangaRepository {
  final _watching = <String>{};
  @override
  Future<PageResult<MangaSeries>> fetchArtistSeries(
    String artistId, {
    PageCursor? cursor,
    CancellationSignal? cancellation,
  }) async {
    cancellation?.throwIfCancelled();
    if (cursor != null) throw const AppFailure(AppFailureKind.invalidData);
    return PageResult(
      items: [
        if (artistId == demoMangaDetails.first.artwork.artist.id)
          (await fetchSeries('demo-manga', cancellation: cancellation)).series,
      ],
    );
  }

  @override
  Future<MangaSeriesPage> fetchSeries(
    String seriesId, {
    PageCursor? cursor,
    CancellationSignal? cancellation,
  }) async {
    cancellation?.throwIfCancelled();
    if (seriesId != 'demo-manga' || cursor != null) {
      throw const AppFailure(AppFailureKind.notFound);
    }
    return MangaSeriesPage(
      series: MangaSeries(
        id: seriesId,
        title: '窗与庭院 · 本地阅读示例',
        caption: '使用现有开发素材演示页序与章节；示例不代表原创漫画内容。',
        artist: demoMangaDetails.first.artwork.artist,
        workCount: demoMangaDetails.length,
        watchlistAdded: _watching.contains(seriesId),
        firstArtworkId: demoMangaDetails.first.artwork.id,
      ),
      chapters: PageResult(
        items: [
          for (final detail in demoMangaDetails.reversed)
            MangaChapter(
              id: detail.artwork.id,
              title: detail.artwork.title,
              artwork: detail.artwork,
            ),
        ],
      ),
    );
  }

  @override
  Future<PageResult<MangaWatchEntry>> fetchWatchlist({
    PageCursor? cursor,
    CancellationSignal? cancellation,
  }) async {
    cancellation?.throwIfCancelled();
    if (cursor != null) throw const AppFailure(AppFailureKind.invalidData);
    return PageResult(
      items: [
        if (_watching.contains('demo-manga'))
          MangaWatchEntry(
            id: 'demo-manga',
            title: '窗与庭院 · 本地阅读示例',
            artist: demoMangaDetails.first.artwork.artist,
            publishedCount: demoMangaDetails.length,
            latestArtworkId: demoMangaDetails.last.artwork.id,
          ),
      ],
    );
  }

  @override
  Future<void> setWatching(
    String seriesId,
    bool watching, {
    CancellationSignal? cancellation,
  }) async {
    cancellation?.throwIfCancelled();
    if (seriesId != 'demo-manga') {
      throw const AppFailure(AppFailureKind.notFound);
    }
    watching ? _watching.add(seriesId) : _watching.remove(seriesId);
  }
}

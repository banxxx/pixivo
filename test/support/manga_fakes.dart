import 'dart:async';

import 'package:pixivo/core/errors/app_failure.dart';
import 'package:pixivo/core/network/cancellation_signal.dart';
import 'package:pixivo/core/pagination/page_cursor.dart';
import 'package:pixivo/core/pagination/page_result.dart';
import 'package:pixivo/features/artworks/data/demo_artworks.dart';
import 'package:pixivo/features/artworks/domain/artwork_detail.dart';
import 'package:pixivo/features/manga/domain/manga_reading.dart';
import 'package:pixivo/features/manga/domain/manga_repository.dart';

class FakeMangaRepository implements MangaRepository {
  @override
  Future<PageResult<MangaSeries>> fetchArtistSeries(
    String artistId, {
    PageCursor? cursor,
    CancellationSignal? cancellation,
  }) async => PageResult(items: [page().series]);
  bool watching = false;
  bool failRead = false;
  bool failWrite = false;
  bool lostResponse = false;
  bool failVerification = false;
  int writes = 0;
  int reads = 0;
  Completer<void>? writeGate;
  Completer<MangaSeriesPage>? readGate;
  List<ArtworkDetail> details = demoMangaDetails;
  MangaSeriesPage page({PageCursor? nextCursor}) => MangaSeriesPage(
    series: MangaSeries(
      id: 'demo-manga',
      title: '合成漫画系列',
      artist: details.first.artwork.artist,
      workCount: details.length,
      watchlistAdded: watching,
      firstArtworkId: details.first.artwork.id,
    ),
    chapters: PageResult(
      items: [
        for (final detail in details.reversed)
          MangaChapter(
            id: detail.artwork.id,
            title: detail.artwork.title,
            artwork: detail.artwork,
          ),
      ],
      nextCursor: nextCursor,
    ),
  );
  @override
  Future<MangaSeriesPage> fetchSeries(
    String id, {
    PageCursor? cursor,
    CancellationSignal? cancellation,
  }) async {
    reads++;
    if (readGate != null) return readGate!.future;
    if (failRead || failVerification && writes > 0) {
      throw const AppFailure(AppFailureKind.network);
    }
    return page();
  }

  @override
  Future<PageResult<MangaWatchEntry>> fetchWatchlist({
    PageCursor? cursor,
    CancellationSignal? cancellation,
  }) async {
    if (failRead) throw const AppFailure(AppFailureKind.permissionDenied);
    return PageResult(
      items: [
        if (watching)
          MangaWatchEntry(
            id: 'demo-manga',
            title: '合成漫画系列',
            latestArtworkId: details.last.artwork.id,
            publishedCount: details.length,
          ),
      ],
    );
  }

  @override
  Future<void> setWatching(
    String seriesId,
    bool value, {
    CancellationSignal? cancellation,
  }) async {
    writes++;
    await writeGate?.future;
    if (failWrite) throw const AppFailure(AppFailureKind.permissionDenied);
    watching = value;
    if (lostResponse) throw const AppFailure(AppFailureKind.timeout);
  }
}

class FakeMangaReadingRepository implements MangaReadingRepository {
  MangaReadingLibrary library = MangaReadingLibrary();
  final writes = <MangaReadingProgress>[];
  bool failWrite = false;
  Completer<MangaReadingLibrary>? readGate;
  Completer<void>? writeGate;
  @override
  Future<MangaReadingLibrary> read() async => readGate?.future ?? library;
  @override
  Future<void> savePreferences(MangaReadingPreferences value) async {
    await writeGate?.future;
    if (failWrite) throw const AppFailure(AppFailureKind.storage);
    library = MangaReadingLibrary(preferences: value, entries: library.entries);
  }

  @override
  Future<void> saveProgress(MangaReadingProgress value) async {
    writes.add(value);
    await writeGate?.future;
    if (failWrite) throw const AppFailure(AppFailureKind.storage);
    library = MangaReadingLibrary(
      preferences: library.preferences,
      entries: [
        value,
        ...library.entries.where(
          (entry) => entry.artwork.id != value.artwork.id,
        ),
      ],
    );
  }

  @override
  Future<void> removeProgress(String id) async {
    if (failWrite) throw const AppFailure(AppFailureKind.storage);
    library = MangaReadingLibrary(
      preferences: library.preferences,
      entries: library.entries
          .where((entry) => entry.artwork.id != id)
          .toList(),
    );
  }
}

Map<String, Object?> mangaMetadata({int id = 100000001, bool visible = true}) =>
    {
      'id': id,
      'title': '合成漫画 $id',
      'type': 'manga',
      'caption': '',
      'page_count': 4,
      'visible': visible,
      'series': {'id': 300000001, 'title': '合成系列'},
      'user': {'id': 200000001, 'name': '合成作者'},
      'image_urls': {'large': 'https://i.pximg.net/synthetic/$id.png'},
    };
Map<String, Object?> mangaSeriesResponse({
  Object? next,
  List<Object?>? items,
  bool? watching = false,
}) => {
  'illust_series_detail': {
    'id': 300000001,
    'title': '合成系列',
    'caption': '<p>合成简介</p>',
    'series_work_count': 3,
    'watchlist_added': watching,
    'user': {'id': 200000001, 'name': '合成作者'},
  },
  'illust_series_first_illust': mangaMetadata(),
  'illusts':
      items ??
      [
        mangaMetadata(id: 100000003),
        mangaMetadata(id: 100000002, visible: false),
        mangaMetadata(),
      ],
  'next_url': next,
};

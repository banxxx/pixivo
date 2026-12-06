import 'package:flutter_test/flutter_test.dart';
import 'package:pixivo/core/errors/app_failure.dart';
import 'package:pixivo/core/network/api_session.dart';
import 'package:pixivo/features/artworks/data/artwork_snapshot_codec.dart';
import 'package:pixivo/features/artworks/data/mappers/artwork_mapper.dart';
import 'package:pixivo/features/manga/data/remote_manga_repository.dart';

import '../../support/manga_fakes.dart';
import '../../support/synthetic_metadata.dart';

void main() {
  late SyntheticMetadata api;
  late RemoteMangaRepository repository;
  setUp(() {
    api = SyntheticMetadata();
    repository = RemoteMangaRepository(api.client);
  });
  tearDown(() => api.client.close());

  test(
    'series keeps server chapter order and inaccessible placeholders',
    () async {
      api.respond = (_) => syntheticJson(mangaSeriesResponse());
      final page = await repository.fetchSeries('300000001');
      expect(page.chapters.items.map((chapter) => chapter.id), [
        '100000003',
        '100000002',
        '100000001',
      ]);
      expect(page.chapters.items[1].available, isFalse);
      expect(page.series.firstArtworkId, '100000001');
      expect(page.series.watchlistAdded, isFalse);
      expect(page.series.caption, '合成简介');
      expect(api.requests.single.uri.queryParameters, {
        'illust_series_id': '300000001',
        'filter': 'for_ios',
      });
    },
  );
  test('next_url query survives byte-for-byte after validation', () async {
    const next =
        'https://api.example.invalid/v1/illust/series?illust_series_id=300000001&last_order=5&opaque=a%2Bb%20c';
    api.respond = (_) => syntheticJson(mangaSeriesResponse(next: next));
    final first = await repository.fetchSeries('300000001');
    await repository.fetchSeries(
      '300000001',
      cursor: first.chapters.nextCursor,
    );
    expect(api.requests.last.uri.toString(), next);
    expect(first.chapters.nextCursor.toString(), 'MangaPageCursor');
  });
  for (final next in [
    'http://api.example.invalid/v1/illust/series?illust_series_id=300000001',
    'https://api.example.invalid.evil.invalid/v1/illust/series?illust_series_id=300000001',
    'https://api.example.invalid/v1/watchlist/manga',
    'https://api.example.invalid/v1/illust/series?illust_series_id=4',
    'https://api.example.invalid/v1/illust/series?illust_series_id=300000001&illust_series_id=4',
    'https://api.example.invalid/v1/illust/series?illust_series_id=300000001#bad',
    'https://user@api.example.invalid/v1/illust/series?illust_series_id=300000001',
  ]) {
    test('rejects foreign or mismatched pagination $next', () async {
      api.respond = (_) => syntheticJson(mangaSeriesResponse(next: next));
      await expectLater(
        repository.fetchSeries('300000001'),
        throwsA(isA<AppFailure>()),
      );
    });
  }
  test('cursors cannot cross series or account generations', () async {
    api.respond = (_) => syntheticJson(
      mangaSeriesResponse(
        next: 'https://api.example.invalid/v1/illust/series?illust_series_id=300000001&offset=3',
      ),
    );
    final cursor = (await repository.fetchSeries('300000001'))
        .chapters
        .nextCursor;
    await expectLater(
      repository.fetchSeries('300000002', cursor: cursor),
      throwsA(isA<AppFailure>()),
    );
    api.current = ApiSession(
      accountScope: 'synthetic-other',
      accountEpoch: 2,
      accessToken: 'synthetic-only',
    );
    await expectLater(
      repository.fetchSeries('300000001', cursor: cursor),
      throwsA(isA<AppFailure>()),
    );
    expect(api.requests, hasLength(1));
  });
  test(
    'watchlist maps nullable counts and never treats web URL as an image',
    () async {
      api.respond = (_) => syntheticJson({
        'series': [
          {
            'id': 300000001,
            'title': '合成系列',
            'url': 'https://www.pixiv.net/user/200000001/series/300000001',
            'published_content_count': 0,
            'latest_content_id': 100000003,
            'mask_text': null,
            'last_published_content_datetime': '2026-12-04T08:00:00+09:00',
          },
        ],
        'next_url': null,
      });
      final page = await repository.fetchWatchlist();
      expect(page.items.single.publishedCount, 0);
      expect(page.items.single.updatedAt, DateTime.utc(2026, 12, 3, 23));
      expect(page.items.single.latestArtworkId, '100000003');
      expect(api.requests.single.uri.path, '/v1/watchlist/manga');
      expect(api.requests.single.uri.queryParameters, isEmpty);
    },
  );
  for (final watching in [true, false]) {
    test(
      'watchlist write uses series_id and exact $watching endpoint',
      () async {
        await repository.setWatching('300000001', watching);
        expect(
          api.requests.single.uri.path,
          '/v1/watchlist/manga/${watching ? 'add' : 'delete'}',
        );
        expect(api.requests.single.form, {'series_id': '300000001'});
        expect(api.requests.single.options.method, 'POST');
      },
    );
  }
  test('missing watch status remains unknown', () async {
    api.respond = (_) => syntheticJson(mangaSeriesResponse(watching: null));
    expect(
      (await repository.fetchSeries('300000001')).series.watchlistAdded,
      isNull,
    );
  });
  for (final raw in [
    <Object?>[
      null,
      {'id': null},
    ],
    <String, Object?>{'bad': true},
  ]) {
    test(
      'malformed series items never become an empty successful list $raw',
      () async {
        api.respond = (_) =>
            syntheticJson({...mangaSeriesResponse(), 'illusts': raw});
        await expectLater(
          repository.fetchSeries('300000001'),
          throwsA(isA<AppFailure>()),
        );
      },
    );
  }
  test('embedded series survives bookmark and snapshot round trips', () {
    final work = ArtworkMapper().mapArtwork(mangaMetadata());
    final codec = ArtworkSnapshotCodec();
    expect(work.withBookmark(true).series?.id, '300000001');
    final saved = codec.decodeArtwork(codec.encodeArtwork(work));
    expect(saved.series?.id, work.series!.id);
    expect(saved.series?.title, '合成系列');
  });
}

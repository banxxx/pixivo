import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/app/theme/app_theme.dart';
import 'package:pixivo/core/errors/app_failure.dart';
import 'package:pixivo/core/images/image_cache_service_provider.dart';
import 'package:pixivo/core/network/cancellation_signal.dart';
import 'package:pixivo/core/pagination/page_cursor.dart';
import 'package:pixivo/core/pagination/page_result.dart';
import 'package:pixivo/features/artworks/application/artwork_account_scope.dart';
import 'package:pixivo/features/artworks/application/artwork_providers.dart';
import 'package:pixivo/features/artworks/data/demo_artwork_repository.dart';
import 'package:pixivo/features/artworks/domain/artwork.dart';
import 'package:pixivo/features/artworks/domain/artwork_detail.dart';
import 'package:pixivo/features/artworks/domain/artwork_series.dart';
import 'package:pixivo/features/artworks/domain/artwork_tag.dart';
import 'package:pixivo/features/artworks/domain/artist.dart';
import 'package:pixivo/features/artworks/domain/image_variants.dart';
import 'package:pixivo/features/auth/application/auth_providers.dart';
import 'package:pixivo/features/manga/application/manga_providers.dart';
import 'package:pixivo/features/manga/application/manga_reading_providers.dart';
import 'package:pixivo/features/manga/domain/manga_repository.dart';
import 'package:pixivo/features/manga/domain/manga_reading.dart';
import 'package:pixivo/features/manga/presentation/manga_series_page.dart'
    as ui;
import 'package:pixivo/l10n/generated/app_localizations.dart';

import 'manga_fakes.dart';
import 'novel_detail_fakes.dart' show DetailImages;
import 'image_loading.dart';

const seriesId = '860200';
const seriesCaption =
    '雨后的城市、旧书店与屋顶的灯。少年在放学路上拾到一封来信，从此开始记录月光照不到的角落。\n\n每一话都是一段关于相遇的故事。';
Artwork seriesArtwork(int i, {bool date = true, String? title}) => Artwork(
  id: '86000$i',
  title: title ?? '第 $i 话 · 合成章节',
  kind: ArtworkKind.manga,
  artist: const Artist(id: '860100', name: '合成作者'),
  images: ImageVariants(
    large: Uri.parse('https://synthetic.invalid/series/$i.png'),
  ),
  tags: [ArtworkTag(name: '日常')],
  createdAt: date ? DateTime.utc(2026, 12, i) : null,
  pageCount: 20 + i,
  isBookmarked: false,
  series: const ArtworkSeries(id: seriesId, title: '月光手札'),
);

class SeriesCursor implements PageCursor {
  const SeriesCursor();
}

class SeriesRemote extends FakeMangaRepository {
  List<MangaChapter> chapters = [
    for (var i = 6; i >= 1; i--)
      MangaChapter(
        id: '86000$i',
        title: seriesArtwork(i).title,
        artwork: seriesArtwork(i),
      ),
  ];
  bool failMore = false, loop = false, nullableWatching = false;
  int? count = 6;
  String caption = seriesCaption, title = '月光手札';
  String? firstId = '860001';
  AppFailureKind? initialFailure;
  final cursors = <PageCursor?>[];
  int watchlistReads = 0;
  CancellationSignal? lastReadCancellation, lastWriteCancellation;
  @override
  Future<MangaSeriesPage> fetchSeries(
    String id, {
    PageCursor? cursor,
    CancellationSignal? cancellation,
  }) async {
    reads++;
    cursors.add(cursor);
    lastReadCancellation = cancellation;
    if (readGate != null) return readGate!.future;
    if (initialFailure != null) throw AppFailure(initialFailure!);
    if (failRead ||
        cursor != null && failMore ||
        failVerification && writes > 0) {
      throw const AppFailure(AppFailureKind.network);
    }
    return MangaSeriesPage(
      series: MangaSeries(
        id: id,
        title: title,
        caption: caption,
        artist: const Artist(id: '860100', name: '合成作者'),
        workCount: count,
        watchlistAdded: nullableWatching ? null : watching,
        firstArtworkId: firstId,
      ),
      chapters: PageResult(
        items: cursor == null
            ? chapters.take(4).toList()
            : chapters.skip(4).toList(),
        nextCursor:
            cursor == null && chapters.length > 4 || cursor != null && loop
            ? const SeriesCursor()
            : null,
      ),
    );
  }

  @override
  Future<PageResult<MangaWatchEntry>> fetchWatchlist({
    PageCursor? cursor,
    CancellationSignal? cancellation,
  }) async {
    watchlistReads++;
    return PageResult(
      items: [
        if (watching)
          MangaWatchEntry(id: seriesId, title: title, publishedCount: count),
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
    lastWriteCancellation = cancellation;
    await writeGate?.future;
    cancellation?.throwIfCancelled();
    if (failWrite) throw const AppFailure(AppFailureKind.permissionDenied);
    watching = value;
    if (lostResponse) throw const AppFailure(AppFailureKind.timeout);
  }
}

class SeriesArtworkRemote extends DemoArtworkRepository {
  SeriesArtworkRemote()
    : super(
        details: [
          for (var i = 1; i <= 6; i++) ArtworkDetail(artwork: seriesArtwork(i)),
        ],
      );
  final requested = <String>[];
  AppFailureKind? failure;
  Completer<ArtworkDetail>? gate;
  CancellationSignal? lastCancellation;
  @override
  Future<ArtworkDetail> getDetail(
    String id, {
    CancellationSignal? cancellation,
  }) async {
    requested.add(id);
    lastCancellation = cancellation;
    if (gate != null) return gate!.future;
    if (failure != null) throw AppFailure(failure!);
    return super.getDetail(id, cancellation: cancellation);
  }
}

class SeriesLocal extends FakeMangaReadingRepository {
  bool failRead = false;
  @override
  Future<MangaReadingLibrary> read() async {
    if (failRead) throw const AppFailure(AppFailureKind.storage);
    return super.read();
  }
}

class SeriesFixture {
  SeriesFixture({
    SeriesRemote? remote,
    SeriesArtworkRemote? artworks,
    SeriesLocal? local,
    this.user = 'synthetic-user',
  }) : remote = remote ?? SeriesRemote(),
       artworks = artworks ?? SeriesArtworkRemote(),
       local = local ?? SeriesLocal();
  SeriesRemote remote;
  SeriesArtworkRemote artworks;
  SeriesLocal local;
  final images = DetailImages();
  String? user;
  int epoch = 0;
  late ProviderContainer container;
  late GoRouter router;
  bool disposed = false;
  void reading({bool completed = false, bool remember = true}) {
    local.library = MangaReadingLibrary(
      preferences: MangaReadingPreferences(rememberPosition: remember),
      entries: [
        MangaReadingProgress(
          artwork: seriesArtwork(6),
          pageIndex: 11,
          pageCount: 26,
          completed: completed,
          updatedAt: DateTime.utc(2026, 12, 7),
        ),
      ],
    );
  }

  Future<void> mount(
    WidgetTester t, {
    Size size = const Size(390, 844),
    double scale = 1,
    GlobalKey? captureKey,
  }) async {
    t.view.physicalSize = size;
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    container = ProviderContainer(
      overrides: [
        mangaRepositoryProvider.overrideWith((ref) => remote),
        artworkRepositoryProvider.overrideWith((ref) => artworks),
        mangaReadingRepositoryProvider.overrideWith((ref) => local),
        imageCacheServiceProvider.overrideWithValue(images),
        currentUserIdProvider.overrideWith((ref) => user),
        artworkAccountScopeProvider.overrideWith(
          (ref) => ArtworkAccountScope(
            accountScope: 'synthetic-$epoch',
            accountEpoch: epoch,
          ),
        ),
      ],
    );
    router = GoRouter(
      initialLocation: '/manga/series/$seriesId',
      routes: [
        GoRoute(
          path: '/manga/series/:id',
          builder: (_, s) =>
              ui.MangaSeriesPage(seriesId: s.pathParameters['id']!),
        ),
        GoRoute(
          path: '/artworks/:id/read',
          builder: (_, s) => Scaffold(
            body: Text(
              'read:${s.pathParameters['id']}:page=${s.uri.queryParameters['page'] ?? 'resume'}',
            ),
          ),
        ),
        GoRoute(
          path: '/artists/:id',
          builder: (_, s) =>
              Scaffold(body: Text('artist:${s.pathParameters['id']}')),
        ),
        GoRoute(
          path: '/reading',
          builder: (_, s) => const Scaffold(body: Text('synthetic shelf')),
        ),
        GoRoute(
          path: '/login',
          builder: (_, s) =>
              Scaffold(body: Text('login:${s.uri.queryParameters['next']}')),
        ),
      ],
    );
    await t.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp.router(
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light,
          routerConfig: router,
          locale: const Locale('zh', 'CN'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: const [
            AppLocalizations.delegate,
            ...GlobalMaterialLocalizations.delegates,
          ],
          builder: (c, child) => RepaintBoundary(
            key: captureKey,
            child: MediaQuery(
              data: MediaQuery.of(c).copyWith(
                padding: const EdgeInsets.only(top: 44, bottom: 34),
                viewPadding: const EdgeInsets.only(top: 44, bottom: 34),
                textScaler: TextScaler.linear(scale),
              ),
              child: child!,
            ),
          ),
        ),
      ),
    );
    if (remote.readGate != null || local.readGate != null) {
      await t.pump();
      await t.pump();
    } else {
      await settleImageWidgets(t);
    }
  }

  void change(String kind) {
    switch (kind) {
      case 'account':
        epoch++;
        container.invalidate(artworkAccountScopeProvider);
      case 'user':
        user = 'synthetic-other';
        container.invalidate(currentUserIdProvider);
      case 'repository':
        remote = SeriesRemote();
        container.invalidate(mangaRepositoryProvider);
      case 'artworks':
        artworks = SeriesArtworkRemote();
        container.invalidate(artworkRepositoryProvider);
      case 'local':
        local = SeriesLocal();
        container.invalidate(mangaReadingRepositoryProvider);
    }
  }

  Future<void> dispose(WidgetTester t) async {
    if (disposed) return;
    disposed = true;
    await t.pumpWidget(const SizedBox.shrink());
    await t.pump();
    router.dispose();
    container.dispose();
  }
}

Finder seriesKey(String name) => find.byKey(ValueKey(name));
Future<void> seriesTap(WidgetTester t, String name) async {
  await t.ensureVisible(seriesKey(name));
  await t.tap(seriesKey(name));
  await settleImageWidgets(t);
}

Future<SeriesFixture> mountSeries(
  WidgetTester t, {
  SeriesRemote? remote,
  SeriesArtworkRemote? artworks,
  SeriesLocal? local,
  String? user = 'synthetic-user',
  Size size = const Size(390, 844),
  double scale = 1,
}) async {
  final f = SeriesFixture(
    remote: remote,
    artworks: artworks,
    local: local,
    user: user,
  );
  await f.mount(t, size: size, scale: scale);
  addTearDown(() => f.dispose(t));
  return f;
}

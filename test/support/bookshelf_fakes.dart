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
import 'package:pixivo/features/artworks/domain/artist.dart';
import 'package:pixivo/features/auth/application/auth_providers.dart';
import 'package:pixivo/features/manga/application/manga_providers.dart';
import 'package:pixivo/features/manga/application/manga_reading_providers.dart';
import 'package:pixivo/features/manga/domain/manga_reading.dart';
import 'package:pixivo/features/manga/domain/manga_repository.dart';
import 'package:pixivo/features/novels/application/novel_providers.dart';
import 'package:pixivo/features/novels/application/novel_reading_providers.dart';
import 'package:pixivo/features/novels/domain/novel.dart';
import 'package:pixivo/features/novels/domain/novel_reading.dart';
import 'package:pixivo/features/novels/domain/novel_repository.dart';
import 'package:pixivo/features/reading_shelf/domain/shelf_entry.dart';
import 'package:pixivo/features/reading_shelf/presentation/reading_shelf_page.dart';
import 'package:pixivo/l10n/generated/app_localizations.dart';

import 'manga_fakes.dart';
import 'novel_fakes.dart';
import 'manga_series_fakes.dart' show seriesArtwork;
import 'novel_series_fakes.dart' show nsNovel;
import 'novel_detail_fakes.dart' show DetailImages;
import 'image_loading.dart';

class ShelfCursor implements PageCursor {
  const ShelfCursor();
}

class ShelfNovelRemote extends FakeNovelRepository {
  List<String> ids = ['820100', '820200', '820300'];
  final following = <String, bool>{};
  final writeIds = <String>[], readIds = <String>[];
  final cursors = <PageCursor?>[], signals = <CancellationSignal?>[];
  final writeSignals = <CancellationSignal?>[];
  String? failId, verifyFailId;
  bool masked = false, badIdentity = false, unknown = false;
  AppFailure? listError;
  bool failAppend = false;
  PageCursor? next, laterNext;
  List<String> later = ['820300', '820400'];
  Completer<PageResult<NovelSeries>>? listGate;
  Completer<NovelSeriesResult>? seriesGate;
  NovelSeries seriesValue(String id) => NovelSeries(
    id: badIdentity ? 'wrong' : id,
    title: '合成小说系列 $id',
    watching: unknown ? null : following[id] ?? true,
    latestNovelId: id == '820100' ? '820012' : 'other',
    masked: masked,
  );
  @override
  Future<PageResult<NovelSeries>> watchlist({
    PageCursor? cursor,
    CancellationSignal? cancellation,
  }) async {
    cursors.add(cursor);
    signals.add(cancellation);
    if (listGate != null) return listGate!.future;
    if (listError != null) throw listError!;
    if (cursor != null && failAppend) {
      throw const AppFailure(AppFailureKind.network);
    }
    return PageResult(
      items: [
        for (final id in cursor == null ? ids : later)
          if (following[id] != false) seriesValue(id),
      ],
      nextCursor: cursor == null ? next : laterNext,
    );
  }

  @override
  Future<NovelSeriesResult> series(
    String id, {
    PageCursor? cursor,
    CancellationSignal? cancellation,
  }) async {
    readIds.add(id);
    if (seriesGate != null) return seriesGate!.future;
    if (verifyFailId == id && writeIds.contains(id)) {
      throw const AppFailure(AppFailureKind.network);
    }
    return NovelSeriesResult(seriesValue(id), PageResult(items: const []));
  }

  @override
  Future<void> setWatching(
    String id,
    bool value, {
    CancellationSignal? cancellation,
  }) async {
    writeIds.add(id);
    writeSignals.add(cancellation);
    await writeGate?.future;
    cancellation?.throwIfCancelled();
    if (failId == id) throw const AppFailure(AppFailureKind.permissionDenied);
    following[id] = value;
    if (loseResponse) throw const AppFailure(AppFailureKind.timeout);
  }
}

class ShelfMangaRemote extends FakeMangaRepository {
  List<String> ids = ['860200', '860300', '860400'];
  final following = <String, bool>{};
  final writeIds = <String>[], readIds = <String>[];
  final cursors = <PageCursor?>[],
      signals = <CancellationSignal?>[],
      writeSignals = <CancellationSignal?>[];
  String? failId, verifyFailId;
  bool masked = false, badIdentity = false, unknown = false;
  AppFailure? listError;
  PageCursor? next, laterNext;
  Completer<PageResult<MangaWatchEntry>>? listGate;
  @override
  Future<PageResult<MangaWatchEntry>> fetchWatchlist({
    PageCursor? cursor,
    CancellationSignal? cancellation,
  }) async {
    cursors.add(cursor);
    signals.add(cancellation);
    if (listGate != null) return listGate!.future;
    if (listError != null) throw listError!;
    return PageResult(
      items: [
        for (final id in ids)
          if (following[id] != false)
            MangaWatchEntry(
              id: id,
              title: '合成漫画系列 $id',
              artist: const Artist(id: '860100', name: '合成画师'),
              latestArtworkId: id == '860200' ? '860006' : 'other',
              publishedCount: 12,
              updatedAt: id == '860200' ? DateTime.utc(2026, 12, 6) : null,
              maskText: masked ? 'masked' : null,
            ),
      ],
      nextCursor: cursor == null ? next : laterNext,
    );
  }

  @override
  Future<MangaSeriesPage> fetchSeries(
    String id, {
    PageCursor? cursor,
    CancellationSignal? cancellation,
  }) async {
    readIds.add(id);
    signals.add(cancellation);
    if (readGate != null) return readGate!.future;
    if (verifyFailId == id && writeIds.contains(id)) {
      throw const AppFailure(AppFailureKind.network);
    }
    return MangaSeriesPage(
      series: MangaSeries(
        id: badIdentity ? 'wrong' : id,
        title: '合成漫画系列 $id',
        artist: const Artist(id: '860100', name: '合成画师'),
        watchlistAdded: unknown ? null : following[id] ?? true,
      ),
      chapters: PageResult(items: const []),
    );
  }

  @override
  Future<void> setWatching(
    String id,
    bool value, {
    CancellationSignal? cancellation,
  }) async {
    writeIds.add(id);
    writeSignals.add(cancellation);
    await writeGate?.future;
    cancellation?.throwIfCancelled();
    if (failId == id) throw const AppFailure(AppFailureKind.permissionDenied);
    following[id] = value;
    if (lostResponse) throw const AppFailure(AppFailureKind.timeout);
  }
}

class ShelfMangaLocal extends FakeMangaReadingRepository {
  final removed = <String>[];
  String? failRemoveId;
  bool failRead = false;
  Completer<void>? removeGate;
  @override
  Future<MangaReadingLibrary> read() async {
    if (failRead) throw const AppFailure(AppFailureKind.storage);
    return super.read();
  }

  @override
  Future<void> removeProgress(String id) async {
    removed.add(id);
    await removeGate?.future;
    if (failRemoveId == id) throw const AppFailure(AppFailureKind.storage);
    await super.removeProgress(id);
  }
}

class ShelfNovelLocal extends FakeNovelReadingRepository {
  final removed = <String>[];
  String? failRemoveId;
  Completer<void>? removeGate;
  Completer<NovelLibrary>? readGate;
  @override
  Future<NovelLibrary> read() => readGate?.future ?? super.read();
  @override
  Future<void> removeProgress(String id) async {
    removed.add(id);
    await removeGate?.future;
    if (failRemoveId == id) throw const AppFailure(AppFailureKind.storage);
    await super.removeProgress(id);
  }
}

class ShelfFixture {
  ShelfMangaRemote manga = ShelfMangaRemote();
  ShelfNovelRemote novels = ShelfNovelRemote();
  ShelfMangaLocal mangaLocal = ShelfMangaLocal();
  ShelfNovelLocal novelLocal = ShelfNovelLocal();
  final images = DetailImages();
  String? user = 'synthetic-user';
  int epoch = 0;
  late ProviderContainer container;
  late GoRouter router;
  final retired = <Object>[];
  bool disposed = false;
  void seed() {
    mangaLocal.library = MangaReadingLibrary(
      entries: [
        MangaReadingProgress(
          artwork: seriesArtwork(1),
          pageIndex: 7,
          pageCount: 21,
          updatedAt: DateTime.utc(2026, 12, 8, 6, 32),
        ),
        MangaReadingProgress(
          artwork: seriesArtwork(2),
          pageIndex: 2,
          pageCount: 22,
          updatedAt: DateTime.utc(2026, 12, 7, 13, 10),
        ),
      ],
    );
    novelLocal.library = NovelLibrary(
      entries: [
        NovelProgress(
          novel: nsNovel(3),
          offset: 25,
          fingerprint: 'synthetic',
          updatedAt: DateTime.utc(2026, 12, 8, 4),
        ),
      ],
    );
  }

  Future<void> mount(
    WidgetTester t, {
    ShelfTab tab = ShelfTab.novels,
    bool large = false,
    bool dark = false,
    GlobalKey? captureKey,
  }) async {
    t.view.physicalSize = large ? const Size(320, 640) : const Size(390, 844);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    container = ProviderContainer(
      overrides: [
        mangaRepositoryProvider.overrideWith((ref) => manga),
        novelRepositoryProvider.overrideWith((ref) => novels),
        mangaReadingRepositoryProvider.overrideWith((ref) => mangaLocal),
        novelReadingRepositoryProvider.overrideWith((ref) => novelLocal),
        currentUserIdProvider.overrideWith((ref) => user),
        artworkAccountScopeProvider.overrideWith(
          (ref) => ArtworkAccountScope(
            accountScope: 'synthetic-$epoch',
            accountEpoch: epoch,
          ),
        ),
        imageCacheServiceProvider.overrideWithValue(images),
      ],
    );
    router = GoRouter(
      initialLocation: '/reading?tab=${tab.name}',
      routes: [
        GoRoute(
          path: '/reading',
          builder: (_, s) => ReadingShelfPage(initialTab: tab),
        ),
        for (final path in [
          '/novels/:id/read',
          '/artworks/:id/read',
          '/novel-series/:id',
          '/manga/series/:id',
          '/novels',
          '/discover',
          '/profile',
        ])
          GoRoute(
            path: path,
            builder: (_, s) => Scaffold(body: Text('destination:${s.uri}')),
          ),
        GoRoute(
          path: '/login',
          builder: (_, s) =>
              Scaffold(body: Text('login:${s.uri.queryParameters['next']!}')),
        ),
      ],
    );
    await t.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp.router(
          routerConfig: router,
          theme: dark ? AppTheme.dark : AppTheme.light,
          debugShowCheckedModeBanner: false,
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
                textScaler: TextScaler.linear(large ? 2 : 1),
              ),
              child: child!,
            ),
          ),
        ),
      ),
    );
    if (novels.listGate != null ||
        manga.listGate != null ||
        novelLocal.readGate != null ||
        mangaLocal.readGate != null) {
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
      case 'novels':
        retired.add(novels);
        novels = ShelfNovelRemote();
        container.invalidate(novelRepositoryProvider);
      case 'manga':
        retired.add(manga);
        manga = ShelfMangaRemote();
        container.invalidate(mangaRepositoryProvider);
      case 'novelLocal':
        retired.add(novelLocal);
        novelLocal = ShelfNovelLocal();
        container.invalidate(novelReadingRepositoryProvider);
      case 'mangaLocal':
        retired.add(mangaLocal);
        mangaLocal = ShelfMangaLocal();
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
    for (final item in [manga, novels, mangaLocal, novelLocal, ...retired]) {
      if (item is ShelfNovelRemote) {
        if (item.listGate?.isCompleted == false) {
          item.listGate!.complete(PageResult(items: const []));
        }
        if (item.seriesGate?.isCompleted == false) {
          item.seriesGate!.complete(
            NovelSeriesResult(
              item.seriesValue('820100'),
              PageResult(items: const []),
            ),
          );
        }
        if (item.writeGate?.isCompleted == false) item.writeGate!.complete();
      }
      if (item is ShelfMangaRemote) {
        if (item.listGate?.isCompleted == false) {
          item.listGate!.complete(PageResult(items: const []));
        }
        if (item.readGate?.isCompleted == false) {
          item.readGate!.complete(item.page());
        }
        if (item.writeGate?.isCompleted == false) item.writeGate!.complete();
      }
      if (item is ShelfNovelLocal) {
        if (item.readGate?.isCompleted == false) {
          item.readGate!.complete(item.library);
        }
        if (item.removeGate?.isCompleted == false) item.removeGate!.complete();
      }
      if (item is ShelfMangaLocal) {
        if (item.readGate?.isCompleted == false) {
          item.readGate!.complete(item.library);
        }
        if (item.removeGate?.isCompleted == false) item.removeGate!.complete();
      }
    }
    await t.pump();
  }
}

Finder sh(String key) => find.byKey(ValueKey(key));
Future<void> shelfTap(WidgetTester t, String key) async {
  final target = sh(key);
  await Scrollable.ensureVisible(t.element(target), alignment: .5);
  await t.pump();
  await t.tap(target);
  await settleImageWidgets(t);
}

Future<ShelfFixture> mountShelf(
  WidgetTester t, {
  ShelfFixture? fixture,
  ShelfTab tab = ShelfTab.novels,
  bool large = false,
  bool dark = false,
}) async {
  final f = fixture ?? ShelfFixture();
  addTearDown(() => f.dispose(t));
  await f.mount(t, tab: tab, large: large, dark: dark);
  return f;
}

Future<void> selectShelf(WidgetTester t, List<String> keys) async {
  await shelfTap(t, 'shelf-manage');
  for (final key in keys) {
    await shelfTap(t, key);
  }
}

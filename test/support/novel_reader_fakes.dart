import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/app/theme/app_theme.dart';
import 'package:pixivo/core/errors/app_failure.dart';
import 'package:pixivo/core/network/cancellation_signal.dart';
import 'package:pixivo/core/pagination/page_cursor.dart';
import 'package:pixivo/features/artworks/application/artwork_account_scope.dart';
import 'package:pixivo/features/artworks/domain/artist.dart';
import 'package:pixivo/features/auth/application/auth_providers.dart';
import 'package:pixivo/features/novels/application/novel_providers.dart';
import 'package:pixivo/features/novels/application/novel_reading_providers.dart';
import 'package:pixivo/features/novels/data/novel_text_parser.dart';
import 'package:pixivo/features/novels/domain/novel.dart';
import 'package:pixivo/features/novels/domain/novel_reading.dart';
import 'package:pixivo/features/novels/domain/novel_repository.dart';
import 'package:pixivo/features/novels/presentation/novel_reader_page.dart';
import 'package:pixivo/l10n/generated/app_localizations.dart';

import 'image_loading.dart';
import 'novel_fakes.dart';

const readerSample =
    '[chapter:月下的车站]\n银月升起来的时候，城里的钟声刚刚敲过九下。\n她站在旧书铺的门口，手里攥着那封没有署名的信。信纸上只有一行字。\n今夜，月亮会替你打开那扇门。\n风从巷口吹来，带着纸页和灰尘的味道。她抬起头，看见屋檐上停着一只白色的鸟。\n鸟的眼睛像两颗小小的月亮。它歪了歪头，像是在等她做出决定。\n她深吸一口气，推开了那扇积满灰尘的门。门后没有书架，只有一条被月光照亮的长街。\n街的尽头，有人提着一盏灯，正慢慢地向她走来。\n[chapter:旧书铺]\n门后是另一条街。\n[newpage]\n书页中夹着一封合成的信。';

class ReaderRemote extends FakeNovelRepository {
  ReaderRemote() {
    detailValue = Novel(
      id: '810001',
      title: '月下的车站',
      author: const Artist(id: 'reader-author', name: '合成作者'),
      seriesId: '810200',
      seriesTitle: '合成旅途',
      textLength: 300,
    );
    documentValue = NovelTextParser().parse(
      '810001',
      readerSample,
      next: const NovelNeighbor(id: '810002', title: '旧书铺', viewable: true),
    );
  }
  bool bodyFail = false,
      latest = false,
      seriesFail = false,
      failAfterWatch = false;
  int seriesCalls = 0;
  Completer<NovelDocument>? bodyGate;
  AppFailure bodyFailure = const AppFailure(AppFailureKind.network);
  @override
  Future<void> setWatching(
    String id,
    bool value, {
    CancellationSignal? cancellation,
  }) async {
    await super.setWatching(id, value, cancellation: cancellation);
    if (failAfterWatch) failConfirm = true;
  }

  @override
  Future<NovelDocument> document(
    String id, {
    CancellationSignal? cancellation,
  }) async {
    documentCalls++;
    lastCancellation = cancellation;
    if (bodyGate != null) return bodyGate!.future;
    if (bodyFail) throw bodyFailure;
    return documentValue!;
  }

  @override
  Future<NovelSeriesResult> series(
    String id, {
    PageCursor? cursor,
    CancellationSignal? cancellation,
  }) async {
    seriesCalls++;
    if (seriesFail) throw const AppFailure(AppFailureKind.network);
    final result = await super.series(
      id,
      cursor: cursor,
      cancellation: cancellation,
    );
    if (!latest) return result;
    return NovelSeriesResult(
      NovelSeries(
        id: id,
        title: '合成旅途',
        watching: result.series.watching,
        latestNovelId: '810001',
        count: 5,
      ),
      result.chapters,
    );
  }
}

class ReaderLocal extends FakeNovelReadingRepository {
  bool preferenceFail = false, progressFail = false;
  int preferenceWrites = 0, progressWrites = 0;
  Completer<void>? preferenceGate, progressGate;
  final saved = <NovelProgress>[];
  @override
  Future<void> savePreferences(NovelReadingPreferences value) async {
    preferenceWrites++;
    if (preferenceGate != null) await preferenceGate!.future;
    if (preferenceFail) throw const AppFailure(AppFailureKind.storage);
    await super.savePreferences(value);
  }

  @override
  Future<void> saveProgress(NovelProgress value) async {
    progressWrites++;
    saved.add(value);
    if (progressGate != null) await progressGate!.future;
    if (progressFail) throw const AppFailure(AppFailureKind.storage);
    await super.saveProgress(value);
  }
}

class ReaderFixture {
  ReaderFixture({ReaderRemote? remote, ReaderLocal? local})
    : remote = remote ?? ReaderRemote(),
      local = local ?? ReaderLocal();
  ReaderRemote remote;
  ReaderLocal local;
  int epoch = 0;
  String? user = 'synthetic-reader';
  late ProviderContainer container;
  late GoRouter router;
  bool disposed = false;
  Future<void> mount(
    WidgetTester t, {
    Size size = const Size(390, 844),
    double scale = 1,
    double keyboard = 0,
    GlobalKey? captureKey,
  }) async {
    t.view.physicalSize = size;
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    container = ProviderContainer(
      overrides: [
        novelRepositoryProvider.overrideWith((ref) => remote),
        novelReadingRepositoryProvider.overrideWith((ref) => local),
        currentUserIdProvider.overrideWith((ref) => user),
        artworkAccountScopeProvider.overrideWith(
          (ref) => ArtworkAccountScope(
            accountScope: 'synthetic-reader-$epoch',
            accountEpoch: epoch,
          ),
        ),
      ],
    );
    router = GoRouter(
      initialLocation: '/novels/810001/read',
      routes: [
        GoRoute(
          path: '/novels/:id/read',
          builder: (_, s) => NovelReaderPage(id: s.pathParameters['id']!),
        ),
        GoRoute(
          path: '/novels/:id',
          builder: (_, s) =>
              Scaffold(body: Text('合成小说详情 ${s.pathParameters['id']}')),
        ),
        GoRoute(
          path: '/novel-series/:id',
          builder: (_, s) => const Scaffold(body: Text('合成系列详情')),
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
                viewInsets: EdgeInsets.only(bottom: keyboard),
                textScaler: TextScaler.linear(scale),
              ),
              child: child!,
            ),
          ),
        ),
      ),
    );
    if (remote.bodyGate != null) {
      await t.pump();
      await t.pump();
    } else {
      await settleImageWidgets(t);
    }
  }

  void change({
    bool account = false,
    bool userOnly = false,
    ReaderRemote? repository,
    ReaderLocal? storage,
  }) {
    if (account) {
      epoch++;
      container.invalidate(artworkAccountScopeProvider);
    }
    if (userOnly) {
      user = 'synthetic-reader-other';
      container.invalidate(currentUserIdProvider);
    }
    if (repository != null) {
      remote = repository;
      container.invalidate(novelRepositoryProvider);
    }
    if (storage != null) {
      local = storage;
      container.invalidate(novelReadingRepositoryProvider);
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

Finder readerKey(String key) => find.byKey(ValueKey(key));
Future<void> readerTap(WidgetTester t, String key) async {
  await t.ensureVisible(readerKey(key));
  await t.tap(readerKey(key));
  await settleImageWidgets(t);
}

Future<ReaderFixture> mountReader(
  WidgetTester t, {
  ReaderRemote? remote,
  ReaderLocal? local,
  Size size = const Size(390, 844),
  double scale = 1,
  double keyboard = 0,
}) async {
  final f = ReaderFixture(remote: remote, local: local);
  await f.mount(t, size: size, scale: scale, keyboard: keyboard);
  addTearDown(() => f.dispose(t));
  return f;
}

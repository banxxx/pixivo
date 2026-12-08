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
import 'package:pixivo/features/novels/application/novel_providers.dart';
import 'package:pixivo/features/novels/application/novel_reading_providers.dart';
import 'package:pixivo/features/novels/data/novel_text_parser.dart';
import 'package:pixivo/features/novels/domain/novel.dart';
import 'package:pixivo/features/novels/domain/novel_reading.dart';
import 'package:pixivo/features/novels/domain/novel_repository.dart';
import 'package:pixivo/features/novels/presentation/novel_series_page.dart';
import 'package:pixivo/features/novels/presentation/novel_reader_page.dart';
import 'package:pixivo/l10n/generated/app_localizations.dart';

import 'image_loading.dart';
import 'novel_fakes.dart';
import 'novel_detail_fakes.dart';

Novel nsNovel(int n, {bool visible = true}) => Novel(
  id: (820000 + n).toString(),
  title: '第 $n 篇 · 合成月光',
  author: const Artist(id: 'synthetic-author', name: '合成作者'),
  seriesId: '820100',
  seriesTitle: '合成月光系列',
  textLength: 12000 + n,
  visible: visible,
  cover: Uri.parse('https://synthetic.invalid/series-$n.png'),
);

class SeriesCursor implements PageCursor {
  const SeriesCursor();
}

class SeriesRemote extends FakeNovelRepository {
  List<Novel> chapters = List.generate(5, (i) => nsNovel(i + 1));
  List<Novel> later = [nsNovel(5), nsNovel(6)];
  PageCursor? next, laterNext;
  bool masked = false, watching = false, unknown = false, emptyFirst = false;
  bool failSeries = false,
      failAppend = false,
      failAfterWrite = false,
      badIdentity = false,
      wrongDetail = false;
  bool failDetail = false, bodyFail = false;
  AppFailure? seriesError;
  int? count = 12;
  String? first = '820001';
  final calls = <({PageCursor? cursor, CancellationSignal? cancellation})>[];
  final detailCalls = <({String id, CancellationSignal? cancellation})>[];
  Completer<NovelSeriesResult>? seriesGate;
  Completer<Novel>? detailGate;
  final pendingSeries = <Completer<NovelSeriesResult>>[];
  final pendingDetails = <Completer<Novel>>[];
  NovelSeriesResult result({PageCursor? cursor}) => NovelSeriesResult(
    NovelSeries(
      id: badIdentity ? 'wrong' : '820100',
      title: '合成月光系列',
      caption: novelDetailCaption,
      count: count,
      watching: unknown ? null : watching,
      firstNovelId: first,
      latestNovelId: '820012',
      masked: masked,
    ),
    PageResult(
      items: cursor == null ? chapters : later,
      nextCursor: cursor == null ? next : laterNext,
    ),
  );
  @override
  Future<NovelSeriesResult> series(
    String id, {
    PageCursor? cursor,
    CancellationSignal? cancellation,
  }) async {
    calls.add((cursor: cursor, cancellation: cancellation));
    if (seriesError != null) throw seriesError!;
    if (seriesGate != null) {
      final gate = seriesGate!;
      pendingSeries.add(gate);
      return gate.future;
    }
    if (failSeries ||
        cursor != null && failAppend ||
        failAfterWrite && writes > 0) {
      throw const AppFailure(AppFailureKind.network);
    }
    return result(cursor: cursor);
  }

  @override
  Future<Novel> detail(String id, {CancellationSignal? cancellation}) async {
    detailCalls.add((id: id, cancellation: cancellation));
    if (detailGate != null) {
      pendingDetails.add(detailGate!);
      return detailGate!.future;
    }
    if (failDetail) throw const AppFailure(AppFailureKind.network);
    return wrongDetail
        ? nsNovel(8)
        : chapters.where((n) => n.id == id).firstOrNull ??
              nsNovel(int.parse(id) - 820000);
  }

  @override
  Future<NovelDocument> document(
    String id, {
    CancellationSignal? cancellation,
  }) async {
    if (bodyFail) throw const AppFailure(AppFailureKind.network);
    return NovelTextParser().parse(
      id,
      '[chapter:第一段]\n合成开头。\n[chapter:第二段]\n合成中段。\n[chapter:第三段]\n合成结尾。',
    );
  }

  @override
  Future<void> setWatching(
    String id,
    bool value, {
    CancellationSignal? cancellation,
  }) async {
    writes++;
    if (writeGate != null) await writeGate!.future;
    cancellation?.throwIfCancelled();
    if (failWrite) throw const AppFailure(AppFailureKind.permissionDenied);
    watching = value;
    if (loseResponse) throw const AppFailure(AppFailureKind.timeout);
  }

  void completePending() {
    for (final gate in pendingSeries) {
      if (!gate.isCompleted) gate.complete(result());
    }
    for (final gate in pendingDetails) {
      if (!gate.isCompleted) gate.complete(nsNovel(1));
    }
    if (writeGate != null && !writeGate!.isCompleted) writeGate!.complete();
  }
}

class SeriesFixture {
  SeriesRemote remote = SeriesRemote();
  FakeNovelReadingRepository local = FakeNovelReadingRepository();
  final retired = <SeriesRemote>[];
  final images = DetailImages();
  String? user = 'synthetic-user';
  int epoch = 0;
  late ProviderContainer container;
  late GoRouter router;
  bool disposed = false;
  Future<void> mount(
    WidgetTester t, {
    bool large = false,
    bool dark = false,
    GlobalKey? captureKey,
    bool realReader = false,
    String location = '/novel-series/820100',
  }) async {
    t.view.physicalSize = large ? const Size(320, 640) : const Size(390, 844);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    container = ProviderContainer(
      overrides: [
        novelRepositoryProvider.overrideWith((ref) => remote),
        novelReadingRepositoryProvider.overrideWith((ref) => local),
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
      initialLocation: location,
      routes: [
        GoRoute(
          path: '/novel-series/:id',
          builder: (_, s) => NovelSeriesPage(id: s.pathParameters['id']!),
        ),
        GoRoute(
          path: '/novels/:id/read',
          builder: (_, s) => realReader
              ? NovelReaderPage(
                  id: s.pathParameters['id']!,
                  fromStart: s.uri.queryParameters['start'] == '1',
                )
              : Scaffold(
                  body: Text(
                    'reader:${s.pathParameters['id']!}:${s.uri.queryParameters['start'] ?? 'resume'}',
                  ),
                ),
        ),
        GoRoute(
          path: '/novels',
          builder: (_, s) =>
              const Scaffold(body: Text('synthetic recommendations')),
        ),
        GoRoute(
          path: '/login',
          builder: (_, s) => Scaffold(
            body: Text(
              'synthetic-login:${s.uri.queryParameters['next'] ?? ''}',
            ),
          ),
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
    if (remote.seriesGate != null) {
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
        retired.add(remote);
        remote = SeriesRemote();
        container.invalidate(novelRepositoryProvider);
      case 'local':
        local = FakeNovelReadingRepository();
        container.invalidate(novelReadingRepositoryProvider);
    }
  }

  void seedProgress({bool completed = false, int chapter = 3}) {
    local.library = NovelLibrary(
      entries: [
        NovelProgress(
          novel: nsNovel(chapter),
          offset: 25,
          fingerprint: 'synthetic-fingerprint',
          updatedAt: DateTime.utc(2026, 12, 8),
          completed: completed,
        ),
      ],
    );
  }

  Future<void> dispose(WidgetTester t) async {
    if (disposed) return;
    disposed = true;
    await t.pumpWidget(const SizedBox.shrink());
    await t.pump();
    router.dispose();
    container.dispose();
    for (final r in [remote, ...retired]) {
      r.completePending();
    }
    await t.pump();
  }
}

Finder ns(String key) => find.byKey(ValueKey(key));
Future<void> nsTap(WidgetTester t, String key) async {
  await Scrollable.ensureVisible(t.element(ns(key)), alignment: .5);
  await t.pump();
  await t.tap(ns(key));
  await settleImageWidgets(t);
}

Future<SeriesFixture> mountSeries(
  WidgetTester t, {
  SeriesFixture? fixture,
  bool large = false,
  bool dark = false,
  bool realReader = false,
}) async {
  final f = fixture ?? SeriesFixture();
  await f.mount(t, large: large, dark: dark, realReader: realReader);
  addTearDown(() => f.dispose(t));
  return f;
}

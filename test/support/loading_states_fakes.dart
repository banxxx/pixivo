import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/app/theme/app_theme.dart';
import 'package:pixivo/app/widgets/app_shell.dart';
import 'package:pixivo/core/errors/app_failure.dart';
import 'package:pixivo/core/images/image_cache_service_provider.dart';
import 'package:pixivo/core/network/cancellation_signal.dart';
import 'package:pixivo/core/pagination/page_cursor.dart';
import 'package:pixivo/core/pagination/page_result.dart';
import 'package:pixivo/features/artworks/application/artwork_account_scope.dart';
import 'package:pixivo/features/artworks/application/artwork_providers.dart';
import 'package:pixivo/features/artworks/data/demo_artwork_repository.dart';
import 'package:pixivo/features/artworks/domain/artwork.dart';
import 'package:pixivo/features/artworks/domain/feed_query.dart';
import 'package:pixivo/features/auth/application/auth_providers.dart';
import 'package:pixivo/features/content_control/application/content_control_providers.dart';
import 'package:pixivo/features/discover/application/discovery_providers.dart';
import 'package:pixivo/features/discover/domain/discovery_repository.dart';
import 'package:pixivo/features/history/application/history_controller.dart';
import 'package:pixivo/features/home/presentation/home_page.dart';
import 'package:pixivo/features/novels/application/novel_link_actions_provider.dart';
import 'package:pixivo/features/novels/application/novel_providers.dart';
import 'package:pixivo/features/novels/application/novel_reading_providers.dart';
import 'package:pixivo/features/novels/domain/novel.dart';
import 'package:pixivo/features/novels/domain/novel_repository.dart';
import 'package:pixivo/features/novels/presentation/novel_detail_page.dart';
import 'package:pixivo/features/novels/presentation/novel_recommendations_page.dart';
import 'package:pixivo/features/settings/application/app_preferences_provider.dart';
import 'package:pixivo/features/settings/application/bookmark_preferences.dart';
import 'package:pixivo/l10n/app_strings.dart';

import 'content_fakes.dart';
import 'image_loading.dart';
import 'novel_detail_fakes.dart';
import 'novel_fakes.dart';

const loadingQuery = NovelQuery();

class LoadingCursor implements PageCursor {
  const LoadingCursor();
}

class LoadingDiscovery implements DiscoveryRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnsupportedError('Unexpected synthetic discovery request');
}

class LoadingNovels extends DetailRemote {
  final calls =
      <({NovelQuery query, PageCursor? cursor, CancellationSignal? signal})>[];
  final cursor = const LoadingCursor();
  List<Novel> recommended = [
    for (var i = 0; i < 4; i++)
      detailSample(
        id: '${810001 + i}',
        title: ['第 3 章 · 银月之下', '月落之城', '夜行手记', '纸月'][i],
      ),
  ];
  List<Novel> appended = [
    detailSample(id: '810004'),
    detailSample(id: '810005', title: '新的旅途'),
  ];
  bool hasMore = false, loop = false, failRecommended = false;
  Completer<PageResult<Novel>>? recommendationGate, appendGate, othersGate;
  Completer<NovelSeriesResult>? seriesGate;
  final pageGates = <Completer<PageResult<Novel>>>{};
  final seriesSignals = <CancellationSignal?>[];

  @override
  Future<PageResult<Novel>> fetch(
    NovelQuery query, {
    PageCursor? cursor,
    CancellationSignal? cancellation,
  }) async {
    calls.add((query: query, cursor: cursor, signal: cancellation));
    final gate = query.kind == NovelFeedKind.artist
        ? othersGate
        : cursor == null
        ? recommendationGate
        : appendGate;
    if (gate != null) {
      pageGates.add(gate);
      return gate.future;
    }
    if (query.kind == NovelFeedKind.artist) {
      if (failFeed) throw const AppFailure(AppFailureKind.network);
      return PageResult(items: novels);
    }
    if (failRecommended || cursor != null && failMore) {
      throw const AppFailure(AppFailureKind.network);
    }
    return PageResult(
      items: cursor == null ? recommended : appended,
      nextCursor: hasMore && (cursor == null || loop) ? this.cursor : null,
    );
  }

  @override
  Future<NovelSeriesResult> series(
    String id, {
    PageCursor? cursor,
    CancellationSignal? cancellation,
  }) {
    seriesSignals.add(cancellation);
    return seriesGate?.future ??
        super.series(id, cursor: cursor, cancellation: cancellation);
  }

  void closePending() {
    for (final p in pageGates) {
      if (!p.isCompleted) p.complete(PageResult(items: []));
    }
    if (detailGate case final gate? when !gate.isCompleted) {
      gate.complete(detailSample());
    }
    if (seriesGate case final gate? when !gate.isCompleted) {
      gate.complete(
        NovelSeriesResult(
          const NovelSeries(id: '810200', title: '合成旅途'),
          PageResult(items: []),
        ),
      );
    }
  }
}

class LoadingArtworks extends DemoArtworkRepository {
  LoadingArtworks() : super(details: []);
  Completer<PageResult<Artwork>>? gate;
  int calls = 0;
  @override
  Future<PageResult<Artwork>> fetchFeed(
    FeedQuery query, {
    PageCursor? cursor,
    CancellationSignal? cancellation,
  }) {
    calls++;
    return gate?.future ?? Future.value(PageResult(items: []));
  }
}

/// No production entry point, native plugin, private file, account or network.
class LoadingFixture {
  LoadingFixture({LoadingNovels? remote}) : remote = remote ?? LoadingNovels();
  LoadingNovels remote;
  final retired = <LoadingNovels>[];
  final artworks = LoadingArtworks();
  final images = DetailImages();
  final local = FakeNovelReadingRepository();
  final controls = SyntheticContentControls();
  final preferences = DetailPreferenceStore();
  int epoch = 1;
  String user = 'synthetic-loading';
  late ProviderContainer container;
  late GoRouter router;
  bool disposed = false;

  Future<void> mount(
    WidgetTester t, {
    String route = '/novels/recommended',
    bool dark = false,
    bool large = false,
    bool reduceMotion = true,
    GlobalKey? captureKey,
  }) async {
    t.view.devicePixelRatio = 1;
    t.view.physicalSize = large ? const Size(320, 700) : const Size(390, 844);
    t.view.padding = const FakeViewPadding(top: 44, bottom: 34);
    t.view.viewPadding = const FakeViewPadding(top: 44, bottom: 34);
    container = ProviderContainer(
      overrides: [
        novelRepositoryProvider.overrideWith((ref) => remote),
        novelReadingRepositoryProvider.overrideWithValue(local),
        novelLinkActionsProvider.overrideWithValue(null),
        artworkRepositoryProvider.overrideWithValue(artworks),
        artworkAccountScopeProvider.overrideWith(
          (ref) => ArtworkAccountScope(
            accountScope: 'synthetic-$epoch',
            accountEpoch: epoch,
          ),
        ),
        currentUserIdProvider.overrideWith((ref) => user),
        authSessionManagerProvider.overrideWithValue(null),
        imageCacheServiceProvider.overrideWithValue(images),
        contentControlsRepositoryProvider.overrideWithValue(controls),
        bookmarkPreferencesRepositoryProvider.overrideWithValue(preferences),
        appPreferencesRepositoryProvider.overrideWithValue(null),
        historyRepositoryProvider.overrideWithValue(null),
        historyRecordingAllowedProvider.overrideWithValue(false),
        trendingTagsProvider.overrideWith((ref) async => []),
        discoveryRepositoryProvider.overrideWithValue(LoadingDiscovery()),
        networkAccessProvider.overrideWith((ref) => const Stream.empty()),
      ],
    );
    router = GoRouter(
      initialLocation: route,
      routes: [
        StatefulShellRoute.indexedStack(
          builder: (_, _, shell) => AppShell(navigationShell: shell),
          branches: [
            StatefulShellBranch(
              routes: [
                GoRoute(path: '/home', builder: (_, _) => const HomePage()),
              ],
            ),
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: '/discover',
                  builder: (_, _) =>
                      const Scaffold(body: Text('synthetic discover')),
                ),
              ],
            ),
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: '/profile',
                  builder: (_, _) =>
                      const Scaffold(body: Text('synthetic profile')),
                ),
              ],
            ),
          ],
        ),
        GoRoute(
          path: '/novels/recommended',
          builder: (_, _) => const NovelRecommendationsPage(),
        ),
        GoRoute(
          path: '/novels/:id',
          builder: (_, s) => NovelDetailPage(id: s.pathParameters['id']!),
        ),
        GoRoute(
          path: '/novels/:id/read',
          builder: (_, _) => const Scaffold(body: Text('synthetic reader')),
        ),
        GoRoute(
          path: '/novels',
          builder: (_, _) =>
              const Scaffold(body: Text('synthetic novel discovery')),
        ),
        GoRoute(
          path: '/search',
          builder: (_, _) => const Scaffold(body: Text('synthetic search')),
        ),
        GoRoute(
          path: '/rankings',
          builder: (_, _) => const Scaffold(body: Text('synthetic rankings')),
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
          locale: const Locale('zh'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: const [
            AppLocalizations.delegate,
            ...GlobalMaterialLocalizations.delegates,
          ],
          builder: (context, child) => RepaintBoundary(
            key: captureKey,
            child: MediaQuery(
              data: MediaQuery.of(context).copyWith(
                textScaler: TextScaler.linear(large ? 2 : 1),
                disableAnimations: reduceMotion,
              ),
              child: child!,
            ),
          ),
        ),
      ),
    );
    await loadingPump(t);
  }

  void change(String identity) {
    switch (identity) {
      case 'account':
        epoch++;
        container.invalidate(artworkAccountScopeProvider);
      case 'user':
        user = 'synthetic-next';
        container.invalidate(currentUserIdProvider);
      case 'repository':
        retired.add(remote);
        remote = LoadingNovels();
        container.invalidate(novelRepositoryProvider);
    }
  }

  Future<void> dispose(WidgetTester t) async {
    if (disposed) return;
    disposed = true;
    await t.pumpWidget(const SizedBox.shrink());
    await t.pump();
    router.dispose();
    container.dispose();
    for (final r in [remote, ...retired]) {
      r.closePending();
    }
    if (artworks.gate case final gate? when !gate.isCompleted) {
      gate.complete(PageResult(items: []));
    }
    await t.pump();
    t.view.reset();
  }
}

Finder ls(String key) => find.byKey(ValueKey(key));
Future<void> loadingPump(WidgetTester t) async {
  await t.pump();
  await t.pump();
  await waitForRenderedImages(t, allowErrors: true);
  await t.pump(const Duration(milliseconds: 200));
}

Future<LoadingFixture> mountLoading(
  WidgetTester t, {
  LoadingFixture? fixture,
  String route = '/novels/recommended',
  bool dark = false,
  bool large = false,
}) async {
  final f = fixture ?? LoadingFixture();
  await f.mount(t, route: route, dark: dark, large: large);
  addTearDown(() => f.dispose(t));
  return f;
}

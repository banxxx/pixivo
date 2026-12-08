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
import 'package:pixivo/features/artworks/domain/artist.dart';
import 'package:pixivo/features/artworks/domain/feed_query.dart';
import 'package:pixivo/features/auth/application/auth_providers.dart';
import 'package:pixivo/features/discover/application/discovery_providers.dart';
import 'package:pixivo/features/history/application/history_controller.dart';
import 'package:pixivo/features/novels/application/novel_providers.dart';
import 'package:pixivo/features/novels/domain/novel.dart';
import 'package:pixivo/features/novels/presentation/novel_browse_page.dart';
import 'package:pixivo/features/novels/presentation/novel_ranking_page.dart';
import 'package:pixivo/features/novels/presentation/novel_recommendations_page.dart';
import 'package:pixivo/features/search/presentation/search_page.dart';
import 'package:pixivo/features/tags/presentation/tag_detail_page.dart';
import 'package:pixivo/l10n/generated/app_localizations.dart';

import 'novel_fakes.dart';
import 'novel_detail_fakes.dart' show DetailImages;
import 'image_loading.dart';

Novel discoveryNovel(int i, {bool visible = true, bool metadata = true}) =>
    Novel(
      id: '${840000 + i}',
      title: '合成小说 $i',
      author: const Artist(id: '840100', name: '合成作者'),
      cover: metadata
          ? Uri.parse('https://synthetic.invalid/discovery/$i.png')
          : null,
      tags: metadata ? ['奇幻', '银月'] : [],
      textLength: metadata ? 12000 + i * 100 : null,
      bookmarkCount: metadata ? 2400 - i * 10 : null,
      visible: visible,
    );

class DiscoveryCursor implements PageCursor {
  const DiscoveryCursor();
}

class DiscoveryRemote extends FakeNovelRepository {
  List<Novel> recommended = [for (var i = 1; i <= 5; i++) discoveryNovel(i)];
  List<Novel> weekly = [for (var i = 11; i <= 16; i++) discoveryNovel(i)];
  List<Novel> results = [for (var i = 21; i <= 25; i++) discoveryNovel(i)];
  List<Novel> appended = [discoveryNovel(5), discoveryNovel(6)];
  final calls =
      <({NovelQuery query, PageCursor? cursor, CancellationSignal? signal})>[];
  final failed = <NovelFeedKind>{};
  bool failMore = false, hasMore = false, loop = false;
  final cursor = const DiscoveryCursor();
  final gates = <NovelFeedKind, Completer<PageResult<Novel>>>{};
  Completer<PageResult<Novel>>? moreGate;
  final pending = <Completer<PageResult<Novel>>>{};
  @override
  Future<PageResult<Novel>> fetch(
    NovelQuery q, {
    PageCursor? cursor,
    CancellationSignal? cancellation,
  }) async {
    calls.add((query: q, cursor: cursor, signal: cancellation));
    final gate = cursor != null ? moreGate : gates[q.kind];
    if (gate != null) {
      pending.add(gate);
      return gate.future;
    }
    if (failed.contains(q.kind) || cursor != null && failMore) {
      throw const AppFailure(AppFailureKind.network);
    }
    return PageResult(
      items: cursor != null
          ? appended
          : switch (q.kind) {
              NovelFeedKind.recommended => recommended,
              NovelFeedKind.ranking => weekly,
              _ => results,
            },
      nextCursor:
          hasMore && q.kind != NovelFeedKind.ranking && (cursor == null || loop)
          ? this.cursor
          : null,
    );
  }

  void completePending() {
    for (final p in pending) {
      if (!p.isCompleted) p.complete(PageResult(items: []));
    }
  }

  List<NovelQuery> queries(NovelFeedKind kind) =>
      calls.where((c) => c.query.kind == kind).map((c) => c.query).toList();
}

class DiscoveryArtworks extends DemoArtworkRepository {
  DiscoveryArtworks() : super(details: []);
  int calls = 0;
  @override
  Future<PageResult<Artwork>> fetchFeed(
    FeedQuery query, {
    PageCursor? cursor,
    CancellationSignal? cancellation,
  }) async {
    calls++;
    return PageResult(items: []);
  }
}

class DiscoveryFixture {
  DiscoveryFixture({DiscoveryRemote? remote})
    : remote = remote ?? DiscoveryRemote();
  DiscoveryRemote remote;
  final images = DetailImages();
  final artworks = DiscoveryArtworks();
  final retired = <DiscoveryRemote>[];
  String? user = 'synthetic-user';
  int epoch = 0;
  late ProviderContainer container;
  late GoRouter router;
  bool disposed = false;
  Future<void> mount(
    WidgetTester t, {
    String location = '/novels',
    bool large = false,
    bool dark = false,
    GlobalKey? captureKey,
  }) async {
    t.view.physicalSize = large ? const Size(320, 640) : const Size(390, 844);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    container = ProviderContainer(
      overrides: [
        novelRepositoryProvider.overrideWith((ref) => remote),
        currentUserIdProvider.overrideWith((ref) => user),
        artworkAccountScopeProvider.overrideWith(
          (ref) => ArtworkAccountScope(
            accountScope: 'synthetic-$epoch',
            accountEpoch: epoch,
          ),
        ),
        artworkRepositoryProvider.overrideWithValue(artworks),
        imageCacheServiceProvider.overrideWithValue(images),
        historyRepositoryProvider.overrideWithValue(null),
        historyRecordingAllowedProvider.overrideWithValue(false),
        trendingTagsProvider.overrideWith((ref) async => []),
      ],
    );
    router = GoRouter(
      initialLocation: location,
      routes: [
        GoRoute(path: '/novels', builder: (_, s) => const NovelBrowsePage()),
        GoRoute(
          path: '/novels/recommended',
          builder: (_, s) => const NovelRecommendationsPage(),
        ),
        GoRoute(
          path: '/novels/rankings',
          builder: (_, s) => NovelRankingPage(
            initialRanking: s.uri.queryParameters['mode'] == 'week'
                ? NovelRanking.week
                : NovelRanking.day,
          ),
        ),
        GoRoute(
          path: '/novels/bookmarks',
          builder: (_, s) => const Scaffold(body: Text('synthetic bookmarks')),
        ),
        GoRoute(
          path: '/novels/:id',
          builder: (_, s) =>
              Scaffold(body: Text('novel:${s.pathParameters['id']}')),
        ),
        GoRoute(
          path: '/search',
          builder: (_, s) => SearchPage(
            initialWord: s.uri.queryParameters['word'] ?? '',
            initialNovels: s.uri.queryParameters['type'] == 'novel',
          ),
        ),
        GoRoute(
          path: '/tags',
          builder: (_, s) => TagDetailPage(
            tag: s.uri.queryParameters['name'] ?? '',
            initialNovels: s.uri.queryParameters['type'] == 'novel',
          ),
        ),
        GoRoute(
          path: '/reading',
          builder: (_, s) => const Scaffold(body: Text('synthetic shelf')),
        ),
        GoRoute(
          path: '/discover',
          builder: (_, s) => const Scaffold(body: Text('synthetic discover')),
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
    if (remote.gates.isNotEmpty) {
      await t.pump();
      await t.pump();
      await waitForRenderedImages(t, allowErrors: true);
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
        remote = DiscoveryRemote();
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
      r.completePending();
    }
    await t.pump();
  }
}

Finder nd(String key) => find.byKey(ValueKey(key));
Future<void> ndTap(WidgetTester t, String key) async {
  await t.ensureVisible(nd(key));
  await t.tap(nd(key));
  await settleImageWidgets(t);
}

Future<DiscoveryFixture> mountDiscovery(
  WidgetTester t, {
  DiscoveryFixture? fixture,
  String location = '/novels',
  bool large = false,
  bool dark = false,
}) async {
  final f = fixture ?? DiscoveryFixture();
  await f.mount(t, location: location, large: large, dark: dark);
  addTearDown(() => f.dispose(t));
  return f;
}

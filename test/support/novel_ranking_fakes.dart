import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/app/theme/app_theme.dart';
import 'package:pixivo/core/errors/app_failure.dart';
import 'package:pixivo/core/images/image_cache_service_provider.dart';
import 'package:pixivo/core/network/cancellation_signal.dart';
import 'package:pixivo/core/network/rate_limit_clock.dart';
import 'package:pixivo/core/pagination/page_cursor.dart';
import 'package:pixivo/core/pagination/page_result.dart';
import 'package:pixivo/features/artworks/application/artwork_account_scope.dart';
import 'package:pixivo/features/artworks/domain/artist.dart';
import 'package:pixivo/features/auth/application/auth_providers.dart';
import 'package:pixivo/features/discover/application/ranking_date.dart';
import 'package:pixivo/features/novels/application/novel_providers.dart';
import 'package:pixivo/features/novels/domain/novel.dart';
import 'package:pixivo/features/novels/presentation/novel_browse_page.dart';
import 'package:pixivo/features/novels/presentation/novel_ranking_page.dart';
import 'package:pixivo/l10n/generated/app_localizations.dart';

import 'novel_fakes.dart';
import 'novel_detail_fakes.dart' show DetailImages;
import 'image_loading.dart';

Novel rankNovel(int i, {bool visible = true, bool metadata = true}) => Novel(
  id: '${830000 + i}',
  title: '合成榜单小说 $i',
  author: const Artist(id: '830100', name: '合成作者'),
  cover: metadata
      ? Uri.parse('https://synthetic.invalid/ranking/$i.png')
      : null,
  tags: ['合成标签'],
  textLength: metadata ? 12000 + i * 100 : null,
  bookmarkCount: metadata ? 2400 - i * 100 : null,
  visible: visible,
);

class RankCursor implements PageCursor {
  const RankCursor();
}

class RankingRemote extends FakeNovelRepository {
  List<Novel> rows = [for (var i = 1; i <= 7; i++) rankNovel(i)];
  List<Novel> moreRows = [rankNovel(7), rankNovel(8)];
  bool fail = false, failMore = false, hasMore = false, loop = false;
  final queries = <NovelQuery>[];
  final cursors = <PageCursor?>[];
  final signals = <CancellationSignal?>[];
  final cursor = const RankCursor();
  Completer<PageResult<Novel>>? gate;
  @override
  Future<PageResult<Novel>> fetch(
    NovelQuery q, {
    PageCursor? cursor,
    CancellationSignal? cancellation,
  }) async {
    queries.add(q);
    cursors.add(cursor);
    signals.add(cancellation);
    if (gate != null) return gate!.future;
    if (fail || cursor != null && failMore) {
      throw const AppFailure(AppFailureKind.network);
    }
    return PageResult(
      items: cursor == null ? rows : moreRows,
      nextCursor: hasMore && (cursor == null || loop) ? this.cursor : null,
    );
  }
}

class RankingFixture {
  RankingFixture({RankingRemote? remote}) : remote = remote ?? RankingRemote();
  RankingRemote remote;
  String? user = 'synthetic-user';
  int epoch = 0;
  DateTime now = DateTime.utc(2026, 12, 7, 23);
  late ProviderContainer container;
  late GoRouter router;
  bool disposed = false;
  Future<void> mount(
    WidgetTester t, {
    NovelRanking mode = NovelRanking.day,
    String? date,
    bool large = false,
    bool browse = false,
    GlobalKey? captureKey,
    bool dark = false,
  }) async {
    t.view.physicalSize = large ? const Size(320, 640) : const Size(390, 844);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    container = ProviderContainer(
      overrides: [
        rateLimitClockProvider.overrideWithValue(() => now),
        novelRepositoryProvider.overrideWith((ref) => remote),
        currentUserIdProvider.overrideWith((ref) => user),
        artworkAccountScopeProvider.overrideWith(
          (ref) => ArtworkAccountScope(
            accountScope: 'synthetic-$epoch',
            accountEpoch: epoch,
          ),
        ),
        imageCacheServiceProvider.overrideWithValue(DetailImages()),
        rankingClockProvider.overrideWith(
          (ref) =>
              () => now,
        ),
      ],
    );
    router = GoRouter(
      initialLocation: browse ? '/novels' : '/novels/rankings',
      routes: [
        GoRoute(path: '/novels', builder: (_, s) => const NovelBrowsePage()),
        GoRoute(
          path: '/novels/rankings',
          builder: (_, s) =>
              NovelRankingPage(initialRanking: mode, initialDate: date),
        ),
        GoRoute(
          path: '/novels/:id',
          builder: (_, s) =>
              Scaffold(body: Text('novel:${s.pathParameters['id']}')),
        ),
        GoRoute(
          path: '/reading',
          builder: (_, s) => const Scaffold(body: Text('synthetic shelf')),
        ),
        GoRoute(
          path: '/novels/bookmarks',
          builder: (_, s) => const Scaffold(body: Text('synthetic bookmarks')),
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
    if (remote.gate != null) {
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
        remote = RankingRemote();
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
  }

  NovelQuery get query => remote.queries.last;
}

Finder nr(String key) => find.byKey(ValueKey(key));
Future<void> nrTap(WidgetTester t, String key) async {
  await t.ensureVisible(nr(key));
  await t.tap(nr(key));
  await settleImageWidgets(t);
}

Future<RankingFixture> mountRanking(
  WidgetTester t, {
  RankingFixture? fixture,
  NovelRanking mode = NovelRanking.day,
  String? date,
  bool large = false,
  bool browse = false,
}) async {
  final f = fixture ?? RankingFixture();
  await f.mount(t, mode: mode, date: date, large: large, browse: browse);
  addTearDown(() => f.dispose(t));
  return f;
}

import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:image/image.dart' as img;
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/app/theme/app_theme.dart';
import 'package:pixivo/core/errors/app_failure.dart';
import 'package:pixivo/core/images/image_cache_service.dart';
import 'package:pixivo/core/images/image_cache_service_provider.dart';
import 'package:pixivo/core/network/cancellation_signal.dart';
import 'package:pixivo/core/pagination/page_cursor.dart';
import 'package:pixivo/core/pagination/page_result.dart';
import 'package:pixivo/features/artworks/application/artwork_account_scope.dart';
import 'package:pixivo/features/artworks/domain/artist.dart';
import 'package:pixivo/features/artworks/domain/bookmark_detail.dart';
import 'package:pixivo/features/artworks/domain/bookmark_visibility.dart';
import 'package:pixivo/features/auth/application/auth_providers.dart';
import 'package:pixivo/features/novels/application/novel_link_actions_provider.dart';
import 'package:pixivo/features/novels/application/novel_providers.dart';
import 'package:pixivo/features/novels/application/novel_reading_providers.dart';
import 'package:pixivo/features/novels/domain/novel.dart';
import 'package:pixivo/features/novels/domain/novel_link_actions.dart';
import 'package:pixivo/features/novels/domain/novel_repository.dart';
import 'package:pixivo/features/novels/presentation/novel_detail_page.dart';
import 'package:pixivo/features/settings/application/bookmark_preferences.dart';
import 'package:pixivo/features/settings/domain/bookmark_preferences_repository.dart';
import 'package:pixivo/l10n/generated/app_localizations.dart';

import 'image_loading.dart';
import 'novel_fakes.dart';

const novelDetailCaption =
    '银月升起时，旧书铺的门会为持信人打开。她带着一封没有署名的信，走进了一个被月光藏起来的城市。\n\n信上的线索，指向城里唯一不会报时的钟楼。\n\n本文为虚构作品，感谢阅读。';
Novel detailSample({
  String id = '810001',
  String title = '银月纪事',
  bool visible = true,
  bool author = true,
  bool series = true,
}) => Novel(
  id: id,
  title: title,
  caption: novelDetailCaption,
  author: Artist(id: author ? '810100' : null, name: '合成作者'),
  cover: Uri.parse('https://synthetic.invalid/novel/$id.png'),
  tags: ['奇幻', '银月', '连载'],
  textLength: 11000,
  bookmarkCount: 2400,
  createdAt: DateTime.utc(2026, 12, 6),
  seriesId: series ? '810200' : null,
  seriesTitle: series ? '合成旅途' : null,
  isBookmarked: false,
  visible: visible,
);

class DetailCursor implements PageCursor {
  const DetailCursor();
}

class DetailRemote extends FakeNovelRepository {
  DetailRemote() {
    detailValue = detailSample();
  }
  AppFailure? detailError;
  bool failSeries = false,
      maskedSeries = false,
      watching = false,
      failFeed = false,
      failMore = false,
      confirmAfterWrite = false;
  int detailCalls = 0, seriesCalls = 0, feedCalls = 0;
  final queries = <NovelQuery>[];
  Completer<Novel>? detailGate;
  Completer<BookmarkDetail>? bookmarkGate;
  @override
  Future<BookmarkDetail> bookmarkDetail(
    String id, {
    CancellationSignal? cancellation,
  }) =>
      bookmarkGate?.future ??
      super.bookmarkDetail(id, cancellation: cancellation);
  final novels = [
    detailSample(),
    detailSample(id: '810002', title: '银色序曲'),
    detailSample(id: '810003', title: '月下的约定'),
    detailSample(id: '810004', title: '旧书铺'),
    detailSample(id: '810005', title: '月落之城'),
  ];
  @override
  Future<Novel> detail(String id, {CancellationSignal? cancellation}) async {
    detailCalls++;
    lastCancellation = cancellation;
    if (detailGate != null) return detailGate!.future;
    if (detailError != null) throw detailError!;
    return detailValue!;
  }

  @override
  Future<PageResult<Novel>> fetch(
    NovelQuery query, {
    PageCursor? cursor,
    CancellationSignal? cancellation,
  }) async {
    feedCalls++;
    queries.add(query);
    lastCancellation = cancellation;
    if (feedGate != null) return feedGate!.future;
    if (failFeed || cursor != null && failMore) {
      throw const AppFailure(AppFailureKind.network);
    }
    return PageResult(
      items: cursor == null ? novels.take(4).toList() : novels.skip(4).toList(),
      nextCursor: cursor == null ? const DetailCursor() : null,
    );
  }

  @override
  Future<NovelSeriesResult> series(
    String id, {
    PageCursor? cursor,
    CancellationSignal? cancellation,
  }) async {
    seriesCalls++;
    if (failSeries) throw const AppFailure(AppFailureKind.network);
    return NovelSeriesResult(
      NovelSeries(
        id: id,
        title: '合成旅途',
        count: 5,
        latestNovelId: '810005',
        watching: watching,
        masked: maskedSeries,
      ),
      PageResult(
        items: novels.take(3).toList(),
        nextCursor: const DetailCursor(),
      ),
    );
  }

  @override
  Future<void> bookmark(
    String id,
    bool value, {
    BookmarkVisibility visibility = BookmarkVisibility.public,
    List<String> tags = const [],
    CancellationSignal? cancellation,
  }) async {
    await super.bookmark(
      id,
      value,
      visibility: visibility,
      tags: tags,
      cancellation: cancellation,
    );
    if (confirmAfterWrite) failConfirm = true;
  }
}

class DetailLinks implements NovelLinkActions {
  int shares = 0, copies = 0, opens = 0;
  String? lastId;
  bool fail = false;
  Completer<NovelShareOutcome>? gate;
  @override
  Future<NovelShareOutcome> share(
    String id, {
    required NovelShareOrigin origin,
  }) async {
    shares++;
    lastId = id;
    if (gate != null) return gate!.future;
    if (fail) throw StateError('synthetic');
    return NovelShareOutcome.dismissed;
  }

  @override
  Future<void> copyLink(String id) async {
    copies++;
    lastId = id;
    if (fail) throw StateError('synthetic');
  }

  @override
  Future<bool> open(String id) async {
    opens++;
    lastId = id;
    return !fail;
  }
}

class DetailPreferenceStore implements BookmarkPreferencesRepository {
  bool fail = false;
  int writes = 0;
  BookmarkVisibility? value;
  @override
  Future<BookmarkVisibility?> readVisibility(String scope) async => value;
  @override
  Future<void> writeVisibility(
    String scope,
    BookmarkVisibility visibility,
  ) async {
    writes++;
    if (fail) throw StateError('synthetic');
    value = visibility;
  }
}

class DetailImages implements ImageCacheService {
  DetailImages() {
    final canvas = img.Image(width: 96, height: 128);
    img.fill(canvas, color: img.ColorRgb8(39, 54, 79));
    img.fillCircle(
      canvas,
      x: 68,
      y: 32,
      radius: 18,
      color: img.ColorRgb8(237, 219, 165),
    );
    img.fillRect(
      canvas,
      x1: 12,
      y1: 83,
      x2: 84,
      y2: 114,
      color: img.ColorRgb8(176, 145, 115),
    );
    img.drawLine(
      canvas,
      x1: 48,
      y1: 84,
      x2: 48,
      y2: 114,
      color: img.ColorRgb8(237, 219, 165),
      thickness: 2,
    );
    bytes = Uint8List.fromList(img.encodePng(canvas));
  }
  late final Uint8List bytes;
  final loaded = <Uri>[];
  @override
  bool get isClosed => false;
  @override
  ImageProvider imageProvider(Uri uri, {int? decodeWidth}) {
    loaded.add(uri);
    return MemoryImage(bytes);
  }

  @override
  String cacheKey(Uri uri) => uri.toString();
  @override
  Future<void> evict(Uri uri) async {}
  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnsupportedError('Unexpected synthetic image call');
}

class DetailFixture {
  DetailFixture({
    DetailRemote? remote,
    DetailLinks? links,
    DetailPreferenceStore? preferences,
    this.user = 'synthetic-user',
  }) : remote = remote ?? DetailRemote(),
       links = links ?? DetailLinks(),
       preferences = preferences ?? DetailPreferenceStore();
  DetailRemote remote;
  DetailLinks links;
  DetailPreferenceStore preferences;
  final local = FakeNovelReadingRepository();
  final images = DetailImages();
  String? user;
  int epoch = 0;
  late ProviderContainer container;
  late GoRouter router;
  bool disposed = false;
  Future<void> mount(
    WidgetTester t, {
    Size size = const Size(390, 844),
    double scale = 1,
    double keyboard = 0,
    GlobalKey? captureKey,
    bool fromRecommendations = false,
  }) async {
    t.view.physicalSize = size;
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    container = ProviderContainer(
      overrides: [
        novelRepositoryProvider.overrideWith((ref) => remote),
        novelReadingRepositoryProvider.overrideWithValue(local),
        novelLinkActionsProvider.overrideWith((ref) => links),
        bookmarkPreferencesRepositoryProvider.overrideWith(
          (ref) => preferences,
        ),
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
      initialLocation: fromRecommendations ? '/novels' : '/novels/810001',
      routes: [
        GoRoute(
          path: '/novels/:id',
          builder: (_, s) => NovelDetailPage(id: s.pathParameters['id']!),
        ),
        GoRoute(
          path: '/novels/:id/author',
          builder: (_, s) => NovelAuthorNovelsPage(id: s.pathParameters['id']!),
        ),
        GoRoute(
          path: '/novels/:id/read',
          builder: (_, s) =>
              Scaffold(body: Text('read:${s.pathParameters['id']}')),
        ),
        GoRoute(
          path: '/novels/:id/comments',
          builder: (_, s) =>
              Scaffold(body: Text('comments:${s.pathParameters['id']}')),
        ),
        GoRoute(
          path: '/novel-series/:id',
          builder: (_, s) =>
              Scaffold(body: Text('series:${s.pathParameters['id']}')),
        ),
        GoRoute(
          path: '/artists/:id',
          builder: (_, s) =>
              Scaffold(body: Text('artist:${s.pathParameters['id']}')),
        ),
        GoRoute(
          path: '/tags',
          builder: (_, s) =>
              Scaffold(body: Text('tag:${s.uri.queryParameters['name']}')),
        ),
        GoRoute(
          path: '/novels',
          builder: (_, s) =>
              const Scaffold(body: Text('synthetic recommendations')),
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
                viewInsets: EdgeInsets.only(bottom: keyboard),
                textScaler: TextScaler.linear(scale),
              ),
              child: child!,
            ),
          ),
        ),
      ),
    );
    if (fromRecommendations) {
      await t.pump();
      unawaited(router.push('/novels/810001'));
      await t.pump();
    }
    if (remote.detailGate != null || remote.feedGate != null) {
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
        remote = DetailRemote();
        container.invalidate(novelRepositoryProvider);
      case 'preferences':
        preferences = DetailPreferenceStore();
        container.invalidate(bookmarkPreferencesRepositoryProvider);
      case 'links':
        links = DetailLinks();
        container.invalidate(novelLinkActionsProvider);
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

Finder detailKey(String key) => find.byKey(ValueKey(key));
Future<void> detailTap(WidgetTester t, String key) async {
  await t.ensureVisible(detailKey(key));
  await t.tap(detailKey(key));
  await settleImageWidgets(t);
}

Future<DetailFixture> mountDetail(
  WidgetTester t, {
  DetailRemote? remote,
  DetailPreferenceStore? preferences,
  DetailLinks? links,
  String? user = 'synthetic-user',
  Size size = const Size(390, 844),
  double scale = 1,
  double keyboard = 0,
}) async {
  final f = DetailFixture(
    remote: remote,
    preferences: preferences,
    links: links,
    user: user,
  );
  await f.mount(t, size: size, scale: scale, keyboard: keyboard);
  addTearDown(() => f.dispose(t));
  return f;
}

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
import 'package:pixivo/core/storage/memory_local_data_store.dart';
import 'package:pixivo/features/artworks/application/artwork_account_scope.dart';
import 'package:pixivo/features/artworks/domain/bookmark_detail.dart';
import 'package:pixivo/features/artworks/domain/bookmark_tag.dart';
import 'package:pixivo/features/artworks/domain/bookmark_visibility.dart';
import 'package:pixivo/features/auth/application/auth_providers.dart';
import 'package:pixivo/features/history/application/local_storage_providers.dart';
import 'package:pixivo/features/novels/application/novel_providers.dart';
import 'package:pixivo/features/novels/domain/novel.dart';
import 'package:pixivo/features/novels/presentation/novel_bookmarks_page.dart';
import 'package:pixivo/features/settings/application/bookmark_preferences.dart';
import 'package:pixivo/l10n/generated/app_localizations.dart';

import 'image_loading.dart';
import 'novel_detail_fakes.dart';
import 'novel_fakes.dart';

class FavoriteCursor implements PageCursor {
  const FavoriteCursor();
}

class FavoriteRemote extends FakeNovelRepository {
  List<Novel> rows = [
    detailSample(),
    detailSample(id: '810002', title: '远行的信'),
    detailSample(id: '810003', title: '冬日短篇集'),
  ];
  List<Novel> later = [detailSample(id: '810004', title: '后来的一页')];
  List<BookmarkTag> tags = [
    const BookmarkTag(name: '合成', count: 3),
    const BookmarkTag(name: '待阅读', count: 2),
    const BookmarkTag(name: '无计数'),
  ];
  List<BookmarkTag> laterTags = [const BookmarkTag(name: '下一页', count: 1)];
  final details = <String, BookmarkDetail>{};
  final queries = <NovelQuery>[];
  final cursors = <PageCursor?>[], tagCursors = <PageCursor?>[];
  final readIds = <String>[], verifyIds = <String>[], writeIds = <String>[];
  final listSignals = <CancellationSignal?>[],
      detailSignals = <CancellationSignal?>[],
      verifySignals = <CancellationSignal?>[],
      writeSignals = <CancellationSignal?>[],
      tagSignals = <CancellationSignal?>[];
  PageCursor? next, nextLater, tagNext, tagLaterNext;
  AppFailure? listError, tagError, detailError;
  bool failAppend = false,
      badIdentity = false,
      hiddenFresh = false,
      confirmAfterWrite = false,
      ignoreCancellation = false;
  Completer<Novel>? detailGate;
  Completer<BookmarkDetail>? verifyGate;
  Completer<PageResult<BookmarkTag>>? tagGate;

  BookmarkDetail saved(String id) =>
      details[id] ??
      BookmarkDetail(
        isBookmarked: true,
        visibility: BookmarkVisibility.public,
        tags: ['合成'],
      );
  void privateRows() {
    for (final n in rows) {
      details[n.id] = BookmarkDetail(
        isBookmarked: true,
        visibility: BookmarkVisibility.private,
        tags: ['合成', '待阅读'],
      );
    }
  }

  @override
  Future<PageResult<Novel>> fetch(
    NovelQuery query, {
    PageCursor? cursor,
    CancellationSignal? cancellation,
  }) async {
    queries.add(query);
    cursors.add(cursor);
    listSignals.add(cancellation);
    if (feedGate != null) return feedGate!.future;
    if (listError != null) throw listError!;
    if (cursor != null && failAppend) {
      throw const AppFailure(AppFailureKind.network);
    }
    return PageResult(
      items: (cursor == null ? rows : later).where((n) {
        final d = saved(n.id);
        return d.isBookmarked &&
            d.visibility == query.visibility &&
            (query.tag == null || d.tags.contains(query.tag));
      }).toList(),
      nextCursor: cursor == null ? next : nextLater,
    );
  }

  @override
  Future<Novel> detail(String id, {CancellationSignal? cancellation}) async {
    readIds.add(id);
    detailSignals.add(cancellation);
    if (detailGate != null) return detailGate!.future;
    if (detailError != null) throw detailError!;
    return detailSample(id: badIdentity ? 'wrong' : id, visible: !hiddenFresh);
  }

  @override
  Future<BookmarkDetail> bookmarkDetail(
    String id, {
    CancellationSignal? cancellation,
  }) async {
    verifyIds.add(id);
    verifySignals.add(cancellation);
    if (verifyGate != null) return verifyGate!.future;
    if (failConfirm || confirmAfterWrite && writeIds.contains(id)) {
      throw const AppFailure(AppFailureKind.network);
    }
    return saved(id);
  }

  @override
  Future<void> bookmark(
    String id,
    bool value, {
    BookmarkVisibility visibility = BookmarkVisibility.public,
    List<String> tags = const [],
    CancellationSignal? cancellation,
  }) async {
    writes++;
    writeIds.add(id);
    writeSignals.add(cancellation);
    await writeGate?.future;
    if (!ignoreCancellation) cancellation?.throwIfCancelled();
    if (failWrite || failedIds.contains(id)) {
      throw const AppFailure(AppFailureKind.permissionDenied);
    }
    details[id] = BookmarkDetail(
      isBookmarked: value,
      visibility: value ? visibility : null,
      tags: tags,
    );
    if (loseResponse) throw const AppFailure(AppFailureKind.timeout);
  }

  @override
  Future<PageResult<BookmarkTag>> bookmarkTags(
    String userId,
    BookmarkVisibility visibility, {
    PageCursor? cursor,
    CancellationSignal? cancellation,
  }) async {
    tagCursors.add(cursor);
    tagSignals.add(cancellation);
    if (tagGate != null) return tagGate!.future;
    if (tagError != null) throw tagError!;
    return PageResult(
      items: cursor == null ? tags : laterTags,
      nextCursor: cursor == null ? tagNext : tagLaterNext,
    );
  }
}

class FavoriteFixture {
  FavoriteRemote remote = FavoriteRemote();
  final images = DetailImages();
  final preferences = DetailPreferenceStore();
  String? user = 'synthetic-user';
  int epoch = 0;
  late ProviderContainer container;
  late GoRouter router;
  final retired = <FavoriteRemote>[];
  bool disposed = false;
  NovelQuery query({
    BookmarkVisibility visibility = BookmarkVisibility.public,
    String? tag,
  }) => NovelQuery(
    kind: NovelFeedKind.bookmarks,
    userId: user,
    visibility: visibility,
    tag: tag,
  );
  Future<void> mount(
    WidgetTester t, {
    BookmarkVisibility visibility = BookmarkVisibility.public,
    String? tag,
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
        localDataStoreProvider.overrideWithValue(MemoryLocalDataStore()),
        bookmarkPreferencesRepositoryProvider.overrideWithValue(preferences),
        imageCacheServiceProvider.overrideWithValue(images),
      ],
    );
    router = GoRouter(
      initialLocation: Uri(
        path: '/novels/bookmarks',
        queryParameters: {'visibility': visibility.name, 'tag': ?tag},
      ).toString(),
      routes: [
        GoRoute(
          path: '/novels/bookmarks',
          builder: (_, s) => NovelBookmarksPage(
            initialVisibility: s.uri.queryParameters['visibility'] == 'private'
                ? BookmarkVisibility.private
                : BookmarkVisibility.public,
            initialTag: s.uri.queryParameters['tag'],
          ),
        ),
        for (final path in ['/novels', '/profile', '/novels/:id'])
          GoRoute(
            path: path,
            builder: (_, s) => Scaffold(body: Text('destination:${s.uri}')),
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
          routerConfig: router,
          debugShowCheckedModeBanner: false,
          theme: dark ? AppTheme.dark : AppTheme.light,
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
    if (remote.feedGate == null) {
      await settleImageWidgets(t);
    } else {
      await t.pump();
      await t.pump();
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
        remote = FavoriteRemote();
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
      if (r.feedGate?.isCompleted == false) {
        r.feedGate!.complete(PageResult(items: const []));
      }
      if (r.tagGate?.isCompleted == false) {
        r.tagGate!.complete(PageResult(items: const []));
      }
      if (r.detailGate?.isCompleted == false) {
        r.detailGate!.complete(detailSample());
      }
      if (r.verifyGate?.isCompleted == false) {
        r.verifyGate!.complete(r.saved('810001'));
      }
      if (r.writeGate?.isCompleted == false) r.writeGate!.complete();
    }
    await t.pump();
  }
}

Finder nf(String key) => find.byKey(ValueKey(key));
Future<void> favoriteTap(WidgetTester t, String key) async {
  await t.ensureVisible(nf(key));
  await t.tap(nf(key));
  await settleImageWidgets(t);
}

Future<FavoriteFixture> mountFavorites(
  WidgetTester t, {
  FavoriteFixture? fixture,
  BookmarkVisibility visibility = BookmarkVisibility.public,
  String? tag,
  bool large = false,
  bool dark = false,
}) async {
  final f = fixture ?? FavoriteFixture();
  addTearDown(() => f.dispose(t));
  await f.mount(t, visibility: visibility, tag: tag, large: large, dark: dark);
  return f;
}

Future<void> favoriteSelect(WidgetTester t, {bool all = true}) async {
  await favoriteTap(t, 'nf-select');
  if (all) await favoriteTap(t, 'nf-all');
}

Future<void> favoriteRemove(WidgetTester t) async {
  await favoriteSelect(t);
  await favoriteTap(t, 'nf-remove');
  await favoriteTap(t, 'nf-confirm');
}

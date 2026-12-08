import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/app/theme/app_theme.dart';
import 'package:pixivo/core/errors/app_failure.dart';
import 'package:pixivo/core/network/cancellation_signal.dart';
import 'package:pixivo/core/pagination/page_cursor.dart';
import 'package:pixivo/core/pagination/page_result.dart';
import 'package:pixivo/features/artworks/domain/artwork.dart';
import 'package:pixivo/features/artworks/domain/feed_query.dart';
import 'package:pixivo/features/artworks/application/artwork_account_scope.dart';
import 'package:pixivo/features/artworks/application/artwork_providers.dart';
import 'package:pixivo/features/artworks/domain/bookmark_detail.dart';
import 'package:pixivo/features/artworks/domain/bookmark_visibility.dart';
import 'package:pixivo/features/artworks/presentation/bookmark_tag_create_page.dart';
import 'package:pixivo/features/artworks/presentation/bookmark_tag_detail_page.dart';
import 'package:pixivo/features/artworks/presentation/bookmark_tags_page.dart';
import 'package:pixivo/features/auth/application/auth_providers.dart';
import 'package:pixivo/features/content_control/application/content_control_providers.dart';
import 'package:pixivo/l10n/app_strings.dart';

import 'content_fakes.dart';
import 'favorites_fakes.dart';
import 'image_loading.dart';

class TagDesignRepository extends FavoritesRepository {
  TagDesignRepository({super.count = 12, super.size = 6});
  final adds = <(String, BookmarkVisibility, List<String>)>[];
  final full = <String>{}, failAdd = <String>{}, unknownAdd = <String>{};
  bool failAfterWriteDetail = false, emptyFeedAfterAdd = false;
  Completer<void>? detailGate, addGate;
  final reads = <String, int>{};
  String? changeVisibilityAfterPreflight;
  @override
  Future<PageResult<Artwork>> fetchFeed(
    FeedQuery query, {
    PageCursor? cursor,
    CancellationSignal? cancellation,
  }) async {
    final result = await super.fetchFeed(
      query,
      cursor: cursor,
      cancellation: cancellation,
    );
    return emptyFeedAfterAdd && adds.isNotEmpty
        ? PageResult(items: const [])
        : result;
  }

  @override
  Future<void> seed() async {
    await super.seed();
    for (final id in full) {
      await super.addBookmark(
        id,
        visibility: BookmarkVisibility.public,
        tags: List.generate(10, (i) => i == 0 ? '夜景' : '已有$i'),
      );
    }
  }

  @override
  Future<void> addBookmark(
    String id, {
    BookmarkVisibility visibility = BookmarkVisibility.public,
    List<String> tags = const [],
    CancellationSignal? cancellation,
  }) async {
    adds.add((id, visibility, List.of(tags)));
    await addGate?.future;
    cancellation?.throwIfCancelled();
    if (failAdd.contains(id)) {
      throw const AppFailure(AppFailureKind.permissionDenied);
    }
    await super.addBookmark(
      id,
      visibility: visibility,
      tags: tags,
      cancellation: cancellation,
    );
    if (unknownAdd.contains(id)) {
      failAfterWriteDetail = true;
      throw const AppFailure(AppFailureKind.timeout);
    }
  }

  @override
  Future<BookmarkDetail> getBookmarkDetail(
    String id, {
    CancellationSignal? cancellation,
  }) async {
    reads[id] = (reads[id] ?? 0) + 1;
    await detailGate?.future;
    cancellation?.throwIfCancelled();
    if (failAfterWriteDetail && adds.isNotEmpty) {
      throw const AppFailure(AppFailureKind.network);
    }
    final result = await super.getBookmarkDetail(
      id,
      cancellation: cancellation,
    );
    if (changeVisibilityAfterPreflight == id && (reads[id] ?? 0) >= 2) {
      return BookmarkDetail(
        isBookmarked: true,
        visibility: BookmarkVisibility.private,
        tags: result.tags,
      );
    }
    return result;
  }
}

class TagsFixture {
  TagsFixture({TagDesignRepository? works})
    : repository = works ?? TagDesignRepository();
  TagDesignRepository repository;
  final local = SyntheticContentControls();
  int epoch = 0;
  String? user = favoritesUser;
  late ProviderContainer container;
  late GoRouter router;
  bool disposed = false;
  Future<void> mount(
    WidgetTester t, {
    bool create = false,
    bool private = false,
    bool dark = false,
    double scale = 1,
    Size size = const Size(390, 844),
    double keyboard = 0,
    GlobalKey? captureKey,
  }) async {
    await repository.seed();
    t.view.physicalSize = size;
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    container = ProviderContainer(
      overrides: [
        artworkRepositoryProvider.overrideWith((ref) => repository),
        currentUserIdProvider.overrideWith((ref) => user),
        artworkAccountScopeProvider.overrideWith(
          (ref) => ArtworkAccountScope(
            accountScope: 'synthetic-tags-$epoch',
            accountEpoch: epoch,
          ),
        ),
        contentControlsRepositoryProvider.overrideWithValue(local),
      ],
    );
    BookmarkVisibility v(GoRouterState s) =>
        s.uri.queryParameters['visibility'] == 'private'
        ? BookmarkVisibility.private
        : BookmarkVisibility.public;
    router = GoRouter(
      initialLocation:
          '/bookmarks/tags${create ? '/new' : ''}?visibility=${private ? 'private' : 'public'}',
      routes: [
        GoRoute(
          path: '/bookmarks',
          builder: (_, _) => const Scaffold(body: Text('合成收藏入口')),
        ),
        GoRoute(
          path: '/bookmarks/tags',
          builder: (_, s) => BookmarkTagsPage(initialVisibility: v(s)),
          routes: [
            GoRoute(
              path: 'new',
              builder: (_, s) => BookmarkTagCreatePage(initialVisibility: v(s)),
            ),
            GoRoute(
              path: 'view',
              builder: (_, s) => BookmarkTagDetailPage(
                tag: s.uri.queryParameters['tag'] ?? '',
                visibility: v(s),
              ),
            ),
          ],
        ),
        GoRoute(
          path: '/artworks/:id',
          builder: (_, s) =>
              Scaffold(body: Text('合成详情 ${s.pathParameters['id']}')),
        ),
        GoRoute(
          path: '/settings/account',
          builder: (_, _) => const Scaffold(body: Text('合成登录入口')),
        ),
      ],
    );
    await t.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp.router(
          debugShowCheckedModeBanner: false,
          theme: dark ? AppTheme.dark : AppTheme.light,
          routerConfig: router,
          locale: const Locale('zh', 'CN'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: const [
            AppLocalizations.delegate,
            ...GlobalMaterialLocalizations.delegates,
          ],
          builder: (context, child) => RepaintBoundary(
            key: captureKey,
            child: MediaQuery(
              data: MediaQuery.of(context).copyWith(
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
    await settleImageWidgets(t);
  }

  void changeAccount({bool signOut = false}) {
    epoch++;
    user = signOut ? null : 'synthetic-tags-next';
    container.invalidate(artworkAccountScopeProvider);
    container.invalidate(currentUserIdProvider);
  }

  void changeRepository(TagDesignRepository value) {
    repository = value;
    container.invalidate(artworkRepositoryProvider);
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

Finder tagKey(String key) => find.byKey(ValueKey(key));
Future<void> tagTap(WidgetTester t, String key) async {
  final f = tagKey(key);
  if (f.evaluate().isEmpty) {
    final scroll = find
        .descendant(
          of: find.byType(CustomScrollView).last,
          matching: find.byType(Scrollable),
        )
        .first;
    t.state<ScrollableState>(scroll).position.jumpTo(0);
    await t.pump();
    if (f.evaluate().isEmpty) {
      await t.scrollUntilVisible(f, 180, scrollable: scroll, maxScrolls: 30);
    }
  }
  if (key.startsWith('bookmark-select')) {
    await t.ensureVisible(f);
    await t.pump();
    await t.tapAt(t.getTopLeft(f) + const Offset(20, 20));
    await settleImageWidgets(t);
    return;
  }
  if (f.hitTestable().evaluate().isEmpty) await t.ensureVisible(f);
  await t.tap(f);
  await settleImageWidgets(t);
}

Future<TagsFixture> mountTags(
  WidgetTester t, {
  TagDesignRepository? works,
  bool create = false,
  bool private = false,
  bool large = false,
  bool landscape = false,
  double keyboard = 0,
}) async {
  final f = TagsFixture(works: works);
  await f.mount(
    t,
    create: create,
    private: private,
    dark: large || landscape,
    scale: large ? 2 : 1,
    size: landscape
        ? const Size(844, 390)
        : large
        ? const Size(320, 640)
        : const Size(390, 844),
    keyboard: keyboard,
  );
  addTearDown(() => f.dispose(t));
  return f;
}

Future<void> prepareTag(WidgetTester t, String name, Iterable<int> ids) async {
  await t.enterText(tagKey('bookmark-tag-name'), name);
  t.testTextInput.hide();
  await settleImageWidgets(t);
  for (final id in ids) {
    await tagTap(t, 'bookmark-select-favorite-$id');
  }
}

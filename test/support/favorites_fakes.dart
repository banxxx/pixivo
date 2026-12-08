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
import 'package:pixivo/features/artworks/application/artwork_account_scope.dart';
import 'package:pixivo/features/artworks/application/artwork_providers.dart';
import 'package:pixivo/features/artworks/data/demo_artwork_repository.dart';
import 'package:pixivo/features/artworks/domain/artist.dart';
import 'package:pixivo/features/artworks/domain/artwork.dart';
import 'package:pixivo/features/artworks/domain/artwork_detail.dart';
import 'package:pixivo/features/artworks/domain/bookmark_detail.dart';
import 'package:pixivo/features/artworks/domain/bookmark_tag.dart';
import 'package:pixivo/features/artworks/domain/bookmark_tags_query.dart';
import 'package:pixivo/features/artworks/domain/bookmark_visibility.dart';
import 'package:pixivo/features/artworks/domain/feed_query.dart';
import 'package:pixivo/features/artworks/domain/image_size.dart';
import 'package:pixivo/features/artworks/domain/image_variants.dart';
import 'package:pixivo/features/artworks/presentation/bookmarks_page.dart';
import 'package:pixivo/features/auth/application/auth_providers.dart';
import 'package:pixivo/features/content_control/application/content_control_providers.dart';
import 'package:pixivo/l10n/app_strings.dart';

import 'content_fakes.dart';
import 'image_loading.dart';

const favoritesUser = 'synthetic-favorites';
const favoriteAssets = [
  'night',
  'window',
  'pumpkin',
  'silver',
  'lace',
  'window',
  'pumpkin',
  'silver',
];
ArtworkDetail favoriteDetail(int i) => ArtworkDetail(
  artwork: Artwork(
    id: 'favorite-$i',
    title: '合成收藏 $i',
    artist: const Artist(id: 'synthetic-artist', name: '合成作者'),
    images: ImageVariants(
      large: Uri.parse('asset:///assets/demo/${favoriteAssets[i % 8]}.webp'),
    ),
    size: ImageSize(width: 173, height: [180, 190, 210, 170][i % 4]),
    kind: ArtworkKind.illustration,
    pageCount: [8, 12, 12, 12][i % 4],
    isBookmarked: false,
  ),
  pages: const [],
);

class FavoritesTagCursor implements PageCursor {
  const FavoritesTagCursor();
  @override
  bool operator ==(Object o) => o is FavoritesTagCursor;
  @override
  int get hashCode => 445;
}

class FavoritesRepository extends DemoArtworkRepository {
  FavoritesRepository({this.count = 8, int size = 4})
    : super(
        accountScope: favoritesUser,
        pageSize: size,
        details: List.generate(count, favoriteDetail),
      );
  final int count;
  final calls = <(FeedQuery, PageCursor?)>[];
  final tagCalls = <(BookmarkTagsQuery, PageCursor?)>[];
  final removes = <String>[], detailReads = <String>[];
  final failed = <String>{}, uncertain = <String>{};
  bool failDetail = false,
      failFeed = false,
      emptyAfterWrite = false,
      failTags = false,
      failTagAppend = false,
      pagedTags = false;
  Completer<void>? removeGate;
  Completer<PageResult<BookmarkTag>>? tagsGate;
  Future<void> seed() async {
    for (var i = 0; i < count; i++) {
      await super.addBookmark(
        'favorite-$i',
        visibility: i < count ~/ 2
            ? BookmarkVisibility.public
            : BookmarkVisibility.private,
        tags: [i % 2 == 0 ? '夜景' : '月光'],
      );
    }
  }

  @override
  Future<PageResult<Artwork>> fetchFeed(
    FeedQuery query, {
    PageCursor? cursor,
    CancellationSignal? cancellation,
  }) async {
    calls.add((query, cursor));
    if (failFeed) throw const AppFailure(AppFailureKind.network);
    if (emptyAfterWrite && removes.isNotEmpty) {
      return PageResult(items: const []);
    }
    return super.fetchFeed(query, cursor: cursor, cancellation: cancellation);
  }

  @override
  Future<PageResult<BookmarkTag>> fetchBookmarkTags(
    BookmarkTagsQuery query, {
    PageCursor? cursor,
    CancellationSignal? cancellation,
  }) async {
    tagCalls.add((query, cursor));
    if (tagsGate != null) return tagsGate!.future;
    if (failTags || (cursor != null && failTagAppend)) {
      throw const AppFailure(AppFailureKind.network);
    }
    final tags = [
      const BookmarkTag(name: '夜景', count: 3),
      const BookmarkTag(name: '月光', count: 2),
      const BookmarkTag(name: '未知计数'),
      const BookmarkTag(name: '和风', count: 1),
      const BookmarkTag(name: '练习', count: 4),
    ];
    return PageResult(
      items: pagedTags
          ? (cursor == null ? tags.take(2).toList() : tags.skip(2).toList())
          : tags,
      nextCursor: pagedTags && cursor == null
          ? const FavoritesTagCursor()
          : null,
    );
  }

  @override
  Future<void> removeBookmark(
    String artworkId, {
    CancellationSignal? cancellation,
  }) async {
    removes.add(artworkId);
    await removeGate?.future;
    cancellation?.throwIfCancelled();
    if (failed.contains(artworkId)) {
      throw const AppFailure(AppFailureKind.permissionDenied);
    }
    await super.removeBookmark(artworkId, cancellation: cancellation);
    if (uncertain.contains(artworkId)) {
      throw const AppFailure(AppFailureKind.timeout);
    }
  }

  @override
  Future<BookmarkDetail> getBookmarkDetail(
    String artworkId, {
    CancellationSignal? cancellation,
  }) async {
    detailReads.add(artworkId);
    if (failDetail) throw const AppFailure(AppFailureKind.network);
    return super.getBookmarkDetail(artworkId, cancellation: cancellation);
  }
}

class FavoritesFixture {
  FavoritesFixture({FavoritesRepository? works})
    : repository = works ?? FavoritesRepository();
  FavoritesRepository repository;
  String? user = favoritesUser;
  int epoch = 0;
  final local = SyntheticContentControls();
  late ProviderContainer container;
  late GoRouter router;
  bool disposed = false;
  Future<void> mount(
    WidgetTester t, {
    bool private = false,
    bool dark = false,
    double scale = 1,
    Size size = const Size(390, 844),
    double keyboard = 0,
    String? tag,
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
            accountScope: user ?? 'synthetic-out',
            accountEpoch: epoch,
          ),
        ),
        contentControlsRepositoryProvider.overrideWithValue(local),
      ],
    );
    router = GoRouter(
      initialLocation: '/bookmarks',
      routes: [
        GoRoute(
          path: '/bookmarks',
          builder: (_, _) => BookmarksPage(
            initialVisibility: private
                ? BookmarkVisibility.private
                : BookmarkVisibility.public,
            initialTag: tag,
          ),
        ),
        GoRoute(
          path: '/profile',
          builder: (_, _) => const Scaffold(body: Text('合成个人入口')),
        ),
        GoRoute(
          path: '/bookmarks/tags',
          builder: (_, state) => Scaffold(
            body: Text(
              '合成标签管理 ${state.uri.queryParameters['visibility'] ?? ''}',
            ),
          ),
        ),
        GoRoute(
          path: '/artworks/:id',
          builder: (_, state) =>
              Scaffold(body: Text('合成详情 ${state.pathParameters['id']!}')),
        ),
        GoRoute(
          path: '/artists/:id',
          builder: (_, _) => const Scaffold(body: Text('合成作者入口')),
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

  void changeAccount({bool signedOut = false}) {
    epoch++;
    user = signedOut ? null : 'synthetic-favorites-next';
    container.invalidate(artworkAccountScopeProvider);
    container.invalidate(currentUserIdProvider);
  }

  void changeRepository(FavoritesRepository value) {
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

Finder favoriteKey(String key) => find.byKey(ValueKey(key));
Future<void> favoriteTap(WidgetTester t, String key) async {
  final finder = favoriteKey(key);
  if (finder.hitTestable().evaluate().isEmpty) await t.ensureVisible(finder);
  await t.tap(finder);
  await settleImageWidgets(t);
}

Future<FavoritesFixture> mountFavorites(
  WidgetTester t, {
  FavoritesRepository? works,
  bool private = false,
  bool large = false,
  bool dark = false,
  double keyboard = 0,
  String? tag,
}) async {
  final f = FavoritesFixture(works: works);
  await f.mount(
    t,
    private: private,
    dark: dark || large,
    scale: large ? 2 : 1,
    size: large ? const Size(320, 640) : const Size(390, 844),
    keyboard: keyboard,
    tag: tag,
  );
  addTearDown(() => f.dispose(t));
  return f;
}

Future<void> favoriteSelectAll(WidgetTester t) async {
  await favoriteTap(t, 'bookmarks-select');
  await favoriteTap(t, 'bookmarks-select-all');
}

Future<void> favoriteConfirm(WidgetTester t) async {
  await favoriteTap(t, 'bookmarks-remove-selected');
  await favoriteTap(t, 'favorites-confirm-remove');
}

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/app/app.dart';
import 'package:pixivo/app/router.dart';
import 'package:pixivo/core/config/app_data_mode.dart';
import 'package:pixivo/core/errors/app_failure.dart';
import 'package:pixivo/core/network/cancellation_signal.dart';
import 'package:pixivo/core/pagination/page_cursor.dart';
import 'package:pixivo/core/pagination/page_result.dart';
import 'package:pixivo/features/artists/application/artist_providers.dart';
import 'package:pixivo/features/artists/domain/artist_detail.dart';
import 'package:pixivo/features/artists/domain/artist_preview.dart';
import 'package:pixivo/features/artists/domain/artist_query.dart';
import 'package:pixivo/features/artists/domain/artist_repository.dart';
import 'package:pixivo/features/artworks/application/artwork_account_scope.dart';
import 'package:pixivo/features/artworks/application/artwork_providers.dart';
import 'package:pixivo/features/artworks/data/demo_artwork_repository.dart';
import 'package:pixivo/features/artworks/domain/artist.dart';
import 'package:pixivo/features/artworks/domain/artwork.dart';
import 'package:pixivo/features/artworks/domain/artwork_detail.dart';
import 'package:pixivo/features/artworks/domain/artwork_page.dart';
import 'package:pixivo/features/artworks/domain/bookmark_visibility.dart';
import 'package:pixivo/features/artworks/domain/feed_query.dart';
import 'package:pixivo/features/artworks/domain/image_size.dart';
import 'package:pixivo/features/artworks/domain/image_variants.dart';
import 'package:pixivo/features/auth/application/auth_providers.dart';
import 'package:pixivo/features/auth/application/auth_session_manager.dart';
import 'package:pixivo/features/discover/application/discovery_providers.dart';
import 'package:pixivo/features/discover/data/demo_discovery_repository.dart';

import 'auth_fakes.dart';
import 'image_loading.dart';

const _viewerId = 'synthetic-viewer';
const _artistId = 'synthetic-flow-artist';
const _illustrationId = 'synthetic-flow-illustration';
const _mangaId = 'synthetic-flow-manga';

/// I03 exercises real routes and pages with an in-memory session and local art.
/// The same scenarios run on the host and in an isolated device test app.
void registerArtistFlowTests() {
  testWidgets('artist entry follows publicly and opens the following works', (
    tester,
  ) async {
    final scenario = await _mount(tester);
    await tester.tap(
      find.byKey(const ValueKey('artwork-artist-$_illustrationId')),
    );
    await _settle(tester);
    expect(find.text('合成画师的个人介绍'), findsOneWidget);
    expect(find.text('合成插画'), findsOneWidget);
    await _setFollow(tester, '公开关注');
    expect(scenario.artists.follows[_artistId], BookmarkVisibility.public);
    expect(find.text('已关注'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('artist-works-manga')));
    await _settle(tester);
    expect(find.text('合成漫画'), findsOneWidget);
    expect(find.text('合成插画'), findsNothing);
    await _back(tester);
    expect(find.text('合成插画'), findsOneWidget);

    await _discover(tester);
    await tester.tap(find.text('推荐作者'));
    await _settle(tester);
    expect(find.text('已关注'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('artist-entry-$_artistId')));
    await _settle(tester);
    expect(find.text('已关注'), findsOneWidget);
    await _back(tester);
    await _back(tester);

    await tester.tap(find.byKey(const ValueKey('discover-following-all')));
    await _settle(tester);
    expect(find.text('插画 · 合成插画'), findsOneWidget);
    expect(find.text('漫画 · 合成漫画'), findsNothing);
    await tester.tap(find.byKey(const ValueKey('following-tab-manga')));
    await _settle(tester);
    expect(find.text('漫画 · 合成漫画'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('following-tab-illustration')));
    await _settle(tester);
    await tester.tap(
      find.byKey(
        const ValueKey('following-thumbnail-/artworks/$_illustrationId'),
      ),
    );
    await _settle(tester);
    expect(find.byTooltip('看图设置'), findsOneWidget);
    expect(scenario.artworks.detailIds, contains(_illustrationId));
    await _back(tester);
    expect(find.text('关注动态'), findsOneWidget);
    expect(find.text('插画 · 合成插画'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'author search shares private follow changes with its work feed',
    (tester) async {
      final scenario = await _mount(tester);
      await tester.tap(find.byTooltip('搜索作品'));
      await _settle(tester);
      await tester.tap(find.byKey(const ValueKey('search-kind-artists')));
      await tester.enterText(
        find.byKey(const ValueKey('search-input')),
        '合成画师',
      );
      await tester.testTextInput.receiveAction(TextInputAction.search);
      await tester.pump(const Duration(milliseconds: 350));
      await _settle(tester);
      expect(
        scenario.artists.queries.whereType<SearchArtistsQuery>().last.word,
        '合成画师',
      );
      final searchRequests = scenario.artists.queries
          .whereType<SearchArtistsQuery>()
          .length;
      await _setFollow(tester, '私密关注');
      expect(scenario.artists.follows[_artistId], BookmarkVisibility.private);
      expect(find.text('已私密关注'), findsOneWidget);
      expect(
        scenario.artists.queries.whereType<SearchArtistsQuery>(),
        hasLength(searchRequests),
      );

      await tester.tap(find.byKey(const ValueKey('artist-entry-$_artistId')));
      await _settle(tester);
      expect(find.text('已私密关注'), findsOneWidget);
      await _back(tester);
      expect(
        tester
            .widget<TextField>(find.byKey(const ValueKey('search-input')))
            .controller!
            .text,
        '合成画师',
      );
      expect(find.text('已私密关注'), findsOneWidget);
      await _back(tester);
      await _discover(tester);
      await tester.tap(find.byKey(const ValueKey('discover-following-all')));
      await _settle(tester);
      expect(find.text('暂无关注动态'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('following-visibility')));
      await _settle(tester);
      await tester.tap(find.text('私密关注'));
      await _settle(tester);
      expect(find.text('插画 · 合成插画'), findsOneWidget);
      expect(find.text('漫画 · 合成漫画'), findsNothing);

      await tester.tap(
        find.byKey(
          const ValueKey('following-author-/artworks/$_illustrationId'),
        ),
      );
      await _settle(tester);
      await _setFollow(tester, '取消关注');
      expect(scenario.artists.follows.containsKey(_artistId), isFalse);
      await _back(tester);
      expect(find.text('暂无关注动态'), findsOneWidget);
      expect(find.text('合成插画'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('self profiles expose private lists only for the active user', (
    tester,
  ) async {
    final scenario = await _mount(tester);
    final router = scenario.container.read(appRouterProvider);
    router.go('/artists/$_viewerId');
    await _settle(tester);
    expect(
      find.byKey(const ValueKey('artist-follow-$_viewerId')),
      findsNothing,
    );

    router.push('/artists/$_viewerId/following?visibility=private');
    await _settle(tester);
    expect(
      scenario.artists.queries.whereType<FollowingArtistsQuery>().last,
      ArtistQuery.following(
        userId: _viewerId,
        visibility: BookmarkVisibility.private,
      ),
    );

    router.go('/artists/$_artistId/following?visibility=private');
    await _settle(tester);
    expect(
      scenario.artists.queries.whereType<FollowingArtistsQuery>().where(
        (query) =>
            query.userId == _artistId &&
            query.visibility == BookmarkVisibility.private,
      ),
      isEmpty,
    );
    expect(tester.takeException(), isNull);
  });
}

Future<_ArtistScenario> _mount(WidgetTester tester) async {
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  final details = _details();
  final artists = _SyntheticArtistRepository(details);
  final artworks = _FollowingArtworkRepository(details, artists);
  final session = AuthSessionManager(
    repository: SyntheticAuthRepository(
      authorizationResult: syntheticSessionRecord(accountId: _viewerId),
    ),
    store: MemorySessionStore(),
    now: () => DateTime.utc(2026, 12, 4),
  );
  addTearDown(session.dispose);
  await session.initialize();
  await session.signIn();
  expect(session.state.userId, _viewerId);
  final container = ProviderContainer(
    overrides: [
      appDataModeProvider.overrideWithValue(AppDataMode.online),
      authSessionManagerProvider.overrideWithValue(session),
      artworkAccountScopeProvider.overrideWith((ref) {
        final account = ref.watch(authStateProvider);
        return ArtworkAccountScope(
          accountScope: account.accountScope,
          accountEpoch: account.accountEpoch,
        );
      }),
      artistRepositoryProvider.overrideWithValue(artists),
      artworkRepositoryProvider.overrideWithValue(artworks),
      discoveryRepositoryProvider.overrideWithValue(
        DemoDiscoveryRepository(
          artworks: details.map((detail) => detail.artwork).toList(),
        ),
      ),
    ],
  );
  addTearDown(container.dispose);
  await tester.pumpWidget(
    UncontrolledProviderScope(container: container, child: const PixivoApp()),
  );
  await _settle(tester);
  return _ArtistScenario(container, artists, artworks);
}

Future<void> _setFollow(WidgetTester tester, String action) async {
  final button = find.byKey(const ValueKey('artist-follow-$_artistId'));
  await tester.ensureVisible(button);
  await tester.tap(button);
  await _settle(tester);
  await tester.tap(find.text(action));
  await _settle(tester);
}

Future<void> _discover(WidgetTester tester) async {
  await tester.tap(find.byKey(const ValueKey('main-navigation-1')));
  await _settle(tester);
}

Future<void> _back(WidgetTester tester) async {
  await tester.tap(find.byTooltip('返回'));
  await _settle(tester);
}

Future<void> _settle(WidgetTester tester) async {
  await tester.pump();
  await tester.pump();
  await waitForRenderedImages(tester);
  await tester.pumpAndSettle(
    const Duration(milliseconds: 50),
    EnginePhase.sendSemanticsUpdate,
    const Duration(seconds: 5),
  );
}

final class _ArtistScenario {
  const _ArtistScenario(this.container, this.artists, this.artworks);

  final ProviderContainer container;
  final _SyntheticArtistRepository artists;
  final _FollowingArtworkRepository artworks;
}

List<ArtworkDetail> _details() {
  const artist = Artist(id: _artistId, name: '合成画师', isFollowed: false);
  final images = ImageVariants(
    large: Uri.parse('asset:///assets/demo/night.webp'),
  );
  final size = ImageSize(width: 800, height: 600);
  return [
    for (final (id, title, kind) in [
      (_illustrationId, '合成插画', ArtworkKind.illustration),
      (_mangaId, '合成漫画', ArtworkKind.manga),
    ])
      ArtworkDetail(
        artwork: Artwork(
          id: id,
          title: title,
          artist: artist,
          images: images,
          size: size,
          kind: kind,
          pageCount: 1,
          isBookmarked: false,
        ),
        pages: [ArtworkPage(index: 0, images: images, size: size)],
      ),
  ];
}

final class _SyntheticArtistRepository implements ArtistRepository {
  _SyntheticArtistRepository(this.details);

  final List<ArtworkDetail> details;
  final follows = <String, BookmarkVisibility>{};
  final queries = <ArtistQuery>[];

  Artist _artist(String id) => Artist(
    id: id,
    name: id == _viewerId ? '合成观看者' : '合成画师',
    isFollowed: follows.containsKey(id),
  );

  @override
  Future<ArtistDetail> getDetail(
    String artistId, {
    CancellationSignal? cancellation,
  }) async {
    cancellation?.throwIfCancelled();
    if (artistId != _artistId && artistId != _viewerId) {
      throw const AppFailure(AppFailureKind.notFound);
    }
    return ArtistDetail(
      artist: _artist(artistId),
      description: artistId == _artistId ? '合成画师的个人介绍' : '',
      illustrationCount: artistId == _artistId ? 1 : 0,
      mangaCount: artistId == _artistId ? 1 : 0,
      followingCount: artistId == _viewerId ? follows.length : 0,
      myPixivCount: 0,
    );
  }

  @override
  Future<PageResult<ArtistPreview>> fetchArtists(
    ArtistQuery query, {
    PageCursor? cursor,
    CancellationSignal? cancellation,
  }) async {
    cancellation?.throwIfCancelled();
    queries.add(query);
    final include = switch (query) {
      RecommendedArtistsQuery() => true,
      SearchArtistsQuery(:final word) => '合成画师'.contains(word),
      FollowingArtistsQuery(:final userId, :final visibility) =>
        userId == _viewerId && follows[_artistId] == visibility,
      FollowersQuery() || MyPixivQuery() => false,
    };
    return PageResult(
      items: [
        if (include)
          ArtistPreview(
            artist: _artist(_artistId),
            artworks: details.map((detail) => detail.artwork).toList(),
          ),
      ],
    );
  }

  @override
  Future<void> addFollow(
    String artistId, {
    required BookmarkVisibility visibility,
    CancellationSignal? cancellation,
  }) async {
    cancellation?.throwIfCancelled();
    follows[artistId] = visibility;
  }

  @override
  Future<void> removeFollow(
    String artistId, {
    CancellationSignal? cancellation,
  }) async {
    cancellation?.throwIfCancelled();
    follows.remove(artistId);
  }
}

final class _FollowingArtworkRepository extends DemoArtworkRepository {
  _FollowingArtworkRepository(this.details, this.artists)
    : super(details: details);

  final List<ArtworkDetail> details;
  final _SyntheticArtistRepository artists;
  final detailIds = <String>[];

  @override
  Future<PageResult<Artwork>> fetchFeed(
    FeedQuery query, {
    PageCursor? cursor,
    CancellationSignal? cancellation,
  }) async {
    cancellation?.throwIfCancelled();
    if (query is FollowingFeedQuery) {
      return PageResult(
        items: details
            .map((detail) => detail.artwork)
            .where(
              (artwork) =>
                  artists.follows[artwork.artist.id] == query.visibility,
            )
            .toList(),
      );
    }
    return super.fetchFeed(query, cursor: cursor, cancellation: cancellation);
  }

  @override
  Future<ArtworkDetail> getDetail(
    String artworkId, {
    CancellationSignal? cancellation,
  }) {
    detailIds.add(artworkId);
    return super.getDetail(artworkId, cancellation: cancellation);
  }
}

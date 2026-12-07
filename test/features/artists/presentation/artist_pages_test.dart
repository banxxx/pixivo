import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/app/theme/app_theme.dart';
import 'package:pixivo/core/errors/app_failure.dart';
import 'package:pixivo/core/network/cancellation_signal.dart';
import 'package:pixivo/core/pagination/page_cursor.dart';
import 'package:pixivo/core/pagination/page_result.dart';
import 'package:pixivo/features/artists/application/artist_providers.dart';
import 'package:pixivo/features/artists/domain/artist_detail.dart';
import 'package:pixivo/features/artists/domain/artist_preview.dart';
import 'package:pixivo/features/artists/domain/artist_query.dart';
import 'package:pixivo/features/artists/domain/artist_repository.dart';
import 'package:pixivo/features/artists/presentation/artist_follow_button.dart';
import 'package:pixivo/features/artists/presentation/artist_list_page.dart';
import 'package:pixivo/features/artists/presentation/artist_page.dart';
import 'package:pixivo/features/artists/presentation/artist_row.dart';
import 'package:pixivo/features/artists/presentation/following_page.dart';
import 'package:pixivo/features/artworks/application/artwork_providers.dart';
import 'package:pixivo/features/artworks/data/demo_artwork_repository.dart';
import 'package:pixivo/features/artworks/domain/artist.dart';
import 'package:pixivo/features/artworks/domain/artwork.dart';
import 'package:pixivo/features/artworks/domain/bookmark_visibility.dart';
import 'package:pixivo/features/artworks/domain/feed_query.dart';
import 'package:pixivo/features/artworks/domain/image_variants.dart';
import 'package:pixivo/features/artworks/presentation/widgets/artwork_image.dart';
import 'package:pixivo/features/auth/application/auth_providers.dart';

void main() {
  testWidgets('one to three author previews keep equal thumbnail sizes', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 720);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await _mount(
      tester,
      _Artists(),
      Scaffold(
        body: SingleChildScrollView(
          child: Column(
            children: [
              for (final count in [1, 2, 3])
                ArtistRow(
                  preview: ArtistPreview(
                    artist: _artist,
                    artworks: [
                      for (var index = 0; index < count; index++)
                        Artwork(
                          id: 'synthetic-preview-$count-$index',
                          title: '合成作品',
                          artist: _artist,
                          images: const ImageVariants(),
                        ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
      textScale: 1.8,
    );
    final previews = find.byType(ArtworkImage, skipOffstage: false);
    expect(previews, findsNWidgets(6));
    for (var index = 0; index < 6; index++) {
      expect(tester.getSize(previews.at(index)), const Size(92, 92));
    }
    expect(tester.takeException(), isNull);
  });

  testWidgets('artist profile keeps unknown totals absent and switches works', (
    tester,
  ) async {
    final artists = _Artists();
    final artworks = _Artworks();
    await _mount(
      tester,
      artists,
      const ArtistPage(artistId: 'synthetic-artist'),
      artworks: artworks,
    );
    expect(find.text('合成画师'), findsOneWidget);
    expect(find.text('插画'), findsOneWidget);
    expect(find.text('漫画'), findsOneWidget);
    expect(find.text('简介'), findsOneWidget);
    expect(find.text('粉丝 0'), findsNothing);
    expect(find.text('关注 0'), findsNothing);
    expect(find.text('暂无可展示的插画'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('artist-works-manga')));
    await tester.pumpAndSettle();
    expect(
      artworks.queries.last,
      FeedQuery.artistWorks(
        artistId: 'synthetic-artist',
        contentType: ArtworkContentType.manga,
      ),
    );
    expect(find.text('暂无可展示的漫画'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('missing artist id does not fetch profile or works', (
    tester,
  ) async {
    final artists = _Artists();
    final artworks = _Artworks();
    await _mount(
      tester,
      artists,
      const ArtistPage(artistId: ' '),
      artworks: artworks,
    );
    expect(find.text('缺少作者信息'), findsOneWidget);
    expect(artists.detailCalls, 0);
    expect(artworks.queries, isEmpty);
  });

  testWidgets('unavailable profile retries without reloading work results', (
    tester,
  ) async {
    final artists = _Artists()
      ..detailFailure = const AppFailure(AppFailureKind.notFound);
    final artworks = _Artworks();
    await _mount(
      tester,
      artists,
      const ArtistPage(artistId: 'synthetic-artist'),
      artworks: artworks,
    );
    expect(find.text('作者不存在或资料已不可见'), findsOneWidget);
    expect(find.text('暂无可展示的插画'), findsOneWidget);
    artists.detailFailure = null;
    await tester.tap(find.text('重试'));
    await tester.pumpAndSettle();
    expect(find.text('合成画师'), findsOneWidget);
    expect(artworks.queries, hasLength(1));
    expect(artists.detailCalls, 2);
  });

  testWidgets('follow explicitly chooses visibility and synchronizes buttons', (
    tester,
  ) async {
    final artists = _Artists();
    await _mount(
      tester,
      artists,
      const Scaffold(
        body: Column(
          children: [
            ArtistFollowButton(artist: _artist),
            ArtistFollowButton(artist: _artist),
          ],
        ),
      ),
    );
    await tester.tap(find.text('关注').first);
    await tester.pumpAndSettle();
    expect(artists.writes, isEmpty);
    await tester.tap(find.text('私密关注'));
    await tester.pumpAndSettle();
    expect(artists.writes, [(true, BookmarkVisibility.private)]);
    expect(find.text('已私密关注'), findsNWidgets(2));

    await tester.tap(find.text('已私密关注').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('取消关注'));
    await tester.pumpAndSettle();
    expect(artists.writes.last, (false, null));
    expect(find.text('关注'), findsNWidgets(2));
    expect(tester.takeException(), isNull);
  });

  testWidgets('unknown follow status reads before presenting a write', (
    tester,
  ) async {
    final artists = _Artists();
    await _mount(
      tester,
      artists,
      const Scaffold(
        body: ArtistFollowButton(
          artist: Artist(id: 'synthetic-artist', name: '合成画师'),
        ),
      ),
    );
    expect(find.text('确认关注状态'), findsOneWidget);
    await tester.tap(find.text('确认关注状态'));
    await tester.pumpAndSettle();
    expect(artists.detailCalls, 1);
    expect(artists.writes, isEmpty);
    expect(find.text('关注'), findsOneWidget);
  });

  testWidgets('own profile hides follow action and shows private relations', (
    tester,
  ) async {
    await _mount(
      tester,
      _Artists(),
      const ArtistPage(artistId: 'synthetic-artist'),
      currentUserId: 'synthetic-artist',
    );
    expect(
      find.byKey(const ValueKey('artist-follow-synthetic-artist')),
      findsNothing,
    );
    await tester.tap(find.byKey(const ValueKey('artist-works-about')));
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey('artist-private-following')),
      findsOneWidget,
    );
  });

  testWidgets('private relations of another user never start a request', (
    tester,
  ) async {
    final artists = _Artists();
    await _mount(
      tester,
      artists,
      ArtistListPage(
        query: ArtistQuery.following(
          userId: 'synthetic-other',
          visibility: BookmarkVisibility.private,
        ),
        title: '关注画师',
      ),
    );
    expect(find.text('仅可查看自己的私密关注'), findsOneWidget);
    expect(artists.queries, isEmpty);
  });

  testWidgets('private entry keeps the relation title when switching scope', (
    tester,
  ) async {
    final artists = _Artists();
    await _mount(
      tester,
      artists,
      ArtistListPage(
        query: ArtistQuery.following(
          userId: 'synthetic-viewer',
          visibility: BookmarkVisibility.private,
        ),
        title: '私密关注',
      ),
    );
    expect(find.text('作者关系'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('artist-relation-visibility')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('公开关注').last);
    await tester.pumpAndSettle();
    expect(
      artists.queries.last,
      ArtistQuery.following(userId: 'synthetic-viewer'),
    );
    expect(find.text('作者关系'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('artist-relation-visibility')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('私密关注').last);
    await tester.pumpAndSettle();
    expect(
      artists.queries.last,
      ArtistQuery.following(
        userId: 'synthetic-viewer',
        visibility: BookmarkVisibility.private,
      ),
    );
    expect(find.text('作者关系'), findsOneWidget);
  });

  testWidgets('append failure keeps authors visible and supports retry', (
    tester,
  ) async {
    final artists = _Artists()
      ..hasNext = true
      ..appendFailure = const AppFailure(AppFailureKind.network);
    await _mount(
      tester,
      artists,
      const ArtistListPage(query: ArtistQuery.recommended(), title: '推荐作者'),
    );
    await tester.tap(find.text('加载更多'));
    await tester.pumpAndSettle();
    expect(find.text('合成画师'), findsOneWidget);
    expect(find.text('更多作者加载失败'), findsOneWidget);
    artists.appendFailure = null;
    await tester.tap(find.text('重试'));
    await tester.pumpAndSettle();
    expect(find.text('合成画师'), findsOneWidget);
    expect(find.text('下一页画师'), findsOneWidget);
    expect(find.text('更多作者加载失败'), findsNothing);
  });

  testWidgets('following feed switches visibility with independent queries', (
    tester,
  ) async {
    final artworks = _Artworks();
    await _mount(tester, _Artists(), const FollowingPage(), artworks: artworks);
    expect(artworks.queries.last, const FeedQuery.following());
    await tester.tap(find.byKey(const ValueKey('following-visibility')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('私密关注'));
    await tester.pumpAndSettle();
    expect(
      artworks.queries.last,
      const FeedQuery.following(visibility: BookmarkVisibility.private),
    );
    expect(find.text('暂无关注动态'), findsOneWidget);
  });

  testWidgets('artist profile and list fit narrow screens with large text', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 720);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await _mount(
      tester,
      _Artists(),
      const ArtistPage(artistId: 'synthetic-artist'),
      textScale: 1.8,
    );
    await tester.drag(find.byType(CustomScrollView), const Offset(0, -280));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await _mount(
      tester,
      _Artists(),
      const ArtistListPage(query: ArtistQuery.recommended(), title: '推荐作者'),
      textScale: 1.8,
    );
    await tester.tap(find.text('关注'));
    await tester.pumpAndSettle();
    expect(find.text('私密关注'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}

const _artist = Artist(id: 'synthetic-artist', name: '合成画师', isFollowed: false);

Future<void> _mount(
  WidgetTester tester,
  _Artists artists,
  Widget home, {
  _Artworks? artworks,
  String currentUserId = 'synthetic-viewer',
  double textScale = 1,
}) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        artistRepositoryProvider.overrideWithValue(artists),
        artworkRepositoryProvider.overrideWithValue(artworks ?? _Artworks()),
        currentUserIdProvider.overrideWithValue(currentUserId),
      ],
      child: MaterialApp(
        theme: AppTheme.light,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: TextScaler.linear(textScale)),
          child: child!,
        ),
        home: home,
      ),
    ),
  );
  await tester.pumpAndSettle();
}

class _Artists implements ArtistRepository {
  bool followed = false;
  int detailCalls = 0;
  AppFailure? detailFailure;
  AppFailure? appendFailure;
  bool hasNext = false;
  final queries = <ArtistQuery>[];
  final writes = <(bool, BookmarkVisibility?)>[];

  Artist get artist =>
      Artist(id: 'synthetic-artist', name: '合成画师', isFollowed: followed);

  @override
  Future<ArtistDetail> getDetail(
    String artistId, {
    CancellationSignal? cancellation,
  }) async {
    detailCalls++;
    if (detailFailure != null) throw detailFailure!;
    return ArtistDetail(artist: artist, description: '仅用于验证布局的合成资料。');
  }

  @override
  Future<PageResult<ArtistPreview>> fetchArtists(
    ArtistQuery query, {
    PageCursor? cursor,
    CancellationSignal? cancellation,
  }) async {
    queries.add(query);
    if (cursor != null && appendFailure != null) throw appendFailure!;
    if (cursor != null) {
      return PageResult(
        items: [
          ArtistPreview(
            artist: const Artist(
              id: 'synthetic-next',
              name: '下一页画师',
              isFollowed: false,
            ),
          ),
        ],
      );
    }
    return PageResult(
      items: [ArtistPreview(artist: artist)],
      nextCursor: hasNext ? const _Cursor() : null,
    );
  }

  @override
  Future<void> addFollow(
    String artistId, {
    required BookmarkVisibility visibility,
    CancellationSignal? cancellation,
  }) async {
    writes.add((true, visibility));
    followed = true;
  }

  @override
  Future<void> removeFollow(
    String artistId, {
    CancellationSignal? cancellation,
  }) async {
    writes.add((false, null));
    followed = false;
  }
}

class _Artworks extends DemoArtworkRepository {
  final queries = <FeedQuery>[];

  @override
  Future<PageResult<Artwork>> fetchFeed(
    FeedQuery query, {
    PageCursor? cursor,
    CancellationSignal? cancellation,
  }) async {
    queries.add(query);
    return PageResult(items: const []);
  }
}

final class _Cursor implements PageCursor {
  const _Cursor();
}

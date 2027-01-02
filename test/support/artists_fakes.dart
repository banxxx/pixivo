import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/app/app.dart';
import 'package:pixivo/app/router.dart';
import 'package:pixivo/core/errors/app_failure.dart';
import 'package:pixivo/core/images/image_cache_service_provider.dart';
import 'package:pixivo/core/network/cancellation_signal.dart';
import 'package:pixivo/core/pagination/page_cursor.dart';
import 'package:pixivo/core/pagination/page_result.dart';
import 'package:pixivo/features/artists/application/artist_browse_state.dart';
import 'package:pixivo/features/artists/application/artist_link_actions_provider.dart';
import 'package:pixivo/features/artists/application/artist_providers.dart';
import 'package:pixivo/features/artists/domain/artist_detail.dart';
import 'package:pixivo/features/artists/domain/artist_link_actions.dart';
import 'package:pixivo/features/artists/domain/artist_preview.dart';
import 'package:pixivo/features/artists/domain/artist_query.dart';
import 'package:pixivo/features/artists/domain/artist_repository.dart';
import 'package:pixivo/features/artworks/application/artwork_account_scope.dart';
import 'package:pixivo/features/artworks/application/artwork_providers.dart';
import 'package:pixivo/features/artworks/data/demo_artwork_repository.dart';
import 'package:pixivo/features/artworks/domain/artist.dart';
import 'package:pixivo/features/artworks/domain/artwork.dart';
import 'package:pixivo/features/artworks/domain/artwork_detail.dart';
import 'package:pixivo/features/artworks/domain/bookmark_visibility.dart';
import 'package:pixivo/features/artworks/domain/feed_query.dart';
import 'package:pixivo/features/artworks/domain/image_size.dart';
import 'package:pixivo/features/artworks/domain/image_variants.dart';
import 'package:pixivo/features/auth/application/auth_providers.dart';
import 'package:pixivo/features/content_control/application/content_control_providers.dart';
import 'package:pixivo/features/content_control/application/official_mute_provider.dart';
import 'package:pixivo/features/novels/application/novel_providers.dart';
import 'package:pixivo/features/novels/domain/novel.dart';
import 'package:pixivo/features/novels/domain/novel_repository.dart';
import 'package:pixivo/features/settings/application/app_preferences_provider.dart';
import 'package:pixivo/features/discover/application/discovery_providers.dart';
import 'package:pixivo/features/discover/data/demo_discovery_repository.dart';

import 'content_fakes.dart';
import 'detail_fakes.dart';
import 'viewer_fakes.dart';

const artistsUserId = '910001', artistsViewerId = '919999';
Artist syntheticArtist([String id = artistsUserId]) => Artist(
  id: id,
  name: id == artistsUserId ? '合成画师' : '合成作者 $id',
  isFollowed: false,
  avatarUrl: Uri.parse('asset:///assets/demo/silver.webp'),
);
List<Artwork> artistWorks({bool sensitive = false}) => [
  for (var i = 0; i < 8; i++)
    Artwork(
      id: (920001 + i).toString(),
      title: '合成作品 $i',
      artist: syntheticArtist(),
      kind: i == 1 || i == 3 ? ArtworkKind.manga : ArtworkKind.illustration,
      images: ImageVariants(
        large: Uri.parse('asset:///assets/demo/${viewerAssets[i % 5]}.webp'),
      ),
      size: ImageSize(width: 768, height: i.isEven ? 1024 : 1376),
      pageCount: i == 1 || i == 3 ? 8 : 1,
      isBookmarked: false,
      createdAt: i == 7 ? null : DateTime(2026, 12, 7 - (i ~/ 3), 10 - i),
      ageRestriction: sensitive ? 1 : 0,
    ),
];

final class ArtistsCursor implements PageCursor {
  const ArtistsCursor();
}

class ArtistsWorks extends DemoArtworkRepository {
  ArtistsWorks({List<Artwork>? items})
    : items = items ?? artistWorks(),
      super(
        details: [
          for (final a in items ?? artistWorks()) ArtworkDetail(artwork: a),
        ],
      );
  final List<Artwork> items;
  final calls = <(FeedQuery, PageCursor?)>[];
  bool emptyFirst = false, failAppend = false, failInitial = false;
  @override
  Future<PageResult<Artwork>> fetchFeed(
    FeedQuery query, {
    PageCursor? cursor,
    CancellationSignal? cancellation,
  }) async {
    calls.add((query, cursor));
    if (failInitial || cursor != null && failAppend) {
      throw const AppFailure(AppFailureKind.network);
    }
    final selected = switch (query) {
      ArtistWorksFeedQuery(:final contentType) =>
        items
            .where(
              (a) => contentType == ArtworkContentType.manga
                  ? a.kind == ArtworkKind.manga
                  : a.kind != ArtworkKind.manga,
            )
            .toList(),
      BookmarksFeedQuery() => items.take(4).toList(),
      _ => items,
    };
    return PageResult(
      items: emptyFirst && cursor == null ? [] : selected,
      nextCursor: emptyFirst && cursor == null ? const ArtistsCursor() : null,
    );
  }
}

class ArtistsRepository implements ArtistRepository {
  bool failDetail = false,
      missing = false,
      failList = false,
      failRecommended = false,
      hasMore = false,
      failAppend = false;
  bool followed = false;
  final detailCalls = <String>[],
      calls = <(ArtistQuery, PageCursor?)>[],
      writes = <(String, bool, BookmarkVisibility?)>[];
  Completer<ArtistDetail>? pendingDetail;
  ArtistDetail detail(String id) => ArtistDetail(
    artist: Artist(
      id: id,
      name: syntheticArtist(id).name,
      avatarUrl: syntheticArtist(id).avatarUrl,
      isFollowed: followed,
    ),
    accountName: missing ? null : 'synthetic_artist',
    description: missing ? '' : '这里是合成画师资料，用于界面与交互验证。\n作品和资料均来自隔离测试。',
    backgroundImageUrl: missing
        ? null
        : Uri.parse('asset:///assets/demo/window.webp'),
    illustrationCount: missing ? null : 6,
    mangaCount: missing ? null : 2,
    novelCount: missing ? null : 3,
    publicBookmarkCount: missing ? null : 4,
    followingCount: missing ? null : 12,
    followerCount: missing ? null : 28,
    myPixivCount: missing ? null : 3,
    webpage: missing
        ? null
        : Uri.parse('https://portfolio.example.invalid/artist'),
    socialUrl: missing
        ? null
        : Uri.parse('https://social.example.invalid/artist'),
    region: missing ? null : '合成地区',
    job: missing ? null : '插画创作',
    birthday: missing ? null : '12-07',
  );
  @override
  Future<ArtistDetail> getDetail(
    String id, {
    CancellationSignal? cancellation,
  }) async {
    detailCalls.add(id);
    if (failDetail) throw const AppFailure(AppFailureKind.network);
    return pendingDetail == null ? detail(id) : await pendingDetail!.future;
  }

  @override
  Future<PageResult<ArtistPreview>> fetchArtists(
    ArtistQuery query, {
    PageCursor? cursor,
    CancellationSignal? cancellation,
  }) async {
    calls.add((query, cursor));
    if (failList ||
        failRecommended && query is RecommendedArtistsQuery ||
        failAppend && cursor != null) {
      throw const AppFailure(AppFailureKind.network);
    }
    return PageResult(
      items: [
        for (var i = cursor == null ? 0 : 6; i < (cursor == null ? 6 : 8); i++)
          ArtistPreview(
            artist: syntheticArtist((910001 + i).toString()),
            accountName: 'synthetic_$i',
          ),
      ],
      nextCursor: hasMore && cursor == null ? const ArtistsCursor() : null,
    );
  }

  @override
  Future<void> addFollow(
    String id, {
    required BookmarkVisibility visibility,
    CancellationSignal? cancellation,
  }) async {
    writes.add((id, true, visibility));
    followed = true;
  }

  @override
  Future<void> removeFollow(
    String id, {
    CancellationSignal? cancellation,
  }) async {
    writes.add((id, false, null));
    followed = false;
  }
}

class ArtistsNovels implements NovelRepository {
  List<Novel> items = [
    for (var i = 0; i < 3; i++)
      Novel(
        id: (930001 + i).toString(),
        title: '合成小说 $i',
        author: syntheticArtist(),
        cover: Uri.parse('asset:///assets/demo/${viewerAssets[i]}.webp'),
        tags: ['日常', '原创'],
        textLength: 3400 + i * 200,
        bookmarkCount: 32 + i,
        createdAt: i == 2 ? null : DateTime(2026, 12, 7 - i, 8),
        isBookmarked: false,
      ),
  ];
  final calls = <(NovelQuery, PageCursor?)>[];
  bool fail = false, hasMore = false, failAppend = false;
  @override
  Future<PageResult<Novel>> fetch(
    NovelQuery query, {
    PageCursor? cursor,
    CancellationSignal? cancellation,
  }) async {
    calls.add((query, cursor));
    if (fail || failAppend && cursor != null) {
      throw const AppFailure(AppFailureKind.network);
    }
    return PageResult(
      items: items,
      nextCursor: hasMore && cursor == null ? const ArtistsCursor() : null,
    );
  }

  @override
  Future<Novel> detail(String id, {CancellationSignal? cancellation}) async =>
      items.firstWhere((n) => n.id == id);
  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnsupportedError('Unrequested synthetic novel operation');
}

class ArtistsLinks implements ArtistLinkActions {
  final calls = <Uri>[];
  bool opened = true;
  Completer<bool>? pending;
  @override
  Future<bool> open(Uri uri) async {
    calls.add(uri);
    return pending == null ? opened : await pending!.future;
  }
}

/// Isolated repositories and adapters only. Does not run production main.
class ArtistsFixture {
  ArtistsFixture({ArtistsWorks? works}) {
    artworks = works ?? ArtistsWorks();
    activeArtists = artists;
    activeLinks = links;
    container = ProviderContainer(
      overrides: [
        discoveryRepositoryProvider.overrideWithValue(
          DemoDiscoveryRepository(),
        ),
        artistRepositoryProvider.overrideWith((ref) => activeArtists),
        artworkRepositoryProvider.overrideWithValue(artworks),
        novelRepositoryProvider.overrideWithValue(novels),
        artistLinkActionsProvider.overrideWith((ref) => activeLinks),
        artworkAccountScopeProvider.overrideWith(
          (ref) => ref.watch(viewerScopeProvider),
        ),
        currentUserIdProvider.overrideWith((ref) => viewerId),
        followingClockProvider.overrideWithValue(
          () => DateTime(2026, 12, 7, 12),
        ),
        contentControlsRepositoryProvider.overrideWithValue(local),
        accountContentRepositoryProvider.overrideWithValue(
          SyntheticAccountContent(),
        ),
        officialMuteRepositoryProvider.overrideWithValue(
          SyntheticOfficialMute(),
        ),
        appPreferencesRepositoryProvider.overrideWithValue(preferences),
        imageCacheServiceProvider.overrideWithValue(images),
        networkAccessProvider.overrideWith(
          (ref) => Stream.value(NetworkAccess.wifi),
        ),
      ],
    );
  }
  late final ArtistsWorks artworks;
  final artists = ArtistsRepository(),
      novels = ArtistsNovels(),
      links = ArtistsLinks(),
      images = ViewerImages(),
      local = SyntheticContentControls(),
      preferences = DetailPreferences();
  late ArtistsRepository activeArtists;
  late ArtistsLinks activeLinks;
  String viewerId = artistsViewerId;
  late final ProviderContainer container;
  Future<void> mount(
    WidgetTester t, {
    String route = '/artists/910001',
    GlobalKey? captureKey,
  }) async {
    container.read(appRouterProvider).go(route);
    await t.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: RepaintBoundary(key: captureKey, child: const PixivoApp()),
      ),
    );
    await settleViewer(t);
  }

  void dispose() => container.dispose();
}

Future<void> artistsTap(WidgetTester t, String key) async {
  final finder = find.byKey(ValueKey(key));
  await t.ensureVisible(finder);
  await t.tap(finder);
  await settleViewer(t);
}

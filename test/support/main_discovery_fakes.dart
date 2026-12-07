import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/app/app.dart';
import 'package:pixivo/app/router.dart';
import 'package:pixivo/core/errors/app_failure.dart';
import 'package:pixivo/core/network/cancellation_signal.dart';
import 'package:pixivo/core/pagination/page_cursor.dart';
import 'package:pixivo/core/pagination/page_result.dart';
import 'package:pixivo/features/artists/application/artist_providers.dart';
import 'package:pixivo/features/artists/data/demo_artist_repository.dart';
import 'package:pixivo/features/artists/domain/artist_detail.dart';
import 'package:pixivo/features/artists/domain/artist_preview.dart';
import 'package:pixivo/features/artists/domain/artist_query.dart';
import 'package:pixivo/features/artists/domain/artist_repository.dart';
import 'package:pixivo/features/artworks/application/artwork_providers.dart';
import 'package:pixivo/features/artworks/data/demo_artwork_repository.dart';
import 'package:pixivo/features/artworks/domain/artist.dart';
import 'package:pixivo/features/artworks/domain/artwork.dart';
import 'package:pixivo/features/artworks/domain/artwork_detail.dart';
import 'package:pixivo/features/artworks/domain/artwork_page.dart';
import 'package:pixivo/features/artworks/domain/artwork_tag.dart';
import 'package:pixivo/features/artworks/domain/bookmark_visibility.dart';
import 'package:pixivo/features/artworks/domain/feed_query.dart';
import 'package:pixivo/features/artworks/domain/image_size.dart';
import 'package:pixivo/features/artworks/domain/image_variants.dart';
import 'package:pixivo/features/discover/application/discovery_providers.dart';
import 'package:pixivo/features/discover/domain/discovery_repository.dart';
import 'package:pixivo/features/discover/domain/trending_tag.dart';
import 'package:pixivo/features/settings/application/app_preferences_provider.dart';
import 'package:pixivo/features/spotlights/application/spotlight_providers.dart';
import 'package:pixivo/features/spotlights/domain/spotlight.dart';

import 'settings_fakes.dart';

/// Only authored metadata, bundled sample images and memory repositories.
final mainDiscoveryDetails = [for (var i = 0; i < 6; i++) _detail(i)];
ArtworkDetail _detail(int i) {
  const files = ['night', 'lace', 'pumpkin', 'silver', 'window', 'twins'];
  const titles = ['夜行电车', '午后花园', 'グレーターポムケン', '蓝调肖像', '窗边的午后', '双子的花园'];
  final images = ImageVariants(
    large: Uri.parse('asset:///assets/demo/${files[i]}.webp'),
  );
  final size = ImageSize(width: 173, height: [240, 200, 180, 250, 210, 160][i]);
  return ArtworkDetail(
    artwork: Artwork(
      id: 'synthetic-main-$i',
      title: titles[i],
      artist: Artist(
        id: 'synthetic-author-${i ~/ 2}',
        name: '合成作者 ${i ~/ 2 + 1}',
        avatarUrl: images.large,
        isFollowed: i < 2,
      ),
      kind: ArtworkKind.illustration,
      images: images,
      size: size,
      pageCount: i == 0 ? 8 : 1,
      isBookmarked: false,
      ageRestriction: i == 5 ? 1 : 0,
      tags: [ArtworkTag(name: '夜景')],
    ),
    pages: [ArtworkPage(index: 0, images: images, size: size)],
  );
}

class MainArtworks extends DemoArtworkRepository {
  MainArtworks({super.pageSize = 20, List<ArtworkDetail>? details})
    : super(details: details ?? mainDiscoveryDetails, follows: (_, _) => true);
  final queries = <FeedQuery>[];
  bool fail = false;
  bool failMore = false;
  @override
  Future<PageResult<Artwork>> fetchFeed(
    FeedQuery query, {
    PageCursor? cursor,
    CancellationSignal? cancellation,
  }) {
    queries.add(query);
    if (fail || (cursor != null && failMore)) {
      return Future.error(const AppFailure(AppFailureKind.network));
    }
    return super.fetchFeed(query, cursor: cursor, cancellation: cancellation);
  }
}

class MainTags implements DiscoveryRepository {
  bool fail = false;
  int calls = 0;
  Completer<List<TrendingTag>>? pending;
  List<TrendingTag> items = [
    for (var i = 0; i < 8; i++)
      TrendingTag(
        name: ['夜景', '少女', '奇幻', '日常', '原创', '风景', '动物', '花'][i],
        translatedName: [
          'Night view',
          'Girl',
          'Fantasy',
          'Daily life',
          'Original',
          'Landscape',
          'Animal',
          'Flower',
        ][i],
        artwork: mainDiscoveryDetails[i % 6].artwork,
      ),
  ];
  @override
  Future<List<TrendingTag>> fetchTrendingTags({
    CancellationSignal? cancellation,
  }) async {
    calls++;
    if (fail) throw const AppFailure(AppFailureKind.network);
    return pending?.future ?? items;
  }
}

class MainSpotlights implements SpotlightRepository {
  bool fail = false;
  int calls = 0;
  List<SpotlightArticle> items = [
    for (var i = 0; i < 3; i++)
      SpotlightArticle(
        id: '${900001 + i}',
        title: i == 0 ? '相似却又截然不同' : '合成特辑 ${i + 1}',
        url: Uri.https('www.pixivision.net', '/zh/a/${900001 + i}'),
        thumbnail: Uri.parse(
          'asset:///assets/demo/${i == 0 ? 'twins' : 'window'}.webp',
        ),
        category: '双胞胎插画特辑',
      ),
  ];
  @override
  Future<PageResult<SpotlightArticle>> fetch(
    SpotlightCategory category, {
    PageCursor? cursor,
    CancellationSignal? cancellation,
  }) async {
    calls++;
    if (fail) throw const AppFailure(AppFailureKind.network);
    return PageResult(items: items);
  }
}

class MainArtists implements ArtistRepository {
  MainArtists({int pageSize = 12})
    : delegate = DemoArtistRepository(
        artworks: mainDiscoveryDetails.map((d) => d.artwork).toList(),
        pageSize: pageSize,
      );
  final DemoArtistRepository delegate;
  bool fail = false;
  int calls = 0;
  @override
  Future<PageResult<ArtistPreview>> fetchArtists(
    ArtistQuery query, {
    PageCursor? cursor,
    CancellationSignal? cancellation,
  }) async {
    calls++;
    if (fail) throw const AppFailure(AppFailureKind.network);
    final page = await delegate.fetchArtists(
      query,
      cursor: cursor,
      cancellation: cancellation,
    );
    return PageResult(
      items: [
        for (final p in page.items)
          ArtistPreview(
            artist: p.artist,
            accountName: 'synthetic_${p.artist.id!.split('-').last}',
            artworks: mainDiscoveryDetails
                .take(3)
                .map((d) => d.artwork)
                .toList(),
          ),
      ],
      nextCursor: page.nextCursor,
    );
  }

  @override
  Future<ArtistDetail> getDetail(
    String id, {
    CancellationSignal? cancellation,
  }) => delegate.getDetail(id, cancellation: cancellation);
  @override
  Future<void> addFollow(
    String id, {
    required BookmarkVisibility visibility,
    CancellationSignal? cancellation,
  }) => delegate.addFollow(
    id,
    visibility: visibility,
    cancellation: cancellation,
  );
  @override
  Future<void> removeFollow(String id, {CancellationSignal? cancellation}) =>
      delegate.removeFollow(id, cancellation: cancellation);
}

class MainDiscoveryFixture {
  MainDiscoveryFixture({
    int pageSize = 20,
    int artistPageSize = 12,
    List<ArtworkDetail>? details,
  }) {
    artworks = MainArtworks(pageSize: pageSize, details: details);
    artists = MainArtists(pageSize: artistPageSize);
    container = ProviderContainer(
      overrides: [
        artworkRepositoryProvider.overrideWithValue(artworks),
        discoveryRepositoryProvider.overrideWithValue(tags),
        artistRepositoryProvider.overrideWithValue(artists),
        spotlightRepositoryProvider.overrideWithValue(spotlights),
        appPreferencesRepositoryProvider.overrideWithValue(preferences),
      ],
    );
  }
  late final MainArtworks artworks;
  final tags = MainTags();
  final spotlights = MainSpotlights();
  late final MainArtists artists;
  final preferences = SyntheticAppPreferences();
  late final ProviderContainer container;
  Widget app({GlobalKey? captureKey}) => UncontrolledProviderScope(
    container: container,
    child: RepaintBoundary(key: captureKey, child: const PixivoApp()),
  );
  void go(String route) => container.read(appRouterProvider).go(route);
  void dispose() => container.dispose();
}

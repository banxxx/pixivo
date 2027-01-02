import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/app/app.dart';
import 'package:pixivo/app/router.dart';
import 'package:pixivo/core/errors/app_failure.dart';
import 'package:pixivo/core/network/cancellation_signal.dart';
import 'package:pixivo/core/pagination/page_cursor.dart';
import 'package:pixivo/core/pagination/page_result.dart';
import 'package:pixivo/features/artworks/application/artwork_account_scope.dart';
import 'package:pixivo/features/artists/application/artist_providers.dart';
import 'package:pixivo/features/artists/data/demo_artist_repository.dart';
import 'package:pixivo/features/artworks/application/artwork_providers.dart';
import 'package:pixivo/features/artworks/data/demo_artwork_repository.dart';
import 'package:pixivo/features/artworks/domain/artist.dart';
import 'package:pixivo/features/artworks/domain/artwork.dart';
import 'package:pixivo/features/artworks/domain/artwork_detail.dart';
import 'package:pixivo/features/artworks/domain/artwork_page.dart';
import 'package:pixivo/features/artworks/domain/feed_query.dart';
import 'package:pixivo/features/artworks/domain/image_size.dart';
import 'package:pixivo/features/artworks/domain/image_variants.dart';
import 'package:pixivo/features/discover/application/latest_browse_provider.dart';
import 'package:pixivo/features/content_control/application/content_control_providers.dart';
import 'package:pixivo/features/settings/application/app_preferences_provider.dart';
import 'package:pixivo/features/spotlights/application/spotlight_providers.dart';
import 'package:pixivo/features/spotlights/domain/spotlight.dart';
import 'package:pixivo/features/discover/application/discovery_providers.dart';
import 'package:pixivo/features/discover/data/demo_discovery_repository.dart';

import 'settings_fakes.dart';
import 'content_fakes.dart';

final latestSyntheticNow = DateTime.utc(2026, 12, 7, 3);
final syntheticLatestScopeProvider =
    NotifierProvider<LatestSyntheticScope, ArtworkAccountScope>(
      LatestSyntheticScope.new,
    );

class LatestSyntheticScope extends Notifier<ArtworkAccountScope> {
  @override
  ArtworkAccountScope build() => const ArtworkAccountScope(
    accountScope: 'synthetic-latest-A',
    accountEpoch: 0,
  );
  void change() => state = ArtworkAccountScope(
    accountScope: 'synthetic-latest-B',
    accountEpoch: state.accountEpoch + 1,
  );
}

List<ArtworkDetail> latestSyntheticDetails({int count = 16}) => [
  for (var i = 0; i < count; i++) latestSyntheticDetail(i),
];
ArtworkDetail latestSyntheticDetail(int i) {
  final j = i % 4;
  const assets = ['night', 'pumpkin', 'lace', 'window'];
  final images = ImageVariants(
    large: Uri.parse('asset:///assets/demo/${assets[j]}.webp'),
  );
  final size = ImageSize(width: 173, height: [240, 205, 220, 255][j]);
  return ArtworkDetail(
    artwork: Artwork(
      id: 'synthetic-latest-$i',
      title: ['雨后的车站', '南瓜骑士的新草图', '银月与夜', '窗边的午后'][j],
      artist: Artist(
        id: 'synthetic-latest-author-$j',
        name: '合成画师 ${j + 1}',
        avatarUrl: images.large,
      ),
      images: images,
      size: size,
      kind: [
        ArtworkKind.illustration,
        ArtworkKind.illustration,
        ArtworkKind.manga,
        ArtworkKind.ugoira,
      ][j],
      pageCount: [1, 4, 6, 1][j],
      isBookmarked: false,
      createdAt: latestSyntheticNow.subtract(
        Duration(hours: [2, 3, 5, 24][j] + (i ~/ 4) * 48),
      ),
      bookmarkCount: [328, 96, 512, 1024][j],
      viewCount: [12000, 3204, 8760, 23000][j],
      aiType: j == 1 ? 2 : 1,
      ageRestriction: 0,
    ),
    pages: [ArtworkPage(index: 0, images: images, size: size)],
  );
}

class LatestSyntheticArtworks extends DemoArtworkRepository {
  LatestSyntheticArtworks({super.pageSize = 4, List<ArtworkDetail>? details})
    : super(details: details ?? latestSyntheticDetails());
  final calls = <(FeedQuery, PageCursor?)>[];
  final failInitial = <ArtworkContentType>{};
  final failMore = <ArtworkContentType>{};
  Completer<PageResult<Artwork>>? pending;
  Future<PageResult<Artwork>> Function(
    LatestFeedQuery,
    PageCursor?,
    CancellationSignal?,
  )?
  onLatest;
  @override
  Future<PageResult<Artwork>> fetchFeed(
    FeedQuery query, {
    PageCursor? cursor,
    CancellationSignal? cancellation,
  }) {
    calls.add((query, cursor));
    if (query case LatestFeedQuery(:final contentType)) {
      if (onLatest case final fetch?) {
        return fetch(query, cursor, cancellation);
      }
      if (cursor == null && failInitial.contains(contentType) ||
          cursor != null && failMore.contains(contentType)) {
        return Future.error(const AppFailure(AppFailureKind.network));
      }
      if (pending != null) return pending!.future;
    }
    return super.fetchFeed(query, cursor: cursor, cancellation: cancellation);
  }
}

final class SyntheticSpotlightCursor implements PageCursor {
  const SyntheticSpotlightCursor(this.offset, this.category);
  final int offset;
  final SpotlightCategory category;
}

class LatestSyntheticSpotlights implements SpotlightRepository {
  int pageSize = 6;
  bool fail = false, failMore = false;
  final calls = <(SpotlightCategory, PageCursor?)>[];
  bool emptyFirstPage = false;
  List<SpotlightArticle> items = [
    for (var i = 0; i < 8; i++)
      SpotlightArticle(
        id: '${930001 + i}',
        title: [
          '在月光下起舞：银色系插画特辑',
          '用一页漫画讲完一个夏天',
          '画师访谈：光影与纸纹',
          '深夜的城市灯火：夜景插画特辑',
          '南瓜与魔法之夜：奇幻插画特辑',
          '银月纪事：连载背后的故事',
          '合成特辑七',
          '合成特辑八',
        ][i],
        url: Uri.https('www.pixivision.net', '/zh/a/${930001 + i}'),
        thumbnail: Uri.parse(
          'asset:///assets/demo/${['lace', 'window', 'twins', 'night', 'pumpkin', 'silver', 'night', 'lace'][i]}.webp',
        ),
        publishedAt: DateTime(2026, 12, 3 - i),
        category: i.isOdd ? '漫画' : '插画',
        body: '原创合成文章正文，用于隔离验证。',
      ),
  ];
  @override
  Future<PageResult<SpotlightArticle>> fetch(
    SpotlightCategory category, {
    PageCursor? cursor,
    CancellationSignal? cancellation,
  }) async {
    calls.add((category, cursor));
    cancellation?.throwIfCancelled();
    if (emptyFirstPage && cursor == null) {
      return PageResult(
        items: const [],
        nextCursor: SyntheticSpotlightCursor(0, category),
      );
    }
    if (fail || (cursor != null && failMore)) {
      throw const AppFailure(AppFailureKind.network);
    }
    final selected = items
        .where((a) => category == SpotlightCategory.all || a.category == '漫画')
        .toList();
    final saved = cursor as SyntheticSpotlightCursor?;
    final offset = saved?.offset ?? 0;
    if (saved != null && saved.category != category) {
      throw StateError('Wrong category cursor');
    }
    final page = selected.skip(offset).take(pageSize).toList();
    return PageResult(
      items: page,
      nextCursor: offset + page.length < selected.length
          ? SyntheticSpotlightCursor(offset + page.length, category)
          : null,
    );
  }
}

class LatestSpotlightsFixture {
  LatestSpotlightsFixture({int pageSize = 4, List<ArtworkDetail>? details}) {
    artworks = LatestSyntheticArtworks(pageSize: pageSize, details: details);
    container = ProviderContainer(
      overrides: [
        discoveryRepositoryProvider.overrideWithValue(
          DemoDiscoveryRepository(),
        ),
        artworkRepositoryProvider.overrideWithValue(artworks),
        artistRepositoryProvider.overrideWithValue(
          DemoArtistRepository(
            artworks: (details ?? latestSyntheticDetails())
                .map((d) => d.artwork)
                .toList(),
          ),
        ),
        spotlightRepositoryProvider.overrideWithValue(spotlights),
        appPreferencesRepositoryProvider.overrideWithValue(preferences),
        contentControlsRepositoryProvider.overrideWithValue(controls),
        latestClockProvider.overrideWithValue(() => latestSyntheticNow),
        artworkAccountScopeProvider.overrideWith(
          (ref) => ref.watch(syntheticLatestScopeProvider),
        ),
      ],
    );
  }
  late final LatestSyntheticArtworks artworks;
  final spotlights = LatestSyntheticSpotlights();
  final preferences = SyntheticAppPreferences();
  final controls = SyntheticContentControls();
  late final ProviderContainer container;
  Widget app({GlobalKey? captureKey}) => UncontrolledProviderScope(
    container: container,
    child: RepaintBoundary(key: captureKey, child: const PixivoApp()),
  );
  void go(String path) => container.read(appRouterProvider).go(path);
  void dispose() => container.dispose();
}

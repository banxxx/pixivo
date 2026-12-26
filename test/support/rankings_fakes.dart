import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/app/app.dart';
import 'package:pixivo/app/router.dart';
import 'package:pixivo/core/config/demo_interactions.dart';
import 'package:pixivo/core/errors/app_failure.dart';
import 'package:pixivo/core/network/cancellation_signal.dart';
import 'package:pixivo/core/pagination/page_cursor.dart';
import 'package:pixivo/core/pagination/page_result.dart';
import 'package:pixivo/features/artists/application/artist_providers.dart';
import 'package:pixivo/features/artists/data/demo_artist_repository.dart';
import 'package:pixivo/features/artworks/application/artwork_account_scope.dart';
import 'package:pixivo/features/artworks/application/artwork_providers.dart';
import 'package:pixivo/features/artworks/data/demo_artwork_repository.dart';
import 'package:pixivo/features/artworks/domain/artist.dart';
import 'package:pixivo/features/artworks/domain/artwork.dart';
import 'package:pixivo/features/artworks/domain/artwork_detail.dart';
import 'package:pixivo/features/artworks/domain/artwork_page.dart';
import 'package:pixivo/features/artworks/domain/artwork_tag.dart';
import 'package:pixivo/features/artworks/domain/feed_query.dart';
import 'package:pixivo/features/artworks/domain/image_variants.dart';
import 'package:pixivo/features/auth/application/auth_providers.dart';
import 'package:pixivo/features/content_control/application/content_control_providers.dart';
import 'package:pixivo/features/discover/application/discovery_providers.dart';
import 'package:pixivo/features/discover/application/ranking_date.dart';
import 'package:pixivo/features/novels/application/novel_providers.dart';
import 'package:pixivo/features/settings/application/app_preferences_provider.dart';

import 'content_fakes.dart';
import 'main_discovery_fakes.dart' show MainTags;
import 'novel_ranking_fakes.dart' as novel_ranking;
import 'settings_fakes.dart';

final rankingsScopeProvider =
    NotifierProvider<RankingsScope, ArtworkAccountScope>(RankingsScope.new);

class RankingsScope extends Notifier<ArtworkAccountScope> {
  @override
  ArtworkAccountScope build() => const ArtworkAccountScope(
    accountScope: 'synthetic-ranking-A',
    accountEpoch: 0,
  );
  void change() => state = ArtworkAccountScope(
    accountScope: 'synthetic-ranking-B',
    accountEpoch: state.accountEpoch + 1,
  );
}

ArtworkDetail rankingDetail(
  int index, {
  bool missing = false,
  bool ai = false,
  int? pageCount,
}) {
  final images = ImageVariants(
    large: Uri.parse(
      'asset:///assets/demo/${['night', 'silver', 'pumpkin', 'lace', 'window', 'twins'][index % 6]}.webp',
    ),
  );
  return ArtworkDetail(
    artwork: Artwork(
      id: 'synthetic-ranking-$index',
      title: missing
          ? ''
          : ['车站暮色', '银月纪事', '南瓜骑士', '月下花园', '窗边的午后', '远行的伙伴'][index % 6],
      artist: Artist(
        id: missing ? null : 'synthetic-rank-author-$index',
        name: missing ? '' : '合成画师 ${index + 1}',
      ),
      images: images,
      kind: ArtworkKind.illustration,
      pageCount: pageCount,
      isBookmarked: missing ? null : false,
      bookmarkCount: missing
          ? null
          : [42000, 28000, 23000, 19800, 16400, 13200][index % 6],
      tags: missing ? [] : [ArtworkTag(name: '原创'), ArtworkTag(name: '合成插画')],
      aiType: ai ? 2 : 1,
    ),
    pages: [
      for (var page = 0; page < (pageCount ?? 1); page++)
        ArtworkPage(index: page, images: images),
    ],
  );
}

class RankingSyntheticArtworks extends DemoArtworkRepository {
  RankingSyntheticArtworks({super.pageSize = 6, List<ArtworkDetail>? details})
    : super(
        details: details ?? [for (var i = 0; i < 12; i++) rankingDetail(i)],
      );
  final calls = <(RankingFeedQuery, PageCursor?)>[];
  bool failInitial = false, failMore = false;
  Future<PageResult<Artwork>> Function(
    RankingFeedQuery,
    PageCursor?,
    CancellationSignal?,
  )?
  onRanking;
  @override
  Future<PageResult<Artwork>> fetchFeed(
    FeedQuery query, {
    PageCursor? cursor,
    CancellationSignal? cancellation,
  }) {
    if (query is RankingFeedQuery) {
      calls.add((query, cursor));
      if (onRanking case final fetch?) {
        return fetch(query, cursor, cancellation);
      }
      if (cursor == null ? failInitial : failMore) {
        return Future.error(const AppFailure(AppFailureKind.network));
      }
    }
    return super.fetchFeed(query, cursor: cursor, cancellation: cancellation);
  }
}

class RankingsFixture {
  RankingsFixture({
    int pageSize = 6,
    List<ArtworkDetail>? details,
    DateTime Function()? clock,
    bool useDemoCatalogue = false,
    bool samplePeriods = false,
  }) {
    artworks = RankingSyntheticArtworks(pageSize: pageSize, details: details);
    novels = novel_ranking.RankingRemote()..rows = [];
    container = ProviderContainer(
      overrides: [
        if (useDemoCatalogue || samplePeriods)
          enableDemoInteractionsProvider.overrideWithValue(true),
        artworkRepositoryProvider.overrideWithValue(
          useDemoCatalogue ? DemoArtworkRepository(sampleTags: true) : artworks,
        ),
        discoveryRepositoryProvider.overrideWithValue(MainTags()),
        artistRepositoryProvider.overrideWithValue(
          DemoArtistRepository(
            artworks:
                (details ?? [for (var i = 0; i < 12; i++) rankingDetail(i)])
                    .map((d) => d.artwork)
                    .toList(),
          ),
        ),
        contentControlsRepositoryProvider.overrideWithValue(controls),
        appPreferencesRepositoryProvider.overrideWithValue(preferences),
        rankingClockProvider.overrideWithValue(
          clock ?? () => DateTime.utc(2026, 12, 6, 3),
        ),
        currentUserIdProvider.overrideWithValue('synthetic-ranking-user'),
        novelRepositoryProvider.overrideWithValue(novels),
        artworkAccountScopeProvider.overrideWith(
          (ref) => ref.watch(rankingsScopeProvider),
        ),
      ],
    );
  }
  late final RankingSyntheticArtworks artworks;
  late final novel_ranking.RankingRemote novels;
  final controls = SyntheticContentControls();
  final preferences = SyntheticAppPreferences();
  late final ProviderContainer container;
  Widget app({GlobalKey? captureKey}) => UncontrolledProviderScope(
    container: container,
    child: RepaintBoundary(key: captureKey, child: const PixivoApp()),
  );
  void go(String route) => container.read(appRouterProvider).go(route);
  void dispose() => container.dispose();
}

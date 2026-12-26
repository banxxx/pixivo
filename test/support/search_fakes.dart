import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/app/app.dart';
import 'package:pixivo/app/router.dart';
import 'package:pixivo/core/errors/app_failure.dart';
import 'package:pixivo/core/config/demo_interactions.dart';
import 'package:pixivo/core/network/cancellation_signal.dart';
import 'package:pixivo/core/pagination/page_cursor.dart';
import 'package:pixivo/core/pagination/page_result.dart';
import 'package:pixivo/features/artists/application/artist_providers.dart';
import 'package:pixivo/features/artists/data/demo_artist_repository.dart';
import 'package:pixivo/features/artists/domain/artist_preview.dart';
import 'package:pixivo/features/artists/domain/artist_repository.dart';
import 'package:pixivo/features/artists/domain/artist_detail.dart';
import 'package:pixivo/features/artists/domain/artist_query.dart';
import 'package:pixivo/features/artworks/application/artwork_account_scope.dart';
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
import 'package:pixivo/features/auth/application/auth_providers.dart';
import 'package:pixivo/features/content_control/application/content_control_providers.dart';
import 'package:pixivo/features/discover/application/discovery_providers.dart';
import 'package:pixivo/features/history/application/history_controller.dart';
import 'package:pixivo/features/novels/application/novel_providers.dart';
import 'package:pixivo/features/novels/domain/novel.dart';
import 'package:pixivo/features/search/application/search_filters.dart';
import 'package:pixivo/features/settings/application/app_preferences_provider.dart';
import 'package:pixivo/features/tags/application/tag_providers.dart';
import 'package:pixivo/features/tags/domain/tag_actions.dart';

import 'content_fakes.dart';
import 'main_discovery_fakes.dart';
import 'novel_fakes.dart';
import 'rankings_fakes.dart' show rankingsScopeProvider;
import 'settings_fakes.dart';

/// Entirely authored metadata, bundled images, and memory repositories.
ArtworkDetail searchDetail(
  int i, {
  ArtworkKind? kind,
  int? aiType = 1,
  int? count,
}) {
  final images = ImageVariants(
    large: Uri.parse(
      'asset:///assets/demo/${['night', 'lace', 'pumpkin', 'silver', 'window', 'twins'][i % 6]}.webp',
    ),
  );
  final size = ImageSize(
    width: 173,
    height: [240, 200, 180, 250, 210, 160][i % 6],
  );
  return ArtworkDetail(
    artwork: Artwork(
      id: 'synthetic-search-$i',
      title: '夜景作品 ${i + 1}',
      artist: Artist(
        id: 'synthetic-search-author-${i % 3}',
        name: '夜景画师 ${i % 3 + 1}',
        avatarUrl: images.large,
      ),
      images: images,
      size: size,
      kind: kind ?? ArtworkKind.illustration,
      isBookmarked: false,
      bookmarkCount: count,
      aiType: aiType,
      pageCount: i == 1 ? 4 : 1,
      tags: [
        ArtworkTag(name: '夜景'),
        ArtworkTag(name: '合成标签$i'),
      ],
    ),
    pages: [ArtworkPage(index: 0, images: images, size: size)],
  );
}

final searchDetails = [
  searchDetail(0, count: 100),
  searchDetail(1, kind: ArtworkKind.manga, count: 900),
  searchDetail(2, aiType: 2, count: 300),
  searchDetail(3, aiType: 2),
  searchDetail(4, count: 1000),
  searchDetail(5, count: 10),
];

class SearchCursor implements PageCursor {
  const SearchCursor(this.page);
  final int page;
}

class SearchArtworks extends DemoArtworkRepository {
  SearchArtworks() : super(details: searchDetails);
  final calls = <(FeedQuery, PageCursor?, CancellationSignal?)>[];
  bool failRanking = false;
  Future<PageResult<Artwork>> Function(
    SearchFeedQuery,
    PageCursor?,
    CancellationSignal?,
  )?
  onSearch;
  Iterable<(SearchFeedQuery, PageCursor?, CancellationSignal?)> get searches =>
      calls
          .where((c) => c.$1 is SearchFeedQuery)
          .map((c) => (c.$1 as SearchFeedQuery, c.$2, c.$3));
  @override
  Future<PageResult<Artwork>> fetchFeed(
    FeedQuery query, {
    PageCursor? cursor,
    CancellationSignal? cancellation,
  }) async {
    calls.add((query, cursor, cancellation));
    if (query is SearchFeedQuery) {
      return onSearch?.call(query, cursor, cancellation) ??
          PageResult(items: searchDetails.map((d) => d.artwork).toList());
    }
    if (query is RankingFeedQuery && failRanking) {
      throw const AppFailure(AppFailureKind.network);
    }
    return super.fetchFeed(query, cursor: cursor, cancellation: cancellation);
  }
}

class SearchArtists implements ArtistRepository {
  final delegate = DemoArtistRepository(
    artworks: searchDetails.map((d) => d.artwork).toList(),
  );
  final queries = <ArtistQuery>[];
  final calls = <(ArtistQuery, PageCursor?, CancellationSignal?)>[];
  Future<PageResult<ArtistPreview>> Function(
    ArtistQuery,
    PageCursor?,
    CancellationSignal?,
  )?
  onFetch;
  bool fail = false;
  Future<PageResult<ArtistPreview>> Function(ArtistQuery, CancellationSignal?)?
  onSearch;
  @override
  Future<PageResult<ArtistPreview>> fetchArtists(
    ArtistQuery query, {
    PageCursor? cursor,
    CancellationSignal? cancellation,
  }) async {
    queries.add(query);
    calls.add((query, cursor, cancellation));
    if (fail) throw const AppFailure(AppFailureKind.network);
    if (onFetch != null) return onFetch!(query, cursor, cancellation);
    return onSearch?.call(query, cancellation) ??
        delegate.fetchArtists(
          query,
          cursor: cursor,
          cancellation: cancellation,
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

class SearchNovels extends FakeNovelRepository {
  final queries = <NovelQuery>[];
  final calls = <(NovelQuery, PageCursor?, CancellationSignal?)>[];
  Future<PageResult<Novel>> Function(
    NovelQuery,
    PageCursor?,
    CancellationSignal?,
  )?
  onFetch;
  @override
  Future<PageResult<Novel>> fetch(
    NovelQuery query, {
    PageCursor? cursor,
    CancellationSignal? cancellation,
  }) {
    queries.add(query);
    calls.add((query, cursor, cancellation));
    if (onFetch != null) return onFetch!(query, cursor, cancellation);
    if (query.kind == NovelFeedKind.search) {
      // The fixture records the requested word but returns authored sample
      // results. Search parameter mapping is covered by repository tests.
      return demo.fetch(
        const NovelQuery(),
        cursor: cursor,
        cancellation: cancellation,
      );
    }
    return super.fetch(query, cursor: cursor, cancellation: cancellation);
  }
}

class SearchFixture {
  SearchFixture({String? userId, TagActions? tagActions, bool sample = false}) {
    container = ProviderContainer(
      overrides: [
        if (sample) enableDemoInteractionsProvider.overrideWithValue(true),
        if (tagActions != null)
          tagActionsProvider.overrideWithValue(tagActions),
        if (userId != null) currentUserIdProvider.overrideWithValue(userId),
        artworkRepositoryProvider.overrideWith((ref) => _activeArtworks),
        artistRepositoryProvider.overrideWithValue(artists),
        discoveryRepositoryProvider.overrideWithValue(tags),
        novelRepositoryProvider.overrideWith((ref) => _activeNovels),
        contentControlsRepositoryProvider.overrideWith(
          (ref) => _activeControls,
        ),
        appPreferencesRepositoryProvider.overrideWithValue(preferences),
        artworkAccountScopeProvider.overrideWith(
          (ref) => ref.watch(rankingsScopeProvider),
        ),
        searchClockProvider.overrideWithValue(
          () => DateTime.utc(2026, 12, 6, 16),
        ),
        historyClockProvider.overrideWithValue(
          () => DateTime.utc(2026, 12, 6, 16),
        ),
      ],
    );
  }
  final artworks = SearchArtworks(),
      artists = SearchArtists(),
      tags = MainTags(),
      novels = SearchNovels();
  final controls = SyntheticContentControls();
  final preferences = SyntheticAppPreferences();
  late SearchArtworks _activeArtworks = artworks;
  late SearchNovels _activeNovels = novels;
  late SyntheticContentControls _activeControls = controls;
  void replaceControls(SyntheticContentControls value) {
    _activeControls = value;
    container.invalidate(contentControlsRepositoryProvider);
  }

  void replaceNovels(SearchNovels value) {
    _activeNovels = value;
    container.invalidate(novelRepositoryProvider);
  }

  void replaceArtworks(SearchArtworks value) {
    _activeArtworks = value;
    container.invalidate(artworkRepositoryProvider);
  }

  late final ProviderContainer container;
  Widget app({GlobalKey? captureKey}) => UncontrolledProviderScope(
    container: container,
    child: RepaintBoundary(key: captureKey, child: const PixivoApp()),
  );
  void go(String route) => container.read(appRouterProvider).go(route);
  void dispose() => container.dispose();
}

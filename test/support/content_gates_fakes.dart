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
import 'package:pixivo/features/artists/application/artist_providers.dart';
import 'package:pixivo/features/artworks/application/artwork_account_scope.dart';
import 'package:pixivo/features/artworks/application/artwork_providers.dart';
import 'package:pixivo/features/artworks/data/demo_artwork_repository.dart';
import 'package:pixivo/features/artworks/domain/artist.dart';
import 'package:pixivo/features/artworks/domain/artwork.dart';
import 'package:pixivo/features/artworks/domain/artwork_detail.dart';
import 'package:pixivo/features/artworks/domain/artwork_page.dart';
import 'package:pixivo/features/artworks/domain/artwork_tag.dart';
import 'package:pixivo/features/artworks/domain/feed_query.dart';
import 'package:pixivo/features/artworks/domain/image_size.dart';
import 'package:pixivo/features/artworks/domain/image_variants.dart';
import 'package:pixivo/features/auth/application/auth_providers.dart';
import 'package:pixivo/features/content_control/application/content_control_providers.dart';
import 'package:pixivo/features/content_control/application/official_mute_provider.dart';
import 'package:pixivo/features/content_control/domain/content_controls.dart';
import 'package:pixivo/features/content_control/domain/official_mute.dart';
import 'package:pixivo/features/settings/application/app_preferences_provider.dart';
import 'package:pixivo/features/discover/application/discovery_providers.dart';
import 'package:pixivo/features/discover/data/demo_discovery_repository.dart';

import 'artists_fakes.dart';
import 'content_fakes.dart';
import 'detail_fakes.dart';
import 'viewer_fakes.dart';

const gateMutedEntry = OfficialMuteEntry(
  kind: OfficialMuteKind.artist,
  value: artistsUserId,
  label: '合成画师',
);
final gateLocalRule = HiddenContentRule(
  kind: HiddenContentKind.artist,
  value: '910003',
  label: '合成本地作者',
);

ArtworkDetail gateDetail(int index) {
  final artistId = [
    '910002',
    artistsUserId,
    '910003',
    '910002',
    artistsUserId,
    '910002',
  ][index];
  final images = ImageVariants(
    large: Uri.parse('https://i.pximg.net/synthetic/$index-preview.png'),
  );
  final size = ImageSize(
    width: 173,
    height: [180, 160, 200, 190, 175, 170][index],
  );
  return ArtworkDetail(
    artwork: Artwork(
      id: (950001 + index).toString(),
      title: '合成作品标题 ${index + 1}',
      artist: Artist(
        id: artistId,
        name: '合成作者 $artistId',
        isFollowed: false,
        avatarUrl: Uri.parse(
          'https://i.pximg.net/synthetic/avatars/$artistId.png',
        ),
      ),
      images: images,
      size: size,
      kind: ArtworkKind.illustration,
      pageCount: 1,
      isBookmarked: false,
      ageRestriction: 0,
      tags: [
        ArtworkTag(name: '万圣节'),
        ArtworkTag(name: index == 2 ? '本地私有标签' : '奇幻'),
      ],
    ),
    pages: [ArtworkPage(index: 0, images: images, size: size)],
  );
}

class ContentGatesWorks extends DemoArtworkRepository {
  ContentGatesWorks() : super(details: List.generate(6, gateDetail));
  final calls = <(FeedQuery, PageCursor?)>[];
  bool filteredFirst = false, failAppend = false;
  @override
  Future<PageResult<Artwork>> fetchFeed(
    FeedQuery query, {
    PageCursor? cursor,
    CancellationSignal? cancellation,
  }) async {
    calls.add((query, cursor));
    if (cursor != null && failAppend) {
      throw const AppFailure(AppFailureKind.network);
    }
    var items = List.generate(6, (i) => gateDetail(i).artwork);
    if (query case ArtistWorksFeedQuery(:final artistId)) {
      items = items.where((a) => a.artist.id == artistId).toList();
    }
    if (filteredFirst && cursor == null) items = [gateDetail(1).artwork];
    return PageResult(
      items: items,
      nextCursor: filteredFirst && cursor == null
          ? const ArtistsCursor()
          : null,
    );
  }
}

/// Synthetic identities, in-memory rules, bundled image substitution only.
class ContentGatesFixture {
  ContentGatesFixture() {
    activeMute = mute;
    activeLocal = local;
    container = ProviderContainer(
      overrides: [
        discoveryRepositoryProvider.overrideWithValue(
          DemoDiscoveryRepository(),
        ),
        artworkRepositoryProvider.overrideWithValue(works),
        artistRepositoryProvider.overrideWithValue(artists),
        currentUserIdProvider.overrideWith((ref) => viewerId),
        artworkAccountScopeProvider.overrideWith(
          (ref) => ref.watch(viewerScopeProvider),
        ),
        officialMuteRepositoryProvider.overrideWith((ref) => activeMute),
        contentControlsRepositoryProvider.overrideWith((ref) => activeLocal),
        accountContentRepositoryProvider.overrideWithValue(account),
        appPreferencesRepositoryProvider.overrideWithValue(preferences),
        imageCacheServiceProvider.overrideWithValue(images),
        networkAccessProvider.overrideWith(
          (ref) => Stream.value(NetworkAccess.wifi),
        ),
      ],
    );
  }
  final works = ContentGatesWorks(),
      artists = ArtistsRepository(),
      mute = SyntheticOfficialMute(),
      local = SyntheticContentControls(),
      account = SyntheticAccountContent(),
      preferences = DetailPreferences(),
      images = ViewerImages();
  late SyntheticOfficialMute activeMute;
  late SyntheticContentControls activeLocal;
  String? viewerId = '949999';
  late final ProviderContainer container;
  void seed({bool muted = true, bool hidden = false}) {
    if (muted) mute.entries.add(gateMutedEntry);
    if (hidden) local.value = LocalContentControls(rules: [gateLocalRule]);
  }

  Future<void> mount(
    WidgetTester t, {
    String route = '/search?word=万圣节',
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

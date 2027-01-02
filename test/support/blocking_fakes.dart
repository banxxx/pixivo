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
import 'package:pixivo/features/artists/application/artist_providers.dart';
import 'package:pixivo/features/artists/domain/artist_preview.dart';
import 'package:pixivo/features/artists/domain/artist_query.dart';
import 'package:pixivo/features/artworks/application/artwork_account_scope.dart';
import 'package:pixivo/features/artworks/application/artwork_providers.dart';
import 'package:pixivo/features/artworks/domain/artist.dart';
import 'package:pixivo/features/auth/application/auth_providers.dart';
import 'package:pixivo/features/content_control/application/blocking_scope.dart';
import 'package:pixivo/features/content_control/application/content_control_providers.dart';
import 'package:pixivo/features/content_control/application/official_mute_provider.dart';
import 'package:pixivo/features/content_control/domain/blocking_links.dart';
import 'package:pixivo/features/content_control/domain/content_controls.dart';
import 'package:pixivo/features/content_control/domain/official_mute.dart';
import 'package:pixivo/features/settings/application/app_preferences_provider.dart';
import 'package:pixivo/features/discover/application/discovery_providers.dart';
import 'package:pixivo/features/discover/data/demo_discovery_repository.dart';

import 'artists_fakes.dart';
import 'content_fakes.dart';
import 'detail_fakes.dart';
import 'viewer_fakes.dart';

class BlockingArtists extends ArtistsRepository {
  bool empty = false;
  Completer<PageResult<ArtistPreview>>? pending;
  @override
  Future<PageResult<ArtistPreview>> fetchArtists(
    ArtistQuery query, {
    PageCursor? cursor,
    CancellationSignal? cancellation,
  }) async {
    calls.add((query, cursor));
    if (failList || cursor != null && failAppend) {
      throw const AppFailure(AppFailureKind.network);
    }
    if (pending != null) return pending!.future;
    return PageResult(
      items: empty
          ? []
          : [
              for (
                var i = cursor == null ? 0 : 4;
                i < (cursor == null ? 4 : 6);
                i++
              )
                ArtistPreview(
                  artist: Artist(
                    id: (940001 + i).toString(),
                    name: '合成月见作者 ${i + 1}',
                    avatarUrl: Uri.parse(
                      'asset:///assets/demo/${viewerAssets[i % 5]}.webp',
                    ),
                    isFollowed: false,
                  ),
                  accountName: 'moon_$i',
                ),
            ],
      nextCursor: hasMore && cursor == null ? const ArtistsCursor() : null,
    );
  }
}

class BlockingTestLinks implements BlockingLinks {
  int calls = 0;
  bool opened = true;
  Completer<bool>? pending;
  @override
  Future<bool> openPremiumInformation() async {
    calls++;
    return pending == null ? opened : await pending!.future;
  }
}

class BlockingFixture {
  BlockingFixture() {
    activeArtists = artists;
    activeMute = mute;
    activeLocal = local;
    activeLinks = links;
    container = ProviderContainer(
      overrides: [
        discoveryRepositoryProvider.overrideWithValue(
          DemoDiscoveryRepository(),
        ),
        artistRepositoryProvider.overrideWith((ref) => activeArtists),
        artworkRepositoryProvider.overrideWithValue(ArtistsWorks()),
        artworkAccountScopeProvider.overrideWith(
          (ref) => ref.watch(viewerScopeProvider),
        ),
        currentUserIdProvider.overrideWith((ref) => userId),
        contentControlsRepositoryProvider.overrideWith((ref) => activeLocal),
        officialMuteRepositoryProvider.overrideWith((ref) => activeMute),
        accountContentRepositoryProvider.overrideWithValue(
          SyntheticAccountContent(),
        ),
        blockingLinksProvider.overrideWith((ref) => activeLinks),
        appPreferencesRepositoryProvider.overrideWithValue(preferences),
        imageCacheServiceProvider.overrideWithValue(images),
        networkAccessProvider.overrideWith(
          (ref) => Stream.value(NetworkAccess.wifi),
        ),
      ],
    );
  }
  final artists = BlockingArtists(),
      mute = SyntheticOfficialMute(),
      local = SyntheticContentControls(),
      links = BlockingTestLinks(),
      preferences = DetailPreferences(),
      images = ViewerImages();
  late BlockingArtists activeArtists;
  late SyntheticOfficialMute? activeMute;
  late SyntheticContentControls activeLocal;
  late BlockingTestLinks activeLinks;
  String? userId = '949999';
  late ProviderContainer container;
  void seed() {
    mute.limit = 500;
    mute.entries.addAll([
      for (var i = 0; i < 4; i++)
        OfficialMuteEntry(
          kind: OfficialMuteKind.artist,
          value: (940001 + i).toString(),
          label: '合成屏蔽作者 ${i + 1}',
          accountName: 'muted_$i',
          avatarUrl: Uri.parse('asset:///assets/demo/${viewerAssets[i]}.webp'),
        ),
    ]);
    local.value = LocalContentControls(
      rules: [
        for (var i = 0; i < 5; i++)
          HiddenContentRule(
            kind: HiddenContentKind.artist,
            value: (940003 + i).toString(),
            label: '合成本地作者 ${i + 1}',
          ),
      ],
    );
  }

  Future<void> mount(
    WidgetTester t, {
    String route = '/settings/content/hidden?section=mute',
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

Future<void> blockingTap(WidgetTester t, String key) async {
  final f = find.byKey(ValueKey(key));
  if (f.evaluate().isEmpty) {
    await t.scrollUntilVisible(
      f,
      160,
      scrollable: find
          .byWidgetPredicate(
            (widget) =>
                widget is Scrollable &&
                axisDirectionToAxis(widget.axisDirection) == Axis.vertical,
          )
          .last,
    );
  }
  await t.ensureVisible(f);
  await t.tap(f);
  await settleViewer(t);
}

Future<void> blockingSearch(WidgetTester t, String word) async {
  await t.enterText(find.byKey(const ValueKey('blocking-search-input')), word);
  await t.pump(const Duration(milliseconds: 350));
  await settleViewer(t);
}

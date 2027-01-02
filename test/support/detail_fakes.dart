import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/app/app.dart';
import 'package:pixivo/app/router.dart';
import 'package:pixivo/features/artists/application/artist_providers.dart';
import 'package:pixivo/features/artists/data/demo_artist_repository.dart';
import 'package:pixivo/core/errors/app_failure.dart';
import 'package:pixivo/core/images/image_cache_service.dart';
import 'package:pixivo/core/images/image_cache_service_provider.dart';
import 'package:pixivo/core/network/cancellation_signal.dart';
import 'package:pixivo/features/artworks/application/artwork_account_scope.dart';
import 'package:pixivo/features/artworks/application/artwork_actions_provider.dart';
import 'package:pixivo/features/artworks/application/artwork_providers.dart';
import 'package:pixivo/features/artworks/data/demo_artwork_repository.dart';
import 'package:pixivo/features/artworks/domain/artist.dart';
import 'package:pixivo/features/artworks/domain/artwork.dart';
import 'package:pixivo/features/artworks/domain/artwork_detail.dart';
import 'package:pixivo/features/artworks/domain/artwork_link_actions.dart';
import 'package:pixivo/features/artworks/domain/artwork_share_image_actions.dart';
import 'package:pixivo/features/artworks/domain/artwork_page.dart';
import 'package:pixivo/features/artworks/domain/artwork_tag.dart';
import 'package:pixivo/features/artworks/domain/bookmark_visibility.dart';
import 'package:pixivo/features/artworks/domain/bookmark_detail.dart';
import 'package:pixivo/features/artworks/domain/image_size.dart';
import 'package:pixivo/features/artworks/domain/image_variants.dart';
import 'package:pixivo/features/auth/application/auth_providers.dart';
import 'package:pixivo/features/content_control/application/official_content_actions_provider.dart';
import 'package:pixivo/features/content_control/domain/official_content_actions.dart';
import 'package:pixivo/features/downloads/application/download_controller.dart';
import 'package:pixivo/features/downloads/application/download_manager.dart';
import 'package:pixivo/features/settings/application/app_preferences_provider.dart';
import 'package:pixivo/features/settings/application/bookmark_preferences.dart';
import 'package:pixivo/features/settings/domain/bookmark_preferences_repository.dart';
import 'package:pixivo/features/settings/application/viewing_preferences.dart';
import 'package:pixivo/features/settings/domain/app_preferences.dart';
import 'package:pixivo/features/discover/application/discovery_providers.dart';
import 'package:pixivo/features/discover/data/demo_discovery_repository.dart';

import 'viewer_fakes.dart';
import 'storage_settings_fakes.dart';

ArtworkDetail detailWork({
  bool counts = true,
  bool gated = false,
  bool snapshot = false,
  bool broken = false,
}) {
  ImageVariants images(String name) => ImageVariants(
    large: Uri.parse('asset:///assets/demo/$name.webp'),
    original: Uri.parse('asset:///assets/demo/$name.webp'),
  );
  return ArtworkDetail(
    artwork: Artwork(
      id: '100000001',
      title: 'グレーターポムケン',
      artist: Artist(
        id: '100000010',
        name: 'SukeP',
        isFollowed: false,
        avatarUrl: Uri.parse('asset:///assets/demo/silver.webp'),
      ),
      images: images(broken ? 'synthetic-missing' : 'pumpkin'),
      size: ImageSize(width: 768, height: 1376),
      pageCount: 5,
      kind: ArtworkKind.illustration,
      tags: [
        ArtworkTag(name: '奇幻'),
        ArtworkTag(name: '万圣节'),
        ArtworkTag(name: '原创'),
        ArtworkTag(name: '插画'),
      ],
      isBookmarked: false,
      bookmarkCount: counts ? 6603 : null,
      commentCount: counts ? 30 : null,
      viewCount: counts ? 108184 : null,
      createdAt: DateTime.utc(2026, 2, 28, 6, 20),
      aiType: 2,
      ageRestriction: gated ? 1 : 0,
    ),
    caption: '万圣节的南瓜骑士，举着燃烧的剑，站在雾气弥漫的森林里。画面里有南瓜灯、烛火、糖果和漂浮的蝙蝠，远处还能看到月亮与古堡的轮廓。',
    pages: [
      for (var i = 0; i < 5; i++)
        ArtworkPage(
          index: i,
          images: images(broken ? 'synthetic-missing' : viewerAssets[i]),
          size: ImageSize(width: 768, height: 1376),
        ),
    ],
    snapshotSavedAt: snapshot ? DateTime.utc(2026, 12, 1) : null,
  );
}

class DetailRepository extends DemoArtworkRepository {
  DetailRepository(ArtworkDetail work, {List<ArtworkDetail> related = const []})
    : snapshotSavedAt = work.snapshotSavedAt,
      super(details: [work, ...related]);
  DateTime? snapshotSavedAt;
  int writes = 0;
  AppFailureKind? failure;
  bool failDetail = false;
  bool commitThenTimeout = false, failReadBookmark = false;
  @override
  Future<BookmarkDetail> getBookmarkDetail(
    String id, {
    CancellationSignal? cancellation,
  }) {
    if (failReadBookmark) throw const AppFailure(AppFailureKind.network);
    return super.getBookmarkDetail(id, cancellation: cancellation);
  }

  Completer<void>? pendingWrite;
  @override
  Future<void> addBookmark(
    String id, {
    required BookmarkVisibility visibility,
    List<String> tags = const [],
    CancellationSignal? cancellation,
  }) async {
    writes++;
    await pendingWrite?.future;
    if (commitThenTimeout) {
      await super.addBookmark(
        id,
        visibility: visibility,
        tags: tags,
        cancellation: cancellation,
      );
      throw const AppFailure(AppFailureKind.timeout);
    }
    if (failure != null) throw AppFailure(failure!);
    return super.addBookmark(
      id,
      visibility: visibility,
      tags: tags,
      cancellation: cancellation,
    );
  }

  @override
  Future<ArtworkDetail> getDetail(
    String id, {
    CancellationSignal? cancellation,
  }) async {
    if (failDetail) throw const AppFailure(AppFailureKind.network);
    final loaded = await super.getDetail(id, cancellation: cancellation);
    return ArtworkDetail(
      artwork: loaded.artwork,
      pages: loaded.pages,
      caption: loaded.caption,
      snapshotSavedAt: snapshotSavedAt,
    );
  }
}

class DetailLinks implements ArtworkLinkActions {
  final copied = <String>[], opened = <String>[];
  bool fails = false;
  Completer<void>? pendingCopy;
  @override
  Future<void> copyLink(String id) async {
    copied.add(id);
    await pendingCopy?.future;
    if (fails) throw StateError('synthetic copy');
  }

  @override
  Future<bool> open(String id) async {
    opened.add(id);
    return !fails;
  }
}

class DetailImageShares implements ArtworkShareImageActions {
  final requests =
      <
        ({String id, String title, Uint8List bytes, ArtworkShareOrigin? origin})
      >[];
  ArtworkImageShareResult result = ArtworkImageShareResult.dismissed;
  Completer<ArtworkImageShareResult>? pending;

  @override
  Future<ArtworkImageShareResult> sharePng({
    required String artworkId,
    required String title,
    required Uint8List bytes,
    ArtworkShareOrigin? origin,
  }) async {
    requests.add((id: artworkId, title: title, bytes: bytes, origin: origin));
    return pending == null ? result : await pending!.future;
  }
}

class DetailReports implements OfficialContentActions {
  final opened = <String>[];
  bool fails = false;
  @override
  Future<bool> openArtworkForReport(String id) async {
    opened.add(id);
    return !fails;
  }

  @override
  Future<bool> openArtistForReport(String id) async {
    opened.add('artist:$id');
    return !fails;
  }
}

class DetailPreferences implements AppPreferencesRepository {
  AppPreferences value = const AppPreferences();
  bool fails = false, readFails = false;
  @override
  Future<AppPreferences> read() async {
    if (readFails) throw StateError('synthetic read');
    return value;
  }

  @override
  Future<void> write(AppPreferences next) async {
    if (fails) throw StateError('synthetic write');
    value = next;
  }
}

class DetailFixture {
  DetailFixture({
    ArtworkDetail? detail,
    bool related = false,
    DownloadManager? Function()? downloadManager,
    BookmarkPreferencesRepository? Function()? bookmarkPreferences,
    AppPreferencesRepository? Function()? appPreferences,
  }) {
    work = detail ?? detailWork();
    repository = DetailRepository(
      work,
      related: related
          ? [
              for (final a in DemoArtworkRepository.artworks.take(4))
                ArtworkDetail(artwork: a),
            ]
          : const [],
    );
    activeRepository = repository;
    manager = DownloadManager(
      scope: 'synthetic-detail',
      store: SyntheticDownloadStore(),
      files: SyntheticStorageFiles(),
      transport: SyntheticStorageTransport(),
      mediaActions: media,
    );
    container = ProviderContainer(
      overrides: [
        discoveryRepositoryProvider.overrideWithValue(
          DemoDiscoveryRepository(),
        ),
        artworkRepositoryProvider.overrideWith((ref) => activeRepository),
        imageCacheServiceProvider.overrideWith((ref) => activeImages),
        artistRepositoryProvider.overrideWithValue(
          DemoArtistRepository(artworks: [work.artwork]),
        ),
        artworkAccountScopeProvider.overrideWith(
          (ref) => ref.watch(viewerScopeProvider),
        ),
        currentUserIdProvider.overrideWithValue('100000099'),
        downloadManagerProvider.overrideWith(
          (ref) => downloadManager == null ? manager : downloadManager(),
        ),
        artworkLinkActionsProvider.overrideWith((ref) => activeLinks),
        artworkShareImageActionsProvider.overrideWith((ref) => imageShares),
        officialContentActionsProvider.overrideWithValue(reports),
        if (bookmarkPreferences != null)
          bookmarkPreferencesRepositoryProvider.overrideWith(
            (_) => bookmarkPreferences(),
          ),
        if (appPreferences != null)
          appPreferencesRepositoryProvider.overrideWith((_) => appPreferences())
        else
          appPreferencesRepositoryProvider.overrideWithValue(preferences),
        networkAccessProvider.overrideWith(
          (ref) => Stream.value(NetworkAccess.wifi),
        ),
      ],
    );
  }
  late final ArtworkDetail work;
  late final DetailRepository repository;
  late DetailRepository activeRepository;
  ImageCacheService? activeImages;
  final links = DetailLinks(),
      imageShares = DetailImageShares(),
      reports = DetailReports(),
      preferences = DetailPreferences(),
      media = ViewerMedia();
  late DetailLinks activeLinks = links;
  late final DownloadManager manager;
  late final ProviderContainer container;
  Future<void> mount(
    WidgetTester t, {
    String? route,
    bool immersive = false,
    GlobalKey? captureKey,
  }) async {
    await manager.initialize();
    await container
        .read(immersiveArtworkProvider.notifier)
        .setEnabled(immersive);
    container.read(appRouterProvider).go(route ?? '/artworks/100000001');
    await t.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: RepaintBoundary(key: captureKey, child: const PixivoApp()),
      ),
    );
    await settleViewer(t);
  }

  Future<void> close(WidgetTester t) async {
    container.dispose();
    var done = false;
    final ending = manager.close().whenComplete(() => done = true);
    for (var i = 0; i < 50 && !done; i++) {
      await t.pump(const Duration(milliseconds: 1));
      await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 1)),
      );
    }
    expect(done, isTrue);
    await ending;
  }
}

Finder detailKey(String key) => find.byKey(ValueKey(key));
Future<void> detailTap(WidgetTester t, String key) async {
  await settleViewer(t);
  await t.ensureVisible(detailKey(key));
  await settleViewer(t);
  expect(detailKey(key).hitTestable(), findsOneWidget);
  await t.tap(detailKey(key));
  await settleViewer(t);
}

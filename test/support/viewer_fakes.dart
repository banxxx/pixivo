import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:photo_view/photo_view.dart';
import 'package:pixivo/app/app.dart';
import 'package:pixivo/app/router.dart';
import 'package:pixivo/features/artists/application/artist_providers.dart';
import 'package:pixivo/features/artists/data/demo_artist_repository.dart';
import 'package:pixivo/core/errors/app_failure.dart';
import 'package:pixivo/core/images/image_cache_service.dart';
import 'package:pixivo/core/images/image_cache_service_provider.dart';
import 'package:pixivo/core/network/cancellation_signal.dart';
import 'package:pixivo/features/artworks/application/artwork_account_scope.dart';
import 'package:pixivo/features/artworks/application/artwork_providers.dart';
import 'package:pixivo/features/artworks/data/demo_artwork_repository.dart';
import 'package:pixivo/features/artworks/domain/artist.dart';
import 'package:pixivo/features/artworks/domain/artwork.dart';
import 'package:pixivo/features/artworks/domain/artwork_detail.dart';
import 'package:pixivo/features/artworks/domain/artwork_page.dart';
import 'package:pixivo/features/artworks/domain/image_size.dart';
import 'package:pixivo/features/artworks/domain/image_variants.dart';
import 'package:pixivo/features/downloads/application/download_controller.dart';
import 'package:pixivo/features/downloads/application/download_manager.dart';
import 'package:pixivo/features/downloads/domain/download_models.dart';
import 'package:pixivo/features/settings/application/app_preferences_provider.dart';
import 'package:pixivo/features/discover/application/discovery_providers.dart';
import 'package:pixivo/features/discover/data/demo_discovery_repository.dart';

import 'image_loading.dart';
import 'storage_settings_fakes.dart';

const viewerAssets = ['pumpkin', 'night', 'lace', 'window', 'silver'];

ArtworkDetail viewerDetail({
  String id = 'synthetic-viewer',
  int count = 5,
  Set<int> missing = const {},
  bool network = false,
  bool originalOnly = false,
  bool noOriginal = false,
  bool gated = false,
  bool snapshot = false,
  bool broken = false,
}) {
  ImageVariants variants(int index) {
    Uri uri(bool original) => network
        ? Uri.parse(
            'https://i.pximg.net/synthetic/$index-${original ? 'original' : 'preview'}.png',
          )
        : Uri.parse(
            'asset:///assets/demo/${broken && !original ? 'synthetic-missing' : viewerAssets[index % 5]}.webp',
          );
    return ImageVariants(
      large: originalOnly ? null : uri(false),
      original: noOriginal ? null : uri(true),
    );
  }

  return ArtworkDetail(
    artwork: Artwork(
      id: id,
      title: '合成多页作品',
      artist: const Artist(id: 'synthetic-artist', name: '合成作者'),
      images: variants(0),
      kind: ArtworkKind.illustration,
      pageCount: count,
      isBookmarked: false,
      ageRestriction: gated ? 1 : 0,
      size: ImageSize(width: 768, height: 1376),
    ),
    pages: [
      for (var i = 0; i < count; i++)
        if (!missing.contains(i))
          ArtworkPage(
            index: i,
            images: variants(i),
            size: ImageSize(width: 768, height: 1376),
          ),
    ],
    snapshotSavedAt: snapshot ? DateTime.utc(2026, 12, 1) : null,
  );
}

class ViewerRepository extends DemoArtworkRepository {
  ViewerRepository(this.detail) : super(details: [detail]);
  ArtworkDetail detail;
  int calls = 0;
  bool failed = false;
  Completer<ArtworkDetail>? pending;
  @override
  Future<ArtworkDetail> getDetail(
    String id, {
    CancellationSignal? cancellation,
  }) async {
    calls++;
    if (failed) throw const AppFailure(AppFailureKind.network);
    return pending == null ? detail : await pending!.future;
  }
}

/// Maps synthetic HTTPS metadata to bundled assets, never opens a network/cache.
class ViewerImages implements ImageCacheService {
  final requests = <(Uri, int?)>[];
  final prefetches = <Uri>[];
  final evictions = <Uri>[];
  Completer<void>? evictGate;
  bool broken = false;
  @override
  bool get isClosed => false;
  @override
  ImageProvider imageProvider(Uri uri, {int? decodeWidth}) {
    requests.add((uri, decodeWidth));
    final index = int.tryParse(uri.pathSegments.last.split('-').first) ?? 0;
    final asset = AssetImage(
      'assets/demo/${broken ? 'synthetic-missing' : viewerAssets[index % 5]}.webp',
    );
    return decodeWidth == null
        ? asset
        : ResizeImage(asset, width: decodeWidth, allowUpscaling: false);
  }

  @override
  Future<void> prefetch(Uri uri) async => prefetches.add(uri);
  @override
  Future<void> evict(Uri uri) async {
    evictions.add(uri);
    await evictGate?.future;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnsupportedError('Synthetic image operation');
}

class ViewerMedia implements DownloadMediaActions {
  final shares = <(String, ShareOrigin?)>[];
  Completer<DownloadShareOutcome>? pending;
  DownloadShareOutcome result = DownloadShareOutcome.dismissed;
  @override
  Future<void> exportImage(Uri file) async {}
  @override
  Future<DownloadShareOutcome> shareArtwork({
    required String artworkId,
    required String title,
    ShareOrigin? origin,
  }) async {
    shares.add((artworkId, origin));
    return pending == null ? result : await pending!.future;
  }
}

final viewerScopeProvider = NotifierProvider<ViewerScope, ArtworkAccountScope>(
  ViewerScope.new,
);

class ViewerScope extends Notifier<ArtworkAccountScope> {
  @override
  ArtworkAccountScope build() => const ArtworkAccountScope(
    accountScope: 'synthetic-viewer',
    accountEpoch: 1,
  );
  void change() => state = ArtworkAccountScope(
    accountScope: 'synthetic-viewer',
    accountEpoch: state.accountEpoch + 1,
  );
}

class ViewerFixture {
  ViewerFixture({
    ArtworkDetail? detail,
    this.network = false,
    NetworkAccess access = NetworkAccess.wifi,
  }) {
    repository = ViewerRepository(detail ?? viewerDetail(network: network));
    manager = DownloadManager(
      scope: 'synthetic-viewer',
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
        artworkRepositoryProvider.overrideWithValue(repository),
        artistRepositoryProvider.overrideWithValue(
          DemoArtistRepository(artworks: [repository.detail.artwork]),
        ),
        artworkAccountScopeProvider.overrideWith(
          (ref) => ref.watch(viewerScopeProvider),
        ),
        downloadManagerProvider.overrideWithValue(manager),
        imageCacheServiceProvider.overrideWith((ref) => activeImages),
        networkAccessProvider.overrideWith((ref) => Stream.value(access)),
      ],
    );
  }
  final bool network;
  final media = ViewerMedia();
  final images = ViewerImages();
  late ViewerImages activeImages = images;
  late final ViewerRepository repository;
  late final DownloadManager manager;
  late final ProviderContainer container;

  Widget app({GlobalKey? captureKey}) => UncontrolledProviderScope(
    container: container,
    child: RepaintBoundary(key: captureKey, child: const PixivoApp()),
  );
  Future<void> mount(
    WidgetTester tester, {
    int page = 1,
    GlobalKey? captureKey,
  }) async {
    await manager.initialize();
    container
        .read(appRouterProvider)
        .go('/artworks/synthetic-viewer/view?page=$page');
    await tester.pumpWidget(app(captureKey: captureKey));
    await settleViewer(tester);
  }

  Future<void> close(WidgetTester tester) async {
    container.dispose();
    var closed = false;
    final closing = manager.close().whenComplete(() => closed = true);
    for (var i = 0; i < 50 && !closed; i++) {
      await tester.pump(const Duration(milliseconds: 1));
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 1)),
      );
    }
    expect(
      closed,
      isTrue,
      reason: 'Synthetic viewer download manager must close',
    );
    await closing;
  }
}

Future<void> settleViewer(WidgetTester tester) async {
  await tester.pump();
  await tester.pump();
  await waitForRenderedImages(tester, allowErrors: true);
  for (final element in find.byType(PhotoView).evaluate()) {
    final provider = (element.widget as PhotoView).imageProvider;
    if (provider != null) {
      await waitForImageProvider(tester, provider, element, allowErrors: true);
    }
  }
  await tester.pumpAndSettle();
}

Future<void> viewerMenu(WidgetTester tester, String item) async {
  await tester.tap(find.byKey(const ValueKey('viewer-more')));
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(ValueKey('viewer-menu-$item')));
  await settleViewer(tester);
}

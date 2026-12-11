import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/app/theme/app_theme.dart';
import 'package:pixivo/core/network/cancellation_signal.dart';
import 'package:pixivo/features/artworks/application/artwork_account_scope.dart';
import 'package:pixivo/features/artworks/application/artwork_providers.dart';
import 'package:pixivo/features/artworks/application/artwork_actions_provider.dart';
import 'package:pixivo/features/artworks/domain/artwork_link_actions.dart';
import 'package:pixivo/features/artworks/data/demo_artwork_repository.dart';
import 'package:pixivo/features/artworks/data/demo_artworks.dart';
import 'package:pixivo/features/auth/application/auth_providers.dart';
import 'package:pixivo/features/downloads/application/download_controller.dart';
import 'package:pixivo/features/downloads/application/download_manager.dart';
import 'package:pixivo/features/downloads/data/memory_download_store.dart';
import 'package:pixivo/features/downloads/domain/download_models.dart';
import 'package:pixivo/features/ugoira/application/ugoira_controller.dart';
import 'package:pixivo/features/ugoira/data/isolate_ugoira_processor.dart';
import 'package:pixivo/features/ugoira/domain/ugoira.dart';
import 'package:pixivo/features/ugoira/presentation/ugoira_player_page.dart';
import 'package:pixivo/l10n/generated/app_localizations.dart';

import 'ugoira_fakes.dart';

class PlayerRemote implements UgoiraRepository {
  UgoiraMetadata metadata = syntheticUgoiraMetadata(delays: [400, 700, 1100]);
  Completer<void>? metadataGate, archiveGate;
  UgoiraFailure? failure;
  int calls = 0;
  CancellationSignal? last;
  void Function(UgoiraProgress)? report;
  @override
  Future<UgoiraMetadata> fetchMetadata(
    String id, {
    CancellationSignal? cancellation,
  }) async {
    calls++;
    last = cancellation;
    await metadataGate?.future;
    cancellation?.throwIfCancelled();
    if (failure != null) throw failure!;
    return metadata;
  }

  @override
  Future<Uint8List> fetchArchive(
    Uri source, {
    required CancellationSignal cancellation,
    required void Function(UgoiraProgress) onProgress,
  }) async {
    report = onProgress;
    await archiveGate?.future;
    cancellation.throwIfCancelled();
    return Uint8List.fromList([1]);
  }
}

class PlayerProcessor implements UgoiraProcessor {
  Completer<void>? gate;
  CancellationSignal? last;
  void Function(UgoiraProgress)? report;
  UgoiraFailure? failure;
  int exports = 0;
  @override
  Future<UgoiraClip> unpack(
    UgoiraMetadata metadata,
    Uint8List archive, {
    required CancellationSignal cancellation,
    required void Function(UgoiraProgress) onProgress,
  }) async {
    cancellation.throwIfCancelled();
    return UgoiraClip(
      metadata: metadata,
      frames: [
        for (var i = 0; i < metadata.frames.length; i++)
          syntheticFrame(30 + i * 70, width: 120, height: 170),
      ],
      width: 120,
      height: 170,
    );
  }

  @override
  Future<Uint8List> encodeGif(
    UgoiraClip clip, {
    required CancellationSignal cancellation,
    required void Function(UgoiraProgress) onProgress,
  }) async {
    exports++;
    last = cancellation;
    report = onProgress;
    await gate?.future;
    cancellation.throwIfCancelled();
    if (failure != null) throw failure!;
    return encodeUgoiraGif(clip, onProgress: onProgress);
  }
}

class PlayerMedia implements DownloadMediaActions, DownloadFileMediaActions {
  int albums = 0, shares = 0, settings = 0;
  DownloadFailure? albumFailure;
  DownloadShareOutcome shareResult = DownloadShareOutcome.shared;
  bool settingsResult = true;
  Completer<void>? albumGate, shareGate, settingsGate;
  Uri? shared;
  @override
  Future<void> exportImage(Uri file) async {
    albums++;
    await albumGate?.future;
    if (albumFailure != null) throw albumFailure!;
  }

  @override
  Future<DownloadShareOutcome> shareArtwork({
    required String artworkId,
    required String title,
    ShareOrigin? origin,
  }) async => DownloadShareOutcome.dismissed;
  @override
  Future<DownloadShareOutcome> shareFile(
    Uri file, {
    ShareOrigin? origin,
    required bool Function() isCurrent,
  }) async {
    await shareGate?.future;
    if (!isCurrent()) throw const RequestCancelled();
    shares++;
    shared = file;
    return shareResult;
  }

  @override
  Future<bool> openAlbumSettings() async {
    settings++;
    await settingsGate?.future;
    return settingsResult;
  }
}

class PlayerFixture {
  PlayerFixture({
    PlayerRemote? remote,
    PlayerProcessor? processor,
    this.artworkId = 'demo-ugoira',
    this.links,
  }) : remote = remote ?? PlayerRemote(),
       processor = processor ?? PlayerProcessor() {
    manager = newManager();
  }
  PlayerRemote remote;
  PlayerProcessor processor;
  final String artworkId;
  final ArtworkLinkActions? links;
  final files = FakeUgoiraFiles();
  final media = PlayerMedia();
  final managers = <DownloadManager>[];
  late DownloadManager manager;
  var artwork = DemoArtworkRepository(details: [demoUgoiraDetail]);
  late ProviderContainer container;
  late GoRouter router;
  int epoch = 1;
  String user = 'synthetic-player';
  bool disposed = false;
  DownloadManager newManager() {
    final result = DownloadManager(
      scope: 'synthetic-player-${managers.length}',
      store: MemoryDownloadStore(),
      transport: NoNetworkDownloadTransport(),
      files: files,
      mediaActions: media,
    );
    managers.add(result);
    return result;
  }

  Future<void> mount(
    WidgetTester t, {
    Size size = const Size(390, 844),
    double scale = 1,
    GlobalKey? captureKey,
  }) async {
    t.view.physicalSize = size;
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    container = ProviderContainer(
      overrides: [
        artworkAccountScopeProvider.overrideWith(
          (_) => ArtworkAccountScope(
            accountScope: 'synthetic-player',
            accountEpoch: epoch,
          ),
        ),
        currentUserIdProvider.overrideWith((_) => user),
        artworkRepositoryProvider.overrideWith((_) => artwork),
        artworkLinkActionsProvider.overrideWithValue(links),
        ugoiraRepositoryProvider.overrideWith((_) => remote),
        ugoiraProcessorProvider.overrideWith((_) => processor),
        downloadManagerProvider.overrideWith((_) => manager),
      ],
    );
    router = GoRouter(
      initialLocation: '/artworks/$artworkId/ugoira',
      routes: [
        GoRoute(
          path: '/artworks/:id/ugoira',
          builder: (_, s) =>
              UgoiraPlayerPage(artworkId: s.pathParameters['id']!),
        ),
        GoRoute(
          path: '/artworks/:id',
          builder: (_, _) => const Scaffold(body: Text('合成详情')),
        ),
        GoRoute(
          path: '/downloads',
          builder: (_, _) => const Scaffold(body: Text('合成下载管理')),
        ),
        GoRoute(
          path: '/downloads/:id/view',
          builder: (_, _) => const Scaffold(body: Text('合成离线文件')),
        ),
      ],
    );
    await t.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp.router(
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light,
          routerConfig: router,
          locale: const Locale('zh', 'CN'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: const [
            AppLocalizations.delegate,
            ...GlobalMaterialLocalizations.delegates,
          ],
          builder: (c, child) => RepaintBoundary(
            key: captureKey,
            child: MediaQuery(
              data: MediaQuery.of(c).copyWith(
                padding: const EdgeInsets.only(top: 44, bottom: 34),
                viewPadding: const EdgeInsets.only(top: 44, bottom: 34),
                textScaler: TextScaler.linear(scale),
              ),
              child: child!,
            ),
          ),
        ),
      ),
    );
    await playerPump(t);
  }

  UgoiraState get state => container.read(ugoiraProvider(artworkId));
  UgoiraController get action =>
      container.read(ugoiraProvider(artworkId).notifier);
  void change(String kind) {
    switch (kind) {
      case 'account':
        epoch++;
        container.invalidate(artworkAccountScopeProvider);
      case 'user':
        user = 'synthetic-other';
        container.invalidate(currentUserIdProvider);
      case 'remote':
        remote = PlayerRemote();
        container.invalidate(ugoiraRepositoryProvider);
      case 'processor':
        processor = PlayerProcessor();
        container.invalidate(ugoiraProcessorProvider);
      case 'artwork':
        artwork = DemoArtworkRepository(details: [demoUgoiraDetail]);
        container.invalidate(artworkRepositoryProvider);
      case 'manager':
        manager = newManager();
        container.invalidate(downloadManagerProvider);
    }
  }

  Future<void> dispose(WidgetTester t) async {
    if (disposed) return;
    disposed = true;
    await t.pumpWidget(const SizedBox.shrink());
    await t.pump();
    router.dispose();
    container.dispose();
    for (final gate in [
      remote.metadataGate,
      remote.archiveGate,
      processor.gate,
      media.albumGate,
      media.shareGate,
      media.settingsGate,
    ]) {
      if (gate != null && !gate.isCompleted) gate.complete();
    }
    final closing = Future.wait(managers.map((m) => m.close()));
    var closed = false;
    unawaited(closing.then((_) => closed = true));
    for (var i = 0; i < 60 && !closed; i++) {
      await playerPump(t, count: 1);
    }
    expect(closed, true, reason: 'synthetic managers must finish closing');
    await closing;
  }
}

Finder playerKey(String key) => find.byKey(ValueKey(key));
Future<void> playerPump(WidgetTester t, {int count = 8}) async {
  for (var i = 0; i < count; i++) {
    await t.pump(const Duration(milliseconds: 40));
    await t.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 2)),
    );
  }
}

Future<void> playerTap(WidgetTester t, String key) async {
  await t.ensureVisible(playerKey(key));
  await t.tap(playerKey(key));
  await playerPump(t);
}

Future<PlayerFixture> mountPlayer(
  WidgetTester t, {
  PlayerRemote? remote,
  PlayerProcessor? processor,
  Size size = const Size(390, 844),
  double scale = 1,
}) async {
  final f = PlayerFixture(remote: remote, processor: processor);
  await f.mount(t, size: size, scale: scale);
  addTearDown(() => f.dispose(t));
  return f;
}

Future<void> exportPlayer(WidgetTester t) async {
  await playerTap(t, 'ugoira-export');
  await playerTap(t, 'ugoira-start-export');
}

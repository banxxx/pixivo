import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/app/app.dart';
import 'package:pixivo/app/router.dart';
import 'package:pixivo/features/artworks/application/artwork_providers.dart';
import 'package:pixivo/features/artworks/application/artwork_account_scope.dart';
import 'package:pixivo/features/artworks/data/demo_artwork_repository.dart';
import 'package:pixivo/features/artworks/data/demo_artworks.dart';
import 'package:pixivo/features/auth/application/auth_providers.dart';
import 'package:pixivo/features/artists/application/artist_providers.dart';
import 'package:pixivo/features/artists/data/demo_artist_repository.dart';
import 'package:pixivo/features/downloads/application/download_controller.dart';
import 'package:pixivo/features/downloads/application/download_manager.dart';
import 'package:pixivo/features/downloads/data/memory_download_store.dart';
import 'package:pixivo/features/downloads/domain/download_models.dart';
import 'package:pixivo/features/ugoira/application/ugoira_controller.dart';
import 'package:pixivo/features/ugoira/presentation/ugoira_frame_player.dart';
import 'package:pixivo/features/settings/application/app_preferences_provider.dart';
import 'package:pixivo/features/settings/domain/app_preferences.dart';
import 'package:pixivo/features/discover/application/discovery_providers.dart';
import 'package:pixivo/features/discover/data/demo_discovery_repository.dart';

import 'image_loading.dart';
import 'ugoira_fakes.dart';

final _syntheticScopeProvider =
    NotifierProvider<_SyntheticScope, ArtworkAccountScope>(_SyntheticScope.new);

class _SyntheticScope extends Notifier<ArtworkAccountScope> {
  @override
  ArtworkAccountScope build() => const ArtworkAccountScope(
    accountScope: 'synthetic-animation',
    accountEpoch: 1,
  );
  void switchAccount() => state = const ArtworkAccountScope(
    accountScope: 'synthetic-other',
    accountEpoch: 2,
  );
}

Future<ProviderContainer> mountUgoiraApp(
  WidgetTester tester, {
  FakeUgoiraRepository? repository,
  FakeUgoiraProcessor? processor,
  DownloadManager? manager,
  Size size = const Size(390, 844),
  double textScale = 1,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  final container = ProviderContainer(
    overrides: [
      discoveryRepositoryProvider.overrideWithValue(DemoDiscoveryRepository()),
      artworkAccountScopeProvider.overrideWith(
        (ref) => ref.watch(_syntheticScopeProvider),
      ),
      artworkRepositoryProvider.overrideWithValue(
        DemoArtworkRepository(details: [demoUgoiraDetail]),
      ),
      currentUserIdProvider.overrideWithValue('synthetic-animation-viewer'),
      artistRepositoryProvider.overrideWithValue(DemoArtistRepository()),
      ugoiraRepositoryProvider.overrideWithValue(
        repository ?? FakeUgoiraRepository(),
      ),
      ugoiraProcessorProvider.overrideWithValue(
        processor ?? FakeUgoiraProcessor(),
      ),
      if (manager != null) downloadManagerProvider.overrideWithValue(manager),
    ],
  );
  addTearDown(container.dispose);
  await tester.pumpWidget(
    UncontrolledProviderScope(container: container, child: const PixivoApp()),
  );
  await settleImageWidgets(tester);
  return container;
}

Future<void> pumpUgoira(WidgetTester tester, {bool waitForImage = true}) async {
  for (var i = 0; i < 40; i++) {
    await tester.pump(const Duration(milliseconds: 10));
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 2)),
    );
    final images = tester.widgetList<RawImage>(
      find.byKey(const ValueKey('ugoira-frame')),
    );
    if (!waitForImage || images.any((image) => image.image != null)) return;
  }
}

void registerUgoiraFlowTests() {
  testWidgets(
    'autoplay starts on entry and remains paused after background resume',
    (tester) async {
      final container = await mountUgoiraApp(tester);
      await container
          .read(appPreferencesProvider.notifier)
          .update(const AppPreferences(autoplay: AnimationAutoplay.always));
      container.read(appRouterProvider).push('/artworks/demo-ugoira/ugoira');
      await pumpUgoira(tester);
      expect(
        tester
            .widget<IconButton>(find.byKey(const ValueKey('ugoira-play')))
            .tooltip,
        '暂停',
      );
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      await tester.pump();
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await pumpUgoira(tester);
      expect(
        tester
            .widget<IconButton>(find.byKey(const ValueKey('ugoira-play')))
            .tooltip,
        '播放',
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('reduced motion prevents configured animation autoplay', (
    tester,
  ) async {
    final container = await mountUgoiraApp(tester);
    await container
        .read(appPreferencesProvider.notifier)
        .update(
          const AppPreferences(
            autoplay: AnimationAutoplay.always,
            motion: MotionPreference.reduce,
          ),
        );
    container.read(appRouterProvider).push('/artworks/demo-ugoira/ugoira');
    await pumpUgoira(tester);
    expect(
      tester
          .widget<IconButton>(find.byKey(const ValueKey('ugoira-play')))
          .tooltip,
      '播放',
    );
    expect(tester.takeException(), isNull);
  });
  testWidgets(
    'I05 detail opens animation and respects pause and original delay',
    (tester) async {
      final container = await mountUgoiraApp(tester);
      container.read(appRouterProvider).push('/artworks/demo-ugoira');
      await settleImageWidgets(tester);
      final entry = find.byKey(const ValueKey('artwork-play-demo-ugoira'));
      await tester.ensureVisible(entry);
      await tester.pumpAndSettle();
      await tester.tap(entry);
      await pumpUgoira(tester);
      expect(
        tester
            .widget<IconButton>(find.byKey(const ValueKey('ugoira-play')))
            .tooltip,
        '播放',
      );
      expect(find.text('1 / 3 帧'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('ugoira-play')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 45));
      expect(find.text('2 / 3 帧'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('ugoira-play')));
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('2 / 3 帧'), findsOneWidget);
      expect(
        tester
            .widget<IconButton>(find.byKey(const ValueKey('ugoira-play')))
            .tooltip,
        '播放',
      );
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets('I05 background clears frame cache and returns paused', (
    tester,
  ) async {
    final container = await mountUgoiraApp(tester);
    container.read(appRouterProvider).push('/artworks/demo-ugoira/ugoira');
    await pumpUgoira(tester);
    await tester.tap(find.byKey(const ValueKey('ugoira-play')));
    await tester.pump();
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await tester.pump();
    expect(
      tester.widget<RawImage>(find.byKey(const ValueKey('ugoira-frame'))).image,
      isNull,
    );
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await pumpUgoira(tester);
    expect(
      tester
          .widget<IconButton>(find.byKey(const ValueKey('ugoira-play')))
          .tooltip,
      '播放',
    );
    expect(tester.takeException(), isNull);
  });
  testWidgets(
    'I05 repeated enter and leave releases controller and playing ticker',
    (tester) async {
      final container = await mountUgoiraApp(tester);
      final router = container.read(appRouterProvider);
      for (var i = 0; i < 6; i++) {
        router.push('/artworks/demo-ugoira/ugoira');
        await pumpUgoira(tester);
        await tester.tap(find.byKey(const ValueKey('ugoira-play')));
        await tester.pump(const Duration(milliseconds: 70));
        router.pop();
        await tester.pumpAndSettle();
        expect(find.byType(UgoiraFramePlayer), findsNothing);
        expect(container.read(ugoiraProvider('demo-ugoira').exists), isFalse);
      }
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets(
    'I05 loading can be canceled and a late response cannot restore it',
    (tester) async {
      final repository = FakeUgoiraRepository()..gate = Completer<void>();
      final container = await mountUgoiraApp(tester, repository: repository);
      container.read(appRouterProvider).push('/artworks/demo-ugoira/ugoira');
      await pumpUgoira(tester, waitForImage: false);
      await tester.pump(const Duration(milliseconds: 400));
      await tester.tap(find.byKey(const ValueKey('ugoira-cancel')));
      await tester.pump();
      expect(repository.lastCancellation!.isCancelled, isTrue);
      repository.gate!.complete();
      await tester.pump();
      expect(find.byType(UgoiraFramePlayer), findsNothing);
      expect(find.text('重新加载动图'), findsOneWidget);
      repository.gate = null;
      await tester.tap(find.text('重新加载动图'));
      await pumpUgoira(tester);
      expect(find.byType(UgoiraFramePlayer), findsOneWidget);
    },
  );
  testWidgets(
    'I05 export displays progress, cancels, retries and saves to download queue',
    (tester) async {
      final processor = FakeUgoiraProcessor()..exportGate = Completer<void>();
      final files = FakeUgoiraFiles();
      final media = FakeUgoiraMedia();
      final manager = DownloadManager(
        scope: 'synthetic-ui',
        store: MemoryDownloadStore(),
        transport: NoNetworkDownloadTransport(),
        files: files,
        mediaActions: media,
      );
      addTearDown(() {
        final gate = processor.exportGate;
        if (gate != null && !gate.isCompleted) gate.complete();
      });
      final container = await mountUgoiraApp(
        tester,
        processor: processor,
        manager: manager,
      );
      container.read(appRouterProvider).push('/artworks/demo-ugoira/ugoira');
      await pumpUgoira(tester);
      Future<void> export() async {
        await tester.ensureVisible(find.byKey(const ValueKey('ugoira-export')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const ValueKey('ugoira-export')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const ValueKey('ugoira-start-export')));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 400));
      }

      await export();
      await tester.ensureVisible(find.byKey(const ValueKey('ugoira-cancel')));
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey('ugoira-cancel')));
      await tester.pump();
      expect(processor.exportCancellation!.isCancelled, isFalse);
      await tester.pump(const Duration(milliseconds: 400));
      await tester.tap(find.byKey(const ValueKey('ugoira-confirm-cancel')));
      await tester.pumpAndSettle();
      expect(processor.exportCancellation!.isCancelled, isTrue);
      processor.exportGate!.complete();
      await tester.pump();
      await tester.pump();
      expect(files.existing, isEmpty);
      expect(
        manager.state.jobs.single.pages.single.status,
        DownloadPageStatus.canceled,
      );
      processor.exportGate = Completer<void>();
      await export();
      container.read(appRouterProvider).push('/downloads');
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(processor.exportCancellation!.isCancelled, isTrue);
      processor.exportGate!.complete();
      await tester.pump();
      await tester.pump();
      container.read(appRouterProvider).pop();
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('ugoira-sheet-close')));
      await tester.pumpAndSettle();
      processor.exportGate = null;
      await export();
      await tester.pump();
      await tester.pump();
      expect(manager.state.jobs.single.isCompleted, isTrue);
      expect(manager.state.jobs.single.kind, DownloadKind.animationGif);
      await tester.ensureVisible(find.text('保存到相册'));
      await tester.pumpAndSettle(
        const Duration(milliseconds: 100),
        EnginePhase.sendSemanticsUpdate,
        const Duration(seconds: 5),
      );
      await tester.tap(find.text('保存到相册'));
      await tester.pump();
      await tester.pump();
      expect(media.albums, 1);
      expect(find.text('已保存到相册'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
      final closing = manager.close();
      var closed = false;
      unawaited(
        closing.then((_) {
          closed = true;
        }),
      );
      for (var i = 0; i < 40 && !closed; i++) {
        await tester.pump(const Duration(milliseconds: 10));
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 2)),
        );
      }
      expect(closed, isTrue);
      await closing;
    },
  );
  testWidgets('I05 account change cancels the old metadata operation', (
    tester,
  ) async {
    final repository = FakeUgoiraRepository()..gate = Completer<void>();
    final container = await mountUgoiraApp(tester, repository: repository);
    container.read(appRouterProvider).push('/artworks/demo-ugoira/ugoira');
    await pumpUgoira(tester, waitForImage: false);
    await tester.pump(const Duration(milliseconds: 400));
    final old = repository.lastCancellation!;
    container.read(_syntheticScopeProvider.notifier).switchAccount();
    await tester.pump();
    expect(old.isCancelled, isTrue);
    repository.gate!.complete();
    await tester.pumpWidget(const SizedBox.shrink());
  });
  testWidgets(
    'I05 narrow screen and large text retain export action without overflow',
    (tester) async {
      final container = await mountUgoiraApp(
        tester,
        size: const Size(320, 568),
        textScale: 1.8,
      );
      container.read(appRouterProvider).push('/artworks/demo-ugoira/ugoira');
      await pumpUgoira(tester);
      await tester.ensureVisible(find.byKey(const ValueKey('ugoira-export')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('ugoira-export')), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}

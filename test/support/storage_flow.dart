import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/app/app.dart';
import 'package:pixivo/app/providers.dart';
import 'package:pixivo/app/router.dart';
import 'package:pixivo/core/config/app_data_mode.dart';
import 'package:pixivo/core/errors/app_failure.dart';
import 'package:pixivo/core/network/cancellation_signal.dart';
import 'package:pixivo/core/pagination/page_cursor.dart';
import 'package:pixivo/core/pagination/page_result.dart';
import 'package:pixivo/core/storage/app_database.dart';
import 'package:pixivo/core/storage/drift_local_data_store.dart';
import 'package:pixivo/features/artworks/application/artwork_providers.dart';
import 'package:pixivo/features/artworks/data/demo_artwork_repository.dart';
import 'package:pixivo/features/artworks/domain/artwork.dart';
import 'package:pixivo/features/artworks/domain/artwork_detail.dart';
import 'package:pixivo/features/artworks/domain/feed_query.dart';
import 'package:pixivo/features/auth/application/auth_providers.dart';
import 'package:pixivo/features/auth/application/auth_session_manager.dart';
import 'package:pixivo/features/history/application/history_controller.dart';
import 'package:pixivo/features/history/application/local_storage_providers.dart';

import 'artwork_scenarios.dart';
import 'auth_fakes.dart';
import 'image_loading.dart';

const _viewer = 'synthetic-storage-viewer';
const _firstId = 'synthetic-single';

/// I04 runs on an explicitly created temporary SQLite file and synthetic login.
void registerStorageFlowTests() {
  testWidgets('histories and offline artwork survive app reconstruction', (
    tester,
  ) async {
    final file = await _temporaryDatabase(tester);
    final first = await _mount(tester, file);
    await tester.tap(find.text('合成单图'));
    await _settle(tester);
    expect(
      first.container
          .read(historyControllerProvider)
          .browsing
          .single
          .artwork
          .id,
      _firstId,
    );
    first.container.read(appRouterProvider).go('/search');
    await _settle(tester);
    await tester.enterText(find.byKey(const ValueKey('search-input')), '风景');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await _settle(tester);
    expect(
      first.container.read(historyControllerProvider).searches.single.word,
      '风景',
    );
    first.container.read(appRouterProvider).go('/profile');
    await _settle(tester);
    await tester.tap(find.text('浏览历史'));
    await _settle(tester);
    expect(find.text('合成单图'), findsOneWidget);
    await first.close(tester);

    final reopened = await _mount(tester, file, offline: true);
    expect(find.text('正在显示本地快照'), findsOneWidget);
    expect(find.text('合成单图'), findsOneWidget);
    reopened.container.read(appRouterProvider).go('/profile');
    await _settle(tester);
    await tester.tap(find.text('浏览历史'));
    await _settle(tester);
    expect(find.text('合成单图'), findsOneWidget);
    await tester.tap(find.text('合成单图'));
    await _settle(tester);
    final detail = reopened.container
        .read(artworkProvider(_firstId))
        .requireValue;
    final detailSubscription = reopened.container.listen(
      artworkProvider(_firstId),
      (_, _) {},
    );
    expect(detail.snapshotSavedAt, isNotNull);
    expect(detail.artwork.id, _firstId);
    reopened.container.read(appRouterProvider).go('/search');
    await _settle(tester);
    expect(find.text('最近搜索'), findsOneWidget);
    expect(find.text('风景'), findsOneWidget);
    await tester.tap(find.text('风景'));
    await _settle(tester);
    expect(find.text('正在显示本地快照'), findsOneWidget);
    reopened.container.read(appRouterProvider).push('/settings/storage');
    await _settle(tester);
    await tester.drag(find.byType(ListView), const Offset(0, -700));
    await _settle(tester);
    await tester.ensureVisible(find.text('清除离线快照'));
    await _settle(tester);
    await tester.tap(find.text('清除离线快照'));
    await _settle(tester);
    await tester.tap(find.byKey(const ValueKey('clear-snapshots')));
    await _settle(tester);
    await tester.tap(find.text('清除'));
    await _settle(tester);
    expect(reopened.container.read(historyControllerProvider).error, isNull);
    expect(reopened.container.read(artworkProvider(_firstId)).hasError, isTrue);
    reopened.container.read(appRouterProvider).pop();
    await _settle(tester);
    await tester.tap(find.byTooltip('返回'));
    await _settle(tester);
    expect(find.text('正在显示本地快照'), findsNothing);
    expect(find.text('合成单图'), findsNothing);
    expect(find.text('作品加载失败'), findsOneWidget);
    expect(
      reopened.container.read(historyControllerProvider).browsing,
      hasLength(1),
    );
    expect(
      reopened.container.read(historyControllerProvider).searches,
      hasLength(1),
    );
    detailSubscription.close();
    expect(tester.takeException(), isNull);
    await reopened.close(tester);
  });

  testWidgets('logout and another synthetic account isolate local history', (
    tester,
  ) async {
    final file = await _temporaryDatabase(tester);
    final scenario = await _mount(tester, file);
    await tester.tap(find.text('合成单图'));
    await _settle(tester);
    scenario.container.read(appRouterProvider).go('/search');
    await _settle(tester);
    await tester.enterText(find.byKey(const ValueKey('search-input')), '风景');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await _settle(tester);

    await scenario.container.read(authStateProvider.notifier).signOut();
    await _settle(tester);
    expect(scenario.container.read(currentUserIdProvider), isNull);
    expect(
      scenario.container.read(historyControllerProvider).browsing,
      isEmpty,
    );
    expect(
      scenario.container.read(historyControllerProvider).searches,
      isEmpty,
    );
    expect(
      scenario.container
          .read(appRouterProvider)
          .routeInformationProvider
          .value
          .uri
          .path,
      '/home',
    );
    expect(find.byKey(const ValueKey('search-input')), findsNothing);
    scenario.container.read(appRouterProvider).go('/search');
    await _settle(tester);
    expect(
      tester
          .widget<TextField>(find.byKey(const ValueKey('search-input')))
          .controller!
          .text,
      isEmpty,
    );
    scenario.authRepository.authorizationResult = syntheticSessionRecord(
      accountId: 'synthetic-storage-other',
    );
    await scenario.container.read(authStateProvider.notifier).signIn();
    await _settle(tester);
    scenario.container.read(appRouterProvider).go('/history');
    await _settle(tester);
    expect(find.text('还没有浏览记录'), findsOneWidget);
    expect(find.text('合成单图'), findsNothing);

    await scenario.container.read(authStateProvider.notifier).signOut();
    await _settle(tester);
    scenario.authRepository.authorizationResult = syntheticSessionRecord(
      accountId: _viewer,
    );
    await scenario.container.read(authStateProvider.notifier).signIn();
    await _settle(tester);
    scenario.container.read(appRouterProvider).go('/history');
    await _settle(tester);
    expect(find.text('合成单图'), findsOneWidget);
    expect(
      scenario.container.read(historyControllerProvider).searches.single.word,
      '风景',
    );
    expect(tester.takeException(), isNull);
    await scenario.close(tester);
  });
}

Future<File> _temporaryDatabase(WidgetTester tester) async {
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  final directory = (await tester.runAsync(
    () => Directory.systemTemp.createTemp('pixivo-s13-flow-'),
  ))!;
  addTearDown(() async {
    if (await directory.exists()) await directory.delete(recursive: true);
  });
  return File('${directory.path}${Platform.pathSeparator}history.sqlite');
}

Future<_StorageScenario> _mount(
  WidgetTester tester,
  File file, {
  bool offline = false,
}) async {
  final authRepository = SyntheticAuthRepository(
    authorizationResult: syntheticSessionRecord(accountId: _viewer),
  );
  final manager = AuthSessionManager(
    repository: authRepository,
    store: MemorySessionStore(
      value: syntheticSessionRecord(accountId: _viewer),
    ),
    now: () => DateTime.utc(2026, 12, 4),
  );
  await manager.initialize();
  final store = DriftLocalDataStore(AppDatabase(NativeDatabase(file)));
  final repository = _StorageArtworkRepository(manager, offline: offline);
  final container = ProviderContainer(
    overrides: [
      appDataModeProvider.overrideWithValue(AppDataMode.online),
      authSessionManagerProvider.overrideWithValue(manager),
      authenticatedArtworkScopeOverride,
      localDataStoreProvider.overrideWithValue(store),
      historyRepositoryOverride,
      demoArtworkRepositoryProvider.overrideWithValue(repository),
      artworkRepositoryOverride,
      artistRepositoryOverride,
      discoveryRepositoryOverride,
    ],
  );
  final scenario = _StorageScenario(container, manager, authRepository);
  addTearDown(() async {
    await scenario.dispose();
  });
  await tester.pumpWidget(
    UncontrolledProviderScope(container: container, child: const PixivoApp()),
  );
  await _settle(tester);
  return scenario;
}

Future<void> _settle(WidgetTester tester) async {
  await tester.pump();
  await tester.runAsync(
    () => Future<void>.delayed(const Duration(milliseconds: 10)),
  );
  await tester.pump();
  await waitForRenderedImages(tester);
  await tester.pumpAndSettle(
    const Duration(milliseconds: 50),
    EnginePhase.sendSemanticsUpdate,
    const Duration(seconds: 5),
  );
}

final class _StorageScenario {
  _StorageScenario(this.container, this.manager, this.authRepository);

  final ProviderContainer container;
  final AuthSessionManager manager;
  final SyntheticAuthRepository authRepository;
  bool _disposed = false;

  Future<void> close(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
    await tester.runAsync(dispose);
  }

  Future<void> dispose() async {
    if (_disposed) return;
    _disposed = true;
    final closing = container.read(localStorageServiceProvider).close();
    // Dispose stream consumers before waiting for their database owner to close.
    container.dispose();
    manager.dispose();
    await closing;
  }
}

final class _StorageArtworkRepository extends DemoArtworkRepository {
  _StorageArtworkRepository(this.manager, {required this.offline})
    : super(accountScope: _viewer, details: artworkScenarios());

  final AuthSessionManager manager;
  final bool offline;

  void _checkConnection() {
    if (!manager.state.hasSession) {
      throw const AppFailure(AppFailureKind.authenticationRequired);
    }
    if (offline) throw const AppFailure(AppFailureKind.network);
  }

  @override
  Future<PageResult<Artwork>> fetchFeed(
    FeedQuery query, {
    PageCursor? cursor,
    CancellationSignal? cancellation,
  }) {
    _checkConnection();
    return super.fetchFeed(query, cursor: cursor, cancellation: cancellation);
  }

  @override
  Future<ArtworkDetail> getDetail(
    String id, {
    CancellationSignal? cancellation,
  }) {
    _checkConnection();
    return super.getDetail(id, cancellation: cancellation);
  }
}

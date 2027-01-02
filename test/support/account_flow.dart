import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/app/app.dart';
import 'package:pixivo/app/providers.dart';
import 'package:pixivo/app/router.dart';
import 'package:pixivo/app/download_providers.dart';
import 'package:pixivo/core/network/cancellation_signal.dart';
import 'package:pixivo/core/storage/local_data_store.dart';
import 'package:pixivo/features/artworks/application/artwork_account_scope.dart';
import 'package:pixivo/features/artworks/application/bookmark_controller.dart';
import 'package:pixivo/features/artworks/data/demo_artwork_repository.dart';
import 'package:pixivo/features/artworks/domain/artist.dart';
import 'package:pixivo/features/artworks/domain/artwork.dart';
import 'package:pixivo/features/artworks/domain/artwork_detail.dart';
import 'package:pixivo/features/artworks/domain/bookmark_visibility.dart';
import 'package:pixivo/features/artworks/domain/image_variants.dart';
import 'package:pixivo/features/auth/application/auth_providers.dart';
import 'package:pixivo/features/auth/application/auth_session_manager.dart';
import 'package:pixivo/features/auth/domain/session_collection.dart';
import 'package:pixivo/features/downloads/application/download_controller.dart';
import 'package:pixivo/features/downloads/data/memory_download_store.dart';
import 'package:pixivo/features/downloads/domain/download_models.dart';
import 'package:pixivo/features/history/application/local_storage_providers.dart';
import 'package:pixivo/features/novels/application/novel_reading_providers.dart';
import 'package:pixivo/features/novels/domain/novel_reading.dart';
import 'package:pixivo/features/settings/application/app_preferences_provider.dart';
import 'package:pixivo/features/settings/application/bookmark_preferences.dart';
import 'package:pixivo/features/settings/domain/app_preferences.dart';
import 'package:pixivo/features/settings/domain/bookmark_preferences_repository.dart';
import 'package:pixivo/features/discover/application/discovery_providers.dart';
import 'package:pixivo/features/discover/data/demo_discovery_repository.dart';

import 'auth_fakes.dart';
import 'image_loading.dart';

const accountA = '91000001';
const accountB = '91000002';

/// Only synthetic accounts, memory storage/transfers and existing demo assets.
void registerAccountFlowTests() {
  testWidgets(
    'switcher adds, selects, uses guest and removes saved identities',
    (tester) async {
      final s = await _mount(tester);
      await tester.tap(find.byKey(const ValueKey('account-switch')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('account-$accountB')));
      await settleImageWidgets(tester);
      expect(s.auth.state.userId, accountB);
      expect(find.text('Pixiv ID $accountB'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('account-switch')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('以游客身份体验'));
      await settleImageWidgets(tester);
      expect(s.auth.current, isNull);
      expect(s.auth.state.accounts, hasLength(2));
      await tester.tap(find.byKey(const ValueKey('account-switch')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('添加 Pixiv 账号'));
      await settleImageWidgets(tester);
      expect(s.auth.state.userId, '91000003');
      expect(s.auth.state.accounts, hasLength(3));
      await tester.tap(find.byKey(const ValueKey('account-switch')));
      await tester.pumpAndSettle();
      final row = find.byKey(const ValueKey('account-$accountA'));
      await tester.longPress(row);
      await tester.pumpAndSettle();
      await tester.tap(find.text('移除账号'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('确认移除'));
      await settleImageWidgets(tester);
      expect(s.auth.state.userId, '91000003');
      expect(s.auth.state.accounts.map((a) => a.id), [accountB, '91000003']);
      await tester.tap(find.byTooltip('关闭'));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.byKey(const ValueKey('account-clear-all')),
        200,
      );
      await tester.tap(find.byKey(const ValueKey('account-clear-all')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('account-confirm-action')));
      await settleImageWidgets(tester);
      expect(s.store.accounts.accounts, isEmpty);
      expect(s.auth.current, isNull);
      expect(tester.takeException(), isNull);
      await s.close(tester);
    },
  );

  testWidgets(
    'account change closes private pages and dialogs without a stale return stack',
    (tester) async {
      final s = await _mount(tester);
      final router = s.container.read(appRouterProvider);
      router.go('/home');
      await settleImageWidgets(tester);
      unawaited(router.push('/settings/appearance'));
      await settleImageWidgets(tester);
      unawaited(
        showDialog<void>(
          context: tester.element(find.text('外观与语言').first),
          builder: (_) => const AlertDialog(title: Text('合成旧账号的对话框')),
        ),
      );
      await tester.pumpAndSettle();
      expect(router.canPop(), isTrue);
      await s.auth.switchAccount(accountB);
      await settleImageWidgets(tester);
      expect(router.routeInformationProvider.value.uri.path, '/home');
      expect(router.canPop(), isFalse);
      expect(find.text('合成旧账号的对话框'), findsNothing);
      expect(find.text('外观与语言'), findsNothing);
      expect(tester.takeException(), isNull);
      await s.close(tester);
    },
  );

  testWidgets(
    'account scopes isolate local history, reading, bookmarks and pause old downloads',
    (tester) async {
      final s = await _mount(tester);
      final c = s.container;
      final preferenceSubscription = c.listen(
        bookmarkPreferencesProvider,
        (_, _) {},
      );
      addTearDown(preferenceSubscription.close);
      await tester.pump();
      final aLocal = c.read(localStorageSessionProvider);
      final aDownloads = c.read(downloadManagerProvider)!;
      final aTransport = s.transports.last;
      await aLocal.recordSearch(
        StoredSearchEntry(
          word: '合成 A 搜索',
          kind: 'artwork',
          searchedAt: DateTime.utc(2026),
        ),
      );
      await aLocal.writePreferences(
        const LocalHistoryPreferences(searchEnabled: false),
      );
      await aLocal.writeContentControls('{"syntheticAccount":"A"}');
      await c
          .read(novelReadingRepositoryProvider)
          .savePreferences(
            const NovelReadingPreferences(
              fontSize: 24,
              theme: NovelTheme.sepia,
            ),
          );
      await c
          .read(bookmarkPreferencesProvider.notifier)
          .setVisibility(BookmarkVisibility.private);
      await c
          .read(appPreferencesProvider.notifier)
          .update(const AppPreferences(appearance: AppAppearance.dark));
      c
          .read(bookmarkControllerProvider.notifier)
          .acceptSnapshot(
            _detail('91001001').artwork.withBookmark(true),
            requestRevision: 0,
          );
      await aLocal.writeSnapshot(
        StoredSnapshot(
          key: 'detail:synthetic',
          kind: 'detail',
          payload: '{}',
          savedAt: DateTime.utc(2026),
        ),
        expectedRevision: aLocal.snapshotRevision,
      );
      final completed = await aDownloads.enqueue(_detail('91001001'));
      final firstTransfer = aTransport.started.single;
      aTransport.emit(
        TransferUpdate(
          id: firstTransfer.id,
          status: DownloadPageStatus.completed,
        ),
      );
      await _until(
        tester,
        () => aDownloads.state.jobs.any(
          (job) => job.id == completed && job.isCompleted,
        ),
      );
      final completedPath =
          aDownloads.state.jobs.single.pages.single.relativePath;
      await aDownloads.enqueue(_detail('91001002'));
      final activeTransfer = aTransport.started.last;
      await s.auth.switchAccount(accountB);
      await settleImageWidgets(tester);
      final bDownloads = c.read(downloadManagerProvider)!;
      await bDownloads.initialize();
      expect(aTransport.canceled, contains(activeTransfer.id));
      expect(aTransport.closed, isTrue);
      expect(bDownloads.state.jobs, isEmpty);
      expect(aLocal.isActive, isFalse);
      await expectLater(
        aLocal.readSearchHistory(),
        throwsA(isA<RequestCancelled>()),
      );
      final bLocal = c.read(localStorageSessionProvider);
      expect(await bLocal.readSearchHistory(), isEmpty);
      expect((await bLocal.readPreferences()).searchEnabled, isTrue);
      expect(await bLocal.readContentControls(), isNull);
      expect(
        (await c.read(novelReadingRepositoryProvider).read())
            .preferences
            .fontSize,
        19,
      );
      expect(c.read(bookmarkPreferencesProvider).visibility, isNull);
      expect(c.read(bookmarkProvider('91001001')).isBookmarked, isNull);
      expect(
        c.read(appPreferencesProvider).value.appearance,
        AppAppearance.dark,
      );
      await bLocal.recordSearch(
        StoredSearchEntry(
          word: '合成 B 搜索',
          kind: 'artwork',
          searchedAt: DateTime.utc(2026),
        ),
      );
      await c
          .read(bookmarkPreferencesProvider.notifier)
          .setVisibility(BookmarkVisibility.public);
      await s.auth.switchAccount(accountA);
      await settleImageWidgets(tester);
      final returned = c.read(downloadManagerProvider)!;
      await returned.initialize();
      final restoredLocal = c.read(localStorageSessionProvider);
      expect((await restoredLocal.readSearchHistory()).single.word, '合成 A 搜索');
      expect((await restoredLocal.readPreferences()).searchEnabled, isFalse);
      expect(
        await restoredLocal.readContentControls(),
        '{"syntheticAccount":"A"}',
      );
      expect(await restoredLocal.readSnapshot('detail:synthetic'), isNull);
      expect(
        (await c.read(novelReadingRepositoryProvider).read())
            .preferences
            .fontSize,
        24,
      );
      expect(
        c.read(bookmarkPreferencesProvider).visibility,
        BookmarkVisibility.private,
      );
      expect(
        returned.state.jobs
            .singleWhere((job) => job.id == completed)
            .pages
            .single
            .relativePath,
        completedPath,
      );
      expect(
        returned.state.jobs
            .singleWhere((job) => job.artworkId == '91001002')
            .pages
            .single
            .status,
        DownloadPageStatus.paused,
      );
      expect(s.transports.last.started, isEmpty);
      await s.auth.signOut();
      await settleImageWidgets(tester);
      s.repository.authorizationResult = syntheticSessionRecord(
        accountId: accountA,
        expiresAt: DateTime.utc(2030),
      );
      await s.auth.signIn();
      await settleImageWidgets(tester);
      expect(
        (await c.read(localStorageSessionProvider).readSearchHistory())
            .single
            .word,
        '合成 A 搜索',
      );
      expect(tester.takeException(), isNull);
      await s.close(tester);
    },
  );

  testWidgets(
    'switcher remains scrollable with large text and multiple accounts',
    (tester) async {
      final s = await _mount(tester, largeText: true);
      await tester.scrollUntilVisible(
        find.byKey(const ValueKey('account-switch')),
        180,
      );
      await tester.ensureVisible(find.byKey(const ValueKey('account-switch')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('account-switch')));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('以游客身份体验'),
        160,
        scrollable: find.byType(Scrollable).last,
      );
      await Scrollable.ensureVisible(
        tester.element(find.text('以游客身份体验')),
        alignment: .5,
      );
      await tester.pumpAndSettle();
      expect(find.text('以游客身份体验').hitTestable(), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.tap(find.text('以游客身份体验'));
      await settleImageWidgets(tester);
      expect(s.auth.current, isNull);
      await s.close(tester);
    },
  );
}

Future<_Scenario> _mount(WidgetTester tester, {bool largeText = false}) async {
  tester.view.physicalSize = largeText
      ? const Size(320, 568)
      : const Size(390, 844);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  if (largeText) {
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  }
  final store = MemorySessionStore(
    accounts: SessionCollection(
      accounts: [
        for (final id in [accountA, accountB])
          StoredAccount(
            id: id,
            session: syntheticSessionRecord(
              accountId: id,
              expiresAt: DateTime.utc(2030),
            ),
          ),
      ],
      activeId: accountA,
    ),
  );
  final repository = SyntheticAuthRepository(
    authorizationResult: syntheticSessionRecord(
      accountId: '91000003',
      expiresAt: DateTime.utc(2030),
    ),
  );
  final auth = AuthSessionManager(
    repository: repository,
    store: store,
    now: () => DateTime.utc(2026, 12, 5),
  );
  await auth.initialize();
  final transports = <_Transport>[];
  final files = <String, _Files>{};
  final c = ProviderContainer(
    overrides: [
      discoveryRepositoryProvider.overrideWithValue(DemoDiscoveryRepository()),
      authSessionManagerProvider.overrideWithValue(auth),
      authenticatedArtworkScopeOverride,
      artworkRepositoryOverride,
      demoArtworkRepositoryProvider.overrideWith((ref) {
        final scope = ref.watch(artworkAccountScopeProvider);
        return DemoArtworkRepository(
          accountScope: scope.accountScope,
          accountEpoch: scope.accountEpoch,
          pageSize: 4,
        );
      }),
      historyRepositoryOverride,
      nativeDownloadManagerOverride,
      downloadStoreProvider.overrideWithValue(MemoryDownloadStore()),
      downloadFilesProvider.overrideWith(
        (ref) => files.putIfAbsent(
          ref.watch(downloadAccountScopeProvider),
          _Files.new,
        ),
      ),
      downloadTransportProvider.overrideWith((ref) {
        ref.watch(artworkAccountScopeProvider);
        ref.watch(downloadAccountScopeProvider);
        final transport = _Transport();
        transports.add(transport);
        return transport;
      }),
      downloadMediaActionsProvider.overrideWithValue(_Media()),
      bookmarkPreferencesRepositoryProvider.overrideWithValue(
        _BookmarkPreferences(),
      ),
    ],
  );
  c.read(appRouterProvider).go('/settings/account');
  await tester.pumpWidget(
    UncontrolledProviderScope(container: c, child: const PixivoApp()),
  );
  await settleImageWidgets(tester);
  await c.read(downloadManagerProvider)!.initialize();
  final scenario = _Scenario(c, auth, repository, store, transports);
  addTearDown(() async {
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
    await scenario.dispose(tester);
  });
  return scenario;
}

class _Scenario {
  _Scenario(
    this.container,
    this.auth,
    this.repository,
    this.store,
    this.transports,
  );
  final ProviderContainer container;
  final AuthSessionManager auth;
  final SyntheticAuthRepository repository;
  final MemorySessionStore store;
  final List<_Transport> transports;
  bool closed = false;
  Future<void> close(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
    await dispose(tester);
  }

  Future<void> dispose(WidgetTester tester) async {
    if (closed) return;
    closed = true;
    final lifecycle = container.read(downloadLifecycleProvider);
    container.dispose();
    auth.dispose();
    var complete = false;
    final closing = lifecycle.close().whenComplete(() => complete = true);
    for (var i = 0; i < 100 && !complete; i++) {
      await tester.pump(const Duration(milliseconds: 1));
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 10)),
      );
    }
    expect(
      complete,
      isTrue,
      reason: 'download lifecycle should finish after listeners are disposed',
    );
    await closing;
  }
}

ArtworkDetail _detail(String id) => ArtworkDetail(
  artwork: Artwork(
    id: id,
    title: '合成下载 $id',
    artist: const Artist(id: '91009000', name: '合成作者'),
    images: ImageVariants(
      original: Uri.https('i.pximg.net', '/synthetic/$id.png'),
    ),
    pageCount: 1,
  ),
);

Future<void> _until(WidgetTester tester, bool Function() ready) async {
  for (var i = 0; i < 100 && !ready(); i++) {
    await tester.pump(const Duration(milliseconds: 20));
  }
  expect(ready(), isTrue);
}

class _BookmarkPreferences implements BookmarkPreferencesRepository {
  final values = <String, BookmarkVisibility>{};
  @override
  Future<BookmarkVisibility?> readVisibility(String scope) async =>
      values[scope];
  @override
  Future<void> writeVisibility(String scope, BookmarkVisibility value) async {
    values[scope] = value;
  }
}

class _Transport implements DownloadTransport {
  final events = StreamController<TransferUpdate>.broadcast();
  final started = <TransferRequest>[];
  final canceled = <String>[];
  bool closed = false;
  void emit(TransferUpdate update) => events.add(update);
  @override
  Stream<TransferUpdate> get updates => events.stream;
  @override
  Future<void> initialize() async {}
  @override
  Future<void> configure(DownloadPreferences preferences) async {}
  @override
  Future<bool> start(TransferRequest request) async {
    started.add(request);
    return true;
  }

  @override
  Future<bool> pause(String id) async => false;
  @override
  Future<bool> resume(String id) async => false;
  @override
  Future<void> cancel(String id) async {
    canceled.add(id);
  }

  @override
  Future<void> forget(Set<String> ids) async {}
  @override
  Future<Map<String, TransferUpdate>> recover(Set<String> ids) async => {};
  @override
  Future<void> close() async {
    closed = true;
    await events.close();
  }
}

class _Files implements DownloadFiles {
  final existing = <String>{};
  @override
  Future<void> prepare(String path) async {
    existing.add(path);
  }

  @override
  Future<void> copyAsset(
    Uri asset,
    String path, {
    CancellationSignal? cancellation,
  }) async {
    existing.add(path);
  }

  @override
  Future<DownloadedFile> finish({
    required String partPath,
    required String destinationStem,
    required DownloadFormat format,
    CancellationSignal? cancellation,
  }) async {
    final path = '$destinationStem.png';
    existing.add(path);
    return DownloadedFile(relativePath: path, byteCount: 64);
  }

  @override
  Future<DownloadedFile?> inspect(String path) async => existing.contains(path)
      ? DownloadedFile(relativePath: path, byteCount: 64)
      : null;
  @override
  Future<Uri?> fileUri(String path) async => null;
  @override
  Future<void> deleteFiles(List<String> paths) async {
    existing.removeAll(paths);
  }

  @override
  Future<void> deleteJob(String directory) async {
    existing.removeWhere((p) => p.startsWith('$directory/'));
  }

  @override
  Future<DownloadStorageUsage> usage(String directory) async =>
      const DownloadStorageUsage(usedBytes: 64, availableBytes: 1000000);
}

class _Media implements DownloadMediaActions {
  @override
  Future<void> exportImage(Uri file) async =>
      throw StateError('No real export in synthetic tests.');
  @override
  Future<DownloadShareOutcome> shareArtwork({
    required String artworkId,
    required String title,
    ShareOrigin? origin,
  }) async => DownloadShareOutcome.unavailable;
}

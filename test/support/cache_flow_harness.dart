import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/app/theme/app_theme.dart';
import 'package:pixivo/core/images/image_cache_service.dart';
import 'package:pixivo/core/images/image_cache_service_provider.dart';
import 'package:pixivo/features/artworks/application/artwork_account_scope.dart';
import 'package:pixivo/features/downloads/application/download_controller.dart';
import 'package:pixivo/features/history/application/history_controller.dart';
import 'package:pixivo/features/history/application/local_storage_providers.dart';
import 'package:pixivo/features/settings/application/cache_cleanup_controller.dart';
import 'package:pixivo/features/settings/presentation/cache_cleanup_dialog.dart';
import 'package:pixivo/features/settings/presentation/storage_cache_sheet.dart';
import 'package:pixivo/features/settings/presentation/storage_settings_page.dart';
import 'package:pixivo/l10n/generated/app_localizations.dart';
import 'package:pixivo/shared/widgets/app_modal.dart';

import 'image_loading.dart';
import 'storage_settings_fakes.dart';
import 'system_dialog_fakes.dart';

/// No ImageCacheService constructor, file system, HTTP or platform is invoked.
class MemoryCleanupCache implements ImageCacheService {
  int bytes = 1288490189;
  Completer<void>? gate;
  bool fail = false;
  int clears = 0;
  @override
  bool isClosed = false;
  @override
  Future<int> diskUsageBytes() async => bytes;
  @override
  Future<void> dispose() async {
    clears++;
    isClosed = true;
    await gate?.future;
    if (fail) throw StateError('Synthetic cache failure');
  }

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw StateError('Unexpected cache operation');
}

class FlowHistory extends DialogHistory {
  Completer<void>? snapshotGate;
  bool snapshotFail = false;
  @override
  Future<void> clearSnapshots() async {
    snapshotClears++;
    await snapshotGate?.future;
    if (snapshotFail) throw StateError('Synthetic snapshot failure');
  }
}

class CacheFlowHarness {
  var history = FlowHistory();
  var cache = MemoryCleanupCache();
  final storage = SyntheticStorageFixture();
  final navigator = GlobalKey<NavigatorState>();
  final boundary = GlobalKey();
  final dark = ValueNotifier(false);
  late final container = ProviderContainer(
    overrides: [
      artworkAccountScopeProvider.overrideWith(
        (ref) => ref.watch(dialogAccountProvider),
      ),
      historyRepositoryProvider.overrideWith((_) => history),
      imageCacheServiceProvider.overrideWith((_) {
        if (cache.isClosed) cache = MemoryCleanupCache()..bytes = 0;
        return cache;
      }),
      downloadManagerProvider.overrideWithValue(storage.manager),
      localStorageIssueProvider.overrideWith((_) => Stream.value(null)),
    ],
  );
  CacheCleanupController get controller =>
      container.read(cacheCleanupProvider.notifier);
  CacheCleanupState get state => container.read(cacheCleanupProvider);
  void replaceCache() {
    cache = MemoryCleanupCache();
    container.invalidate(imageCacheServiceProvider);
  }

  void replaceHistory() {
    history = FlowHistory();
    container.invalidate(historyRepositoryProvider);
  }

  void viewport(WidgetTester t, {bool large = false}) {
    t.view.devicePixelRatio = 1;
    t.view.physicalSize = large ? const Size(320, 568) : const Size(390, 844);
    t.view.padding = const FakeViewPadding(top: 44, bottom: 34);
    t.view.viewPadding = const FakeViewPadding(top: 44, bottom: 34);
    t.platformDispatcher.textScaleFactorTestValue = large ? 2 : 1;
  }

  Future<void> mount(
    WidgetTester t, {
    bool metadata = false,
    bool storagePage = false,
  }) async {
    viewport(t);
    await storage.manager.initialize();
    await container.read(historyControllerProvider.notifier).reload();
    addTearDown(() async {
      await t.pumpWidget(const SizedBox.shrink());
      await t.pump();
      container.dispose();
      dark.dispose();
      var closed = false;
      final closing = storage.manager.close().whenComplete(() => closed = true);
      for (var i = 0; i < 50 && !closed; i++) {
        await t.pump(const Duration(milliseconds: 1));
      }
      await closing;
      t.view.reset();
      t.platformDispatcher.clearTextScaleFactorTestValue();
      t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    });
    await t.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: RepaintBoundary(
          key: boundary,
          child: ValueListenableBuilder<bool>(
            valueListenable: dark,
            builder: (_, value, _) => MaterialApp(
              navigatorKey: navigator,
              debugShowCheckedModeBanner: false,
              theme: (value ? AppTheme.dark : AppTheme.light).copyWith(
                platform: TargetPlatform.android,
              ),
              locale: const Locale('zh', 'CN'),
              supportedLocales: const [Locale('zh', 'CN')],
              localizationsDelegates: const [
                AppLocalizations.delegate,
                ...GlobalMaterialLocalizations.delegates,
              ],
              home: storagePage
                  ? const StorageSettingsPage()
                  : metadata
                  ? const Scaffold(body: StorageCacheSheet())
                  : Scaffold(
                      body: Builder(
                        builder: (context) => TextButton(
                          onPressed: () => showAppDialog<void>(
                            context: context,
                            useSafeArea: false,
                            barrierDismissible: false,
                            builder: (_) => const CacheCleanupDialog(),
                          ),
                          child: const Text('打开缓存'),
                        ),
                      ),
                    ),
            ),
          ),
        ),
      ),
    );
    await settleImageWidgets(t);
    if (!metadata && !storagePage) await tap(t, find.text('打开缓存'));
  }

  Future<void> tap(WidgetTester t, Finder finder) async {
    await t.ensureVisible(finder);
    await t.pump();
    expect(finder.hitTestable(), findsOneWidget);
    await t.tap(finder);
    await t.pump();
    await t.pump(const Duration(milliseconds: 400));
    if (find.byType(LinearProgressIndicator).evaluate().isEmpty) {
      await settleImageWidgets(t);
    }
  }

  VoidCallback confirm(WidgetTester t) => t
      .widget<FilledButton>(find.byKey(const ValueKey('cache-confirm')))
      .onPressed!;
  Future<void> cover(WidgetTester t) async {
    unawaited(
      navigator.currentState!.push(
        MaterialPageRoute<void>(
          builder: (_) => const Scaffold(body: Text('合成覆盖页')),
        ),
      ),
    );
    await t.pumpAndSettle();
  }

  Future<void> uncover(WidgetTester t) async {
    navigator.currentState!.pop();
    await t.pumpAndSettle();
  }
}

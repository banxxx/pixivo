import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/app/theme/app_theme.dart';
import 'package:pixivo/core/images/image_cache_service_provider.dart';
import 'package:pixivo/features/artworks/application/artwork_account_scope.dart';
import 'package:pixivo/features/downloads/application/download_controller.dart';
import 'package:pixivo/features/downloads/application/download_manager.dart';
import 'package:pixivo/features/downloads/domain/download_models.dart';
import 'package:pixivo/features/settings/presentation/storage_settings_page.dart';
import 'package:pixivo/l10n/generated/app_localizations.dart';
import 'package:pixivo/shared/widgets/app_segmented_control.dart';

import 'cache_flow_harness.dart';
import 'download_management_fakes.dart';
import 'image_loading.dart';
import 'system_dialog_fakes.dart';

class FlowDownloadFiles extends ManagementFiles {
  Completer<void>? usageGate;
  int usageCalls = 0;
  @override
  Future<DownloadStorageUsage> usage(String directory) async {
    usageCalls++;
    await usageGate?.future;
    return super.usage(directory);
  }
}

class FlowDownloadFixture {
  final store = ManagementStore(),
      files = FlowDownloadFiles(),
      transport = ManagementTransport(),
      media = ManagementMedia();
  late final manager = DownloadManager(
    scope: managementScope,
    store: store,
    files: files,
    transport: transport,
    mediaActions: media,
    clock: () => managementNow,
  );
  void seed(List<DownloadJob> jobs) {
    for (final job in jobs) {
      store.jobs[job.id] = job;
      for (final p in job.pages.where((p) => p.isActive)) {
        transport.recovered[p.transferId!] = TransferUpdate(
          id: p.transferId!,
          status: p.status,
          receivedBytes: p.receivedBytes,
          totalBytes: p.totalBytes,
        );
      }
    }
    files.usedBytes = jobs.fold(0, (sum, j) => sum + j.byteCount);
  }
}

class StorageDownloadHarness {
  final initial = FlowDownloadFixture();
  late FlowDownloadFixture current = initial;
  final extra = <FlowDownloadFixture>[];
  var cache = MemoryCleanupCache();
  final cacheInstances = <MemoryCleanupCache>[];
  final navigator = GlobalKey<NavigatorState>(), boundary = GlobalKey();
  final dark = ValueNotifier(false);
  late final container = ProviderContainer(
    overrides: [
      downloadManagerProvider.overrideWith((_) => current.manager),
      artworkAccountScopeProvider.overrideWith(
        (ref) => ref.watch(dialogAccountProvider),
      ),
      imageCacheServiceProvider.overrideWith((_) {
        if (cache.isClosed) {
          cache = MemoryCleanupCache()..bytes = 0;
          cacheInstances.add(cache);
        }
        return cache;
      }),
    ],
  );
  StorageDownloadHarness() {
    cacheInstances.add(cache);
  }
  void viewport(WidgetTester t, {bool large = false, bool tall = false}) {
    t.view.devicePixelRatio = 1;
    t.view.physicalSize = large
        ? const Size(320, 568)
        : Size(390, tall ? 980 : 844);
    t.view.padding = const FakeViewPadding(top: 44, bottom: 34);
    t.view.viewPadding = const FakeViewPadding(top: 44, bottom: 34);
    t.platformDispatcher.textScaleFactorTestValue = large ? 2 : 1;
  }

  Future<void> mount(
    WidgetTester t, {
    List<DownloadJob>? jobs,
    bool large = false,
  }) async {
    viewport(t, large: large);
    dark.value = large;
    initial.seed(
      jobs ??
          [
            managementJob('done', DownloadPageStatus.completed),
            managementJob('failed', DownloadPageStatus.failed),
          ],
    );
    await initial.manager.initialize();
    addTearDown(() async {
      await t.pumpWidget(const SizedBox.shrink());
      await t.pump();
      container.dispose();
      dark.dispose();
      var done = false;
      final close = Future.wait([
        initial.manager.close(),
        for (final f in extra) f.manager.close(),
      ]).whenComplete(() => done = true);
      for (var i = 0; i < 50 && !done; i++) {
        await t.pump(const Duration(milliseconds: 1));
      }
      await close;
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
              locale: const Locale('zh'),
              supportedLocales: AppLocalizations.supportedLocales,
              localizationsDelegates: const [
                AppLocalizations.delegate,
                ...GlobalMaterialLocalizations.delegates,
              ],
              home: const StorageSettingsPage(),
            ),
          ),
        ),
      ),
    );
    await settleImageWidgets(t);
  }

  Future<void> replace(WidgetTester t) async {
    current = FlowDownloadFixture();
    extra.add(current);
    await current.manager.initialize();
    container.invalidate(downloadManagerProvider);
    await t.pump();
    await t.pump(const Duration(milliseconds: 100));
  }

  Future<void> cover(WidgetTester t) async {
    unawaited(
      navigator.currentState!.push(
        MaterialPageRoute<void>(
          builder: (_) => const Scaffold(body: Text('合成覆盖页')),
        ),
      ),
    );
    await settleImageWidgets(t);
  }

  Future<void> uncover(WidgetTester t) async {
    navigator.currentState!.pop();
    await settleImageWidgets(t);
  }

  Finder key(String value) => find.byKey(ValueKey(value));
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

  Future<void> open(WidgetTester t) => tap(t, key('storage-clean-downloads'));
  Future<void> select(WidgetTester t) => tap(t, key('cleanup-confirm'));
  Future<void> confirm(WidgetTester t) =>
      tap(t, key('storage-download-confirm'));
  ValueChanged<DownloadQuality> quality(WidgetTester t) => t
      .widget<AppSegmentedControl<DownloadQuality>>(key('storage-quality'))
      .onChanged!;
  Future<void> retry(WidgetTester t, String panel) => tap(
    t,
    find.descendant(of: key(panel), matching: find.byType(TextButton)),
  );
}

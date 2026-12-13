import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/core/images/image_cache_service_provider.dart';
import 'package:pixivo/features/downloads/application/download_controller.dart';
import 'package:pixivo/features/downloads/domain/download_models.dart';
import 'package:pixivo/features/downloads/presentation/download_cleanup_sheet.dart';
import 'package:pixivo/features/downloads/presentation/download_confirmation_dialog.dart';
import 'package:pixivo/shared/widgets/app_notice.dart';

import '../../support/cache_flow_harness.dart';
import '../../support/download_management_fakes.dart';
import '../../support/image_loading.dart';
import '../../support/storage_download_harness.dart';
import '../../support/system_dialog_fakes.dart';

void main() {
  testWidgets(
    'storage opens categories once and cancellation restores scroll',
    (t) async {
      final h = StorageDownloadHarness();
      await h.mount(t);
      final row = h.key('storage-clean-downloads');
      await t.ensureVisible(row);
      await t.pumpAndSettle();
      final y = t.getTopLeft(row).dy;
      final open = t
          .widget<InkWell>(
            find.descendant(of: row, matching: find.byType(InkWell)).first,
          )
          .onTap!;
      open();
      open();
      await t.pumpAndSettle();
      expect(find.byType(DownloadCleanupSheet), findsOneWidget);
      expect(
        t.widget<CheckboxListTile>(h.key('cleanup-completed')).value,
        isFalse,
      );
      expect(t.widget<CheckboxListTile>(h.key('cleanup-failed')).value, isTrue);
      expect(
        t.widget<CheckboxListTile>(h.key('cleanup-images')).value,
        isFalse,
      );
      await h.tap(t, find.text('取消'));
      expect(t.getTopLeft(row).dy, closeTo(y, .01));
      expect(h.initial.files.attempts, isEmpty);
      expect(h.cache.clears, 0);
    },
  );

  testWidgets(
    'default cleanup removes interrupted tasks and preserves completed cache',
    (t) async {
      final h = StorageDownloadHarness();
      await h.mount(t);
      await h.open(t);
      await h.select(t);
      await h.confirm(t);
      expect(h.initial.manager.state.jobs.map((j) => j.id), ['done']);
      expect(h.cache.clears, 0);
      expect(find.text('下载已清理'), findsOneWidget);
    },
  );

  testWidgets('resumed category is rechecked after confirmation and excluded', (
    t,
  ) async {
    final h = StorageDownloadHarness();
    await h.mount(
      t,
      jobs: [managementJob('paused', DownloadPageStatus.paused)],
    );
    await h.open(t);
    await h.select(t);
    await h.initial.manager.resume('paused');
    await t.pumpAndSettle();
    await h.confirm(t);
    expect(h.initial.files.attempts, isEmpty);
    expect(h.initial.manager.state.jobs.single.hasActivePages, isTrue);
    expect(find.text('下载已清理'), findsNothing);
  });

  testWidgets(
    'selected completed deletion failure retries canceled intent only',
    (t) async {
      final h = StorageDownloadHarness();
      await h.mount(
        t,
        jobs: [
          managementJob('done', DownloadPageStatus.completed),
          managementJob('failed', DownloadPageStatus.failed),
        ],
      );
      h.initial.files.failures.add('done');
      await h.open(t);
      await h.tap(t, h.key('cleanup-completed'));
      await h.select(t);
      await h.confirm(t);
      expect(h.initial.manager.state.jobs.single.id, 'done');
      expect(h.key('storage-download-failure'), findsOneWidget);
      h.initial.files.failures.clear();
      await h.retry(t, 'storage-download-failure');
      await h.confirm(t);
      expect(
        h.initial.files.attempts.where((s) => s.endsWith('/failed')),
        hasLength(1),
      );
      expect(
        h.initial.files.attempts.where((s) => s.endsWith('/done')),
        hasLength(2),
      );
      expect(h.initial.manager.state.jobs, isEmpty);
      expect(h.key('storage-download-failure'), findsNothing);
    },
  );

  testWidgets(
    'cache failure retries cache after normal reset without repeating deletion',
    (t) async {
      final h = StorageDownloadHarness();
      await h.mount(t);
      h.cache.fail = true;
      await h.open(t);
      await h.tap(t, h.key('cleanup-images'));
      await h.select(t);
      await h.confirm(t);
      expect(h.initial.files.attempts, hasLength(1));
      expect(h.key('storage-cache-failure'), findsOneWidget);
      await h.retry(t, 'storage-cache-failure');
      await h.confirm(t);
      expect(h.initial.files.attempts, hasLength(1));
      expect(h.cacheInstances.fold(0, (sum, c) => sum + c.clears), 2);
      expect(h.key('storage-cache-failure'), findsNothing);
      expect(h.initial.manager.state.jobs.single.id, 'done');
    },
  );

  testWidgets('file retry keeps successful cache stage complete', (t) async {
    final h = StorageDownloadHarness();
    await h.mount(t);
    h.initial.files.failures.add('failed');
    await h.open(t);
    await h.tap(t, h.key('cleanup-images'));
    await h.select(t);
    await h.confirm(t);
    expect(h.key('storage-download-failure'), findsOneWidget);
    expect(h.key('storage-cache-failure'), findsNothing);
    h.initial.files.failures.clear();
    await h.retry(t, 'storage-download-failure');
    await h.confirm(t);
    expect(h.cacheInstances.fold(0, (sum, c) => sum + c.clears), 1);
    expect(h.initial.files.attempts, hasLength(2));
  });

  testWidgets('cache-only cleanup remains available without download jobs', (
    t,
  ) async {
    final h = StorageDownloadHarness();
    await h.mount(t, jobs: []);
    await h.open(t);
    expect(t.widget<FilledButton>(h.key('cleanup-confirm')).onPressed, isNull);
    await h.tap(t, h.key('cleanup-images'));
    await h.select(t);
    await h.confirm(t);
    expect(h.cacheInstances.first.clears, 1);
    expect(h.initial.files.attempts, isEmpty);
    expect(find.text('图片缓存已清除'), findsOneWidget);
  });

  for (final replacement in ['account', 'manager', 'cache', 'controller']) {
    testWidgets('$replacement replacement expires storage confirmation', (
      t,
    ) async {
      final h = StorageDownloadHarness();
      await h.mount(t);
      await h.open(t);
      await h.tap(t, h.key('cleanup-images'));
      await h.select(t);
      final confirm = t
          .widget<DownloadDialogAction>(h.key('storage-download-confirm'))
          .onPressed!;
      switch (replacement) {
        case 'account':
          h.container.read(dialogAccountProvider.notifier).change();
        case 'manager':
          await h.replace(t);
        case 'cache':
          h.cache = MemoryCleanupCache();
          h.container.invalidate(imageCacheServiceProvider);
        case 'controller':
          h.container.invalidate(downloadControllerProvider);
      }
      await t.pumpAndSettle();
      confirm();
      await t.pumpAndSettle();
      expect(h.key('storage-download-confirmation'), findsNothing);
      expect(h.initial.files.attempts, isEmpty);
      expect(h.cacheInstances.first.clears, 0);
      expect(t.takeException(), isNull);
    });
  }

  testWidgets(
    'covered cleanup callbacks cannot pop cover or replay after return',
    (t) async {
      final h = StorageDownloadHarness();
      await h.mount(t);
      await h.open(t);
      final confirm = t
          .widget<FilledButton>(h.key('cleanup-confirm'))
          .onPressed!;
      final option = t
          .widget<CheckboxListTile>(h.key('cleanup-completed'))
          .onChanged!;
      final close = t
          .widget<IconButton>(
            find
                .ancestor(
                  of: find.byTooltip('关闭'),
                  matching: find.byType(IconButton),
                )
                .first,
          )
          .onPressed!;
      await h.cover(t);
      option(true);
      confirm();
      close();
      await t.pumpAndSettle();
      expect(find.text('合成覆盖页'), findsOneWidget);
      await h.uncover(t);
      expect(find.byType(DownloadCleanupSheet), findsNothing);
      expect(h.initial.files.attempts, isEmpty);
    },
  );

  testWidgets('obsolete sheet confirm cannot submit a changed selection', (
    t,
  ) async {
    final h = StorageDownloadHarness();
    await h.mount(t);
    await h.open(t);
    final confirm = t.widget<FilledButton>(h.key('cleanup-confirm')).onPressed!;
    await h.tap(t, h.key('cleanup-completed'));
    confirm();
    await t.pumpAndSettle();
    expect(find.byType(DownloadCleanupSheet), findsOneWidget);
    await h.select(t);
    await h.confirm(t);
    expect(h.initial.manager.state.jobs, isEmpty);
  });

  testWidgets('covered confirmation callbacks preserve the covering route', (
    t,
  ) async {
    final h = StorageDownloadHarness();
    await h.mount(t);
    await h.open(t);
    await h.select(t);
    final confirm = t
        .widget<DownloadDialogAction>(h.key('storage-download-confirm'))
        .onPressed!;
    await h.cover(t);
    confirm();
    await t.pumpAndSettle();
    expect(find.text('合成覆盖页'), findsOneWidget);
    await h.uncover(t);
    expect(h.key('storage-download-confirmation'), findsNothing);
    expect(h.initial.files.attempts, isEmpty);
  });

  testWidgets(
    'external cache replacement during delete blocks later cache stage',
    (t) async {
      final h = StorageDownloadHarness();
      await h.mount(t);
      final original = h.cache;
      h.initial.files.deleteGate = Completer<void>();
      await h.open(t);
      await h.tap(t, h.key('cleanup-images'));
      await h.select(t);
      await h.confirm(t);
      h.cache = MemoryCleanupCache();
      h.container.invalidate(imageCacheServiceProvider);
      await t.pump();
      h.initial.files.deleteGate!.complete();
      await settleImageWidgets(t);
      expect(original.clears, 0);
      expect(h.cache.clears, 0);
      expect(h.key('storage-cache-failure'), findsOneWidget);
      expect(
        t
            .widget<TextButton>(
              find.descendant(
                of: h.key('storage-cache-failure'),
                matching: find.byType(TextButton),
              ),
            )
            .onPressed,
        isNull,
      );
      expect(h.initial.files.attempts, hasLength(1));
    },
  );

  testWidgets('failed job resumed before retry is kept until a new selection', (
    t,
  ) async {
    final h = StorageDownloadHarness();
    await h.mount(t);
    h.initial.files.failures.add('failed');
    await h.open(t);
    await h.select(t);
    await h.confirm(t);
    h.initial.files.failures.clear();
    await h.initial.manager.retry('failed');
    await settleImageWidgets(t);
    expect(
      h.initial.manager.state.jobs
          .firstWhere((j) => j.id == 'failed')
          .hasActivePages,
      isTrue,
    );
    await h.retry(t, 'storage-download-failure');
    expect(h.initial.files.attempts, hasLength(1));
    expect(h.key('storage-download-confirmation'), findsNothing);
  });

  testWidgets('background cancels confirmation and old callbacks stay inert', (
    t,
  ) async {
    final h = StorageDownloadHarness();
    await h.mount(t);
    await h.open(t);
    await h.select(t);
    final confirm = t
        .widget<DownloadDialogAction>(h.key('storage-download-confirm'))
        .onPressed!;
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await t.pumpAndSettle();
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    confirm();
    await t.pumpAndSettle();
    expect(h.initial.files.attempts, isEmpty);
    expect(h.key('storage-download-confirmation'), findsNothing);
  });

  testWidgets(
    'late delete after manager replacement cannot clear new save busy or touch cache',
    (t) async {
      final h = StorageDownloadHarness();
      await h.mount(t);
      h.initial.files.deleteGate = Completer<void>();
      await h.open(t);
      await h.tap(t, h.key('cleanup-images'));
      await h.select(t);
      await h.confirm(t);
      await h.replace(t);
      h.current.store.writeGate = Completer<void>();
      h.quality(t)(DownloadQuality.large);
      await t.pump();
      h.initial.files.deleteGate!.complete();
      await t.pump();
      await t.pump(const Duration(milliseconds: 200));
      expect(find.byType(LinearProgressIndicator), findsOneWidget);
      expect(h.cacheInstances.first.clears, 0);
      expect(h.key('storage-download-failure'), findsNothing);
      h.current.store.writeGate!.complete();
      await settleImageWidgets(t);
      expect(h.current.store.preferences.quality, DownloadQuality.large);
    },
  );

  testWidgets('late refresh cannot release replacement operation', (t) async {
    final h = StorageDownloadHarness();
    await h.mount(t);
    h.initial.files.usageGate = Completer<void>();
    await h.tap(t, find.widgetWithText(TextButton, '刷新存储统计'));
    await h.replace(t);
    h.current.store.writeGate = Completer<void>();
    h.quality(t)(DownloadQuality.medium);
    await t.pump();
    h.initial.files.usageGate!.complete();
    await t.pump();
    await t.pump(const Duration(milliseconds: 200));
    expect(find.byType(LinearProgressIndicator), findsOneWidget);
    h.current.store.writeGate!.complete();
    await settleImageWidgets(t);
    expect(h.current.store.preferences.quality, DownloadQuality.medium);
  });

  testWidgets('late cleanup cannot release a newly opened selection sheet', (
    t,
  ) async {
    final h = StorageDownloadHarness();
    await h.mount(t);
    h.initial.files.deleteGate = Completer<void>();
    await h.open(t);
    await h.select(t);
    await h.confirm(t);
    await h.replace(t);
    await h.open(t);
    h.initial.files.deleteGate!.complete();
    await t.pumpAndSettle();
    expect(find.byType(DownloadCleanupSheet), findsOneWidget);
    await h.tap(t, h.key('cleanup-images'));
    await h.select(t);
    await h.confirm(t);
    expect(h.cacheInstances.first.clears, 1);
  });

  testWidgets(
    'cache replacement during its action cannot report new service cleaned',
    (t) async {
      final h = StorageDownloadHarness();
      await h.mount(t, jobs: []);
      final old = h.cache;
      old.gate = Completer<void>();
      await h.open(t);
      await h.tap(t, h.key('cleanup-images'));
      await h.select(t);
      await h.confirm(t);
      h.cache = MemoryCleanupCache();
      h.container.invalidate(imageCacheServiceProvider);
      await t.pump();
      old.gate!.complete();
      await settleImageWidgets(t);
      expect(h.cache.clears, 0);
      expect(h.key('storage-cache-failure'), findsOneWidget);
      expect(find.text('下载已清理'), findsNothing);
    },
  );

  for (final event in ['cover', 'background', 'manager', 'controller']) {
    testWidgets(
      'pending preference failure after $event stays out of current page',
      (t) async {
        final h = StorageDownloadHarness();
        await h.mount(t);
        h.initial.store.failWrite = true;
        h.initial.store.writeGate = Completer<void>();
        final choose = h.quality(t);
        choose(DownloadQuality.large);
        choose(DownloadQuality.medium);
        await t.pump();
        expect(h.initial.store.writes, 1);
        switch (event) {
          case 'cover':
            await h.cover(t);
            await h.uncover(t);
          case 'background':
            t.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
            await t.pump();
            t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
          case 'manager':
            await h.replace(t);
          case 'controller':
            h.container.invalidate(downloadControllerProvider);
            await t.pump();
        }
        h.initial.store.writeGate!.complete();
        await settleImageWidgets(t);
        expect(h.key('storage-save-error'), findsNothing);
        choose(DownloadQuality.medium);
        await settleImageWidgets(t);
        expect(h.initial.store.writes, 1);
      },
    );
  }

  testWidgets(
    'preference retry merges latest fields and stale retry cannot replay',
    (t) async {
      final h = StorageDownloadHarness();
      await h.mount(t);
      h.initial.store.failWrite = true;
      h.quality(t)(DownloadQuality.large);
      await settleImageWidgets(t);
      final retry = t.widget<AppNotice>(h.key('storage-save-error')).onAction!;
      h.initial.store.failWrite = false;
      await h.initial.manager.setPreferences(
        const DownloadPreferences(wifiOnly: true, maxConcurrent: 4),
      );
      await settleImageWidgets(t);
      retry();
      await settleImageWidgets(t);
      expect(h.initial.store.preferences.quality, DownloadQuality.large);
      expect(h.initial.store.preferences.wifiOnly, isTrue);
      expect(h.initial.store.preferences.maxConcurrent, 4);
      final writes = h.initial.store.writes;
      retry();
      await settleImageWidgets(t);
      expect(h.initial.store.writes, writes);
    },
  );

  testWidgets('narrow large notice reserves scroll space for final action', (
    t,
  ) async {
    final h = StorageDownloadHarness();
    await h.mount(t, large: true);
    h.initial.store.failWrite = true;
    h.quality(t)(DownloadQuality.large);
    await settleImageWidgets(t);
    final last = find.widgetWithText(TextButton, '清除离线快照');
    await t.ensureVisible(last);
    await t.pumpAndSettle();
    expect(
      t.getRect(last).bottom,
      lessThan(t.getRect(h.key('storage-save-error')).top),
    );
    expect(last.hitTestable(), findsOneWidget);
    expect(t.takeException(), isNull);
  });
}

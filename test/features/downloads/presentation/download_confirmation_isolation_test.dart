import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/core/images/image_cache_service_provider.dart';
import 'package:pixivo/features/downloads/application/download_controller.dart';
import 'package:pixivo/features/downloads/domain/download_models.dart';
import 'package:pixivo/features/downloads/presentation/download_management_components.dart';

import '../../../support/download_confirmation_harness.dart';
import '../../../support/download_management_fakes.dart';
import '../../../support/image_loading.dart';
import '../../../support/viewer_fakes.dart';

void main() {
  for (final action in ['delete', 'cleanup', 'export']) {
    testWidgets(
      '$action covered confirmation and captured buttons cannot affect cover',
      (t) async {
        final h = DownloadConfirmationHarness();
        await h.start(t);
        await h.open(t, action);
        final yes = h.confirm(t), no = h.cancel(t);
        await h.cover(t);
        yes();
        no();
        await t.pumpAndSettle();
        expect(find.text('合成覆盖页'), findsOneWidget);
        await h.uncover(t);
        expect(h.key('download-dialog-confirm'), findsNothing);
        expect(h.files.attempts, isEmpty);
        expect(h.media.exported, isEmpty);
        expect(h.cache.clears, 0);
        expect(h.store.jobs, hasLength(2));
      },
    );
    testWidgets('$action background confirmation expires without dispatch', (
      t,
    ) async {
      final h = DownloadConfirmationHarness();
      await h.start(t);
      await h.open(t, action);
      final yes = h.confirm(t);
      t.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      await t.pumpAndSettle();
      t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      yes();
      await t.pumpAndSettle();
      expect(h.key('download-dialog-confirm'), findsNothing);
      expect(h.files.attempts, isEmpty);
      expect(h.media.exported, isEmpty);
    });
    testWidgets('$action controller rebuild expires original confirmation', (
      t,
    ) async {
      final h = DownloadConfirmationHarness();
      await h.start(t);
      await h.open(t, action);
      final yes = h.confirm(t);
      h.container.invalidate(downloadControllerProvider);
      await t.pumpAndSettle();
      yes();
      await t.pumpAndSettle();
      expect(h.key('download-dialog-confirm'), findsNothing);
      expect(h.files.attempts, isEmpty);
      expect(h.media.exported, isEmpty);
    });
  }

  testWidgets(
    'confirmation callback cannot double-pop or replay onto new confirmation',
    (t) async {
      final h = DownloadConfirmationHarness();
      await h.start(t);
      await h.open(t, 'delete');
      final no = h.cancel(t), yes = h.confirm(t);
      no();
      no();
      yes();
      await t.pumpAndSettle();
      expect(find.text('已选 1 项'), findsOneWidget);
      expect(h.files.attempts, isEmpty);
      await h.tap(t, h.key('downloads-delete-selected'));
      no();
      yes();
      await t.pumpAndSettle();
      expect(h.key('download-dialog-confirm'), findsOneWidget);
      await h.accept(t);
      expect(h.store.jobs.keys, ['b']);
    },
  );

  testWidgets('stale selection action cannot export a later selection', (
    t,
  ) async {
    final h = DownloadConfirmationHarness();
    await h.start(t);
    await h.select(t);
    final action = t
        .widget<DownloadEditActions>(find.byType(DownloadEditActions))
        .onExport!;
    await h.tap(t, h.key('download-select-b'));
    action();
    await t.pumpAndSettle();
    expect(h.key('download-export-dialog'), findsNothing);
    expect(find.text('已选 2 项'), findsOneWidget);
    await h.tap(t, h.key('downloads-export-selected'));
    await h.accept(t);
    expect(h.media.exported, hasLength(2));
  });

  testWidgets('captured edit callback stays inert after cover and return', (
    t,
  ) async {
    final h = DownloadConfirmationHarness();
    await h.start(t);
    final edit = h.edit(t);
    await h.cover(t);
    await h.uncover(t);
    edit();
    await t.pumpAndSettle();
    expect(h.key('downloads-edit-actions'), findsNothing);
    await h.select(t);
    expect(find.text('已选 1 项'), findsOneWidget);
  });

  for (final event in ['cover', 'background', 'controller']) {
    testWidgets(
      'late export after $event preserves selection and suppresses result progress',
      (t) async {
        final h = DownloadConfirmationHarness();
        await h.start(t);
        h.media.gate = Completer<void>();
        await h.open(t, 'export');
        await h.accept(t);
        switch (event) {
          case 'cover':
            await h.cover(t);
            await h.uncover(t);
          case 'background':
            t.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
            await t.pump();
            t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
            await t.pump();
          case 'controller':
            h.container.invalidate(downloadControllerProvider);
            await t.pump();
        }
        h.media.gate!.complete();
        await settleImageWidgets(t);
        expect(h.key('downloads-export-result'), findsNothing);
        expect(find.text('已保存到相册'), findsNothing);
        if (event != 'controller') expect(find.text('已选 1 项'), findsOneWidget);
        expect(h.store.jobs, hasLength(2));
      },
    );
  }

  testWidgets('late failed export leaves covering route untouched', (t) async {
    final h = DownloadConfirmationHarness();
    await h.start(t);
    h.media.gate = Completer<void>();
    h.media.failures.add('a');
    await h.open(t, 'export');
    await h.accept(t);
    await h.cover(t);
    h.media.gate!.complete();
    await t.pumpAndSettle();
    expect(find.text('合成覆盖页'), findsOneWidget);
    expect(h.key('downloads-export-result'), findsNothing);
    await h.uncover(t);
    expect(h.key('downloads-export-result'), findsNothing);
  });

  testWidgets(
    'album permission denial keeps the offline copy and selection for retry',
    (t) async {
      final h = DownloadConfirmationHarness();
      await h.start(t);
      final original = h.store.jobs['a']!.pages.single.relativePath;
      h.media.failures.add('a');
      await h.open(t, 'export');
      await h.accept(t);
      expect(h.media.exported, isEmpty);
      expect(find.text('已选 1 项'), findsOneWidget);
      expect(find.textContaining('部分图片未保存'), findsNothing);
      expect(find.textContaining('允许添加照片'), findsOneWidget);
      expect(h.store.jobs['a']!.pages.single.relativePath, original);
      expect(h.files.deleted, isEmpty);
      h.media.failures.clear();
      await h.tap(t, h.key('downloads-export-selected'));
      expect(h.media.exported, isEmpty);
      await h.accept(t);
      expect(h.media.exported.single.path, endsWith('/$original'));
      expect(find.text('已保存到相册'), findsOneWidget);
      expect(h.key('downloads-edit-actions'), findsNothing);
      expect(h.transport.started, isEmpty);
      expect(h.store.jobs['a']!.isCompleted, isTrue);
    },
  );

  testWidgets(
    'partial export result stays inline and clears on selection or cover',
    (t) async {
      final h = DownloadConfirmationHarness();
      await h.start(t);
      await h.select(t);
      await h.tap(t, h.key('download-select-b'));
      h.media.failures.add('b');
      await h.tap(t, h.key('downloads-export-selected'));
      await h.accept(t);
      expect(h.key('downloads-export-result'), findsOneWidget);
      expect(find.textContaining('部分图片未保存'), findsOneWidget);
      expect(find.text('已选 1 项'), findsOneWidget);
      expect(find.byType(SnackBar), findsNothing);
      h.media.failures.clear();
      await h.tap(t, h.key('downloads-export-selected'));
      await h.accept(t);
      expect(
        h.media.exported.where((uri) => uri.path.contains('/a/')),
        hasLength(1),
      );
      expect(h.key('downloads-export-result'), findsOneWidget);
      await h.cover(t);
      await h.uncover(t);
      expect(h.key('downloads-export-result'), findsNothing);
    },
  );

  testWidgets(
    'export confirmation rechecks completed eligibility before dispatch',
    (t) async {
      final h = DownloadConfirmationHarness();
      await h.start(t);
      await h.open(t, 'export');
      final job = h.manager.state.jobs.firstWhere((j) => j.id == 'a');
      h.files.missingPaths.add(job.pages.single.relativePath!);
      await h.manager.refresh();
      await t.pumpAndSettle();
      await h.accept(t);
      expect(h.media.exported, isEmpty);
      expect(h.key('downloads-export-result'), findsNothing);
    },
  );

  testWidgets(
    'late delete after cover skips cache and does not restore old editing',
    (t) async {
      final h = DownloadConfirmationHarness();
      await h.start(
        t,
        jobs: [managementJob('failed', DownloadPageStatus.failed)],
      );
      h.files.deleteGate = Completer<void>();
      await h.tap(t, find.text('清理'));
      await h.tap(t, h.key('cleanup-images'));
      await h.tap(t, h.key('cleanup-confirm'));
      await h.accept(t);
      await h.cover(t);
      h.files.deleteGate!.complete();
      await t.pumpAndSettle();
      expect(find.text('合成覆盖页'), findsOneWidget);
      expect(h.cache.clears, 0);
      await h.uncover(t);
      expect(h.key('downloads-retry-delete'), findsNothing);
    },
  );

  testWidgets('old completion cannot release replacement export or its modal', (
    t,
  ) async {
    final h = DownloadConfirmationHarness();
    await h.start(t);
    h.media.gate = Completer<void>();
    await h.open(t, 'export');
    await h.accept(t);
    final next = await h.replace(t);
    await h.open(t, 'delete');
    h.media.gate!.complete();
    await t.pumpAndSettle();
    expect(h.key('download-delete-dialog'), findsOneWidget);
    expect(h.key('downloads-export-result'), findsNothing);
    await h.accept(t);
    expect(next.files.attempts, hasLength(1));
    expect(h.files.attempts, isEmpty);
  });

  testWidgets('late account completion cannot affect new selection', (t) async {
    final h = DownloadConfirmationHarness();
    await h.start(t);
    h.media.gate = Completer<void>();
    await h.open(t, 'export');
    await h.accept(t);
    h.container.read(viewerScopeProvider.notifier).change();
    await t.pump();
    h.media.gate!.complete();
    await settleImageWidgets(t);
    expect(h.key('downloads-export-result'), findsNothing);
    expect(h.key('downloads-edit-actions'), findsNothing);
  });

  testWidgets('cache action replacement expires confirmation before dispatch', (
    t,
  ) async {
    final h = DownloadConfirmationHarness();
    await h.start(t, jobs: []);
    await h.tap(t, find.text('清理'));
    await h.tap(t, h.key('cleanup-images'));
    await h.tap(t, h.key('cleanup-confirm'));
    final yes = h.confirm(t);
    h.container.invalidate(clearImageCacheProvider);
    await t.pumpAndSettle();
    yes();
    await t.pumpAndSettle();
    expect(h.cache.clears, 0);
    expect(h.key('download-dialog-confirm'), findsNothing);
  });

  testWidgets(
    'external cache replacement during action leaves new service untouched',
    (t) async {
      final h = DownloadConfirmationHarness();
      await h.start(t, jobs: []);
      final old = h.cache;
      old.clearGate = Completer<void>();
      await h.tap(t, find.text('清理'));
      await h.tap(t, h.key('cleanup-images'));
      await h.tap(t, h.key('cleanup-confirm'));
      await h.accept(t);
      h.cache = ManagementCache();
      h.container.invalidate(imageCacheServiceProvider);
      await t.pump();
      old.clearGate!.complete();
      await settleImageWidgets(t);
      expect(h.cache.clears, 0);
      final retry = t.widget<DownloadTextAction>(
        h.key('downloads-retry-cache'),
      );
      expect(retry.onPressed, isNull);
    },
  );

  testWidgets(
    'normal cache reset failure remains retryable without repeated deletion',
    (t) async {
      final h = DownloadConfirmationHarness();
      await h.start(
        t,
        jobs: [managementJob('failed', DownloadPageStatus.failed)],
      );
      h.cache.failClear = true;
      await h.tap(t, find.text('清理'));
      await h.tap(t, h.key('cleanup-images'));
      await h.tap(t, h.key('cleanup-confirm'));
      await h.accept(t);
      expect(h.cache.clears, 1);
      expect(h.files.attempts, hasLength(1));
      h.cache.failClear = false;
      await h.tap(t, h.key('downloads-retry-cache'));
      await h.accept(t);
      expect(h.cache.clears, 2);
      expect(h.files.attempts, hasLength(1));
    },
  );

  testWidgets(
    'system back during pending export does not restore editing on completion',
    (t) async {
      final h = DownloadConfirmationHarness();
      await h.start(t);
      h.media.gate = Completer<void>();
      await h.open(t, 'export');
      await h.accept(t);
      await t.binding.handlePopRoute();
      await t.pump();
      h.media.gate!.complete();
      await settleImageWidgets(t);
      expect(h.key('downloads-edit-actions'), findsNothing);
      expect(h.key('downloads-export-result'), findsNothing);
    },
  );
}

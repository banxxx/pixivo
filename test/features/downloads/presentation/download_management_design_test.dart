import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/core/images/image_cache_service_provider.dart';
import 'package:pixivo/features/downloads/application/download_controller.dart';
import 'package:pixivo/features/downloads/domain/download_models.dart';
import 'package:pixivo/features/downloads/presentation/download_cleanup_sheet.dart';
import 'package:pixivo/features/downloads/presentation/download_settings_page.dart';
import 'package:pixivo/shared/widgets/app_segmented_control.dart';

import '../../../support/download_management_fakes.dart';
import '../../../support/image_loading.dart';
import '../../../support/viewer_fakes.dart';

Finder key(String value) => find.byKey(ValueKey(value));

Future<void> reveal(WidgetTester tester, Finder target) async {
  for (var i = 0; i < 8 && target.evaluate().isNotEmpty; i++) {
    if (tester.getRect(target).bottom <= tester.view.physicalSize.height) {
      return;
    }
    await tester.drag(
      find.byType(CustomScrollView).last,
      const Offset(0, -120),
    );
    await tester.pumpAndSettle();
  }
}

Future<void> tap(WidgetTester t, String value) async {
  await t.ensureVisible(key(value));
  await t.tap(key(value));
  await settleImageWidgets(t);
}

Future<ManagementFixture> mount(
  WidgetTester t,
  List<DownloadJob> jobs, {
  void Function(ManagementFixture)? configure,
  String route = '/downloads',
  bool large = false,
}) async {
  t.view.physicalSize = large ? const Size(320, 640) : const Size(390, 844);
  t.view.devicePixelRatio = 1;
  t.platformDispatcher.textScaleFactorTestValue = large ? 2 : 1;
  addTearDown(t.view.reset);
  addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
  final f = ManagementFixture()..seed(jobs);
  configure?.call(f);
  await f.mount(t, route: route, dark: large);
  addTearDown(() => f.dispose(t));
  return f;
}

Future<void> select(WidgetTester t, String id) async {
  await tap(t, 'downloads-edit');
  await tap(t, 'download-select-$id');
}

void main() {
  testWidgets('active default includes paused and counts each actual tab', (
    t,
  ) async {
    await mount(t, [
      managementJob('paused', DownloadPageStatus.paused),
      managementJob('done', DownloadPageStatus.completed),
      managementJob('failed', DownloadPageStatus.failed),
    ]);
    expect(find.text('合成作品 paused'), findsOneWidget);
    expect(find.text('合成作品 done'), findsNothing);
    await tap(t, 'downloads-tab-completed');
    expect(find.text('合成作品 done'), findsOneWidget);
    expect(
      find.descendant(
        of: key('downloads-tab-completed'),
        matching: find.text('1'),
      ),
      findsOneWidget,
    );
  });

  testWidgets(
    'completed default groups actual dates and opens existing files route',
    (t) async {
      final f = await mount(t, [
        managementJob('done', DownloadPageStatus.completed),
        managementJob('earlier', DownloadPageStatus.completed, earlier: true),
      ]);
      expect(find.text('今天'), findsOneWidget);
      expect(find.text('更早'), findsOneWidget);
      await tap(t, 'download-open-done');
      expect(find.text('synthetic offline done'), findsOneWidget);
      expect(f.transport.started, isEmpty);
    },
  );

  testWidgets('failed storage measurement stays unknown rather than zero', (
    t,
  ) async {
    await mount(t, [], configure: (f) => f.files.failUsage = true);
    expect(find.text('下载占用 —'), findsOneWidget);
    expect(find.text('下载占用 0 B'), findsNothing);
    expect(find.text('本机可用空间暂不可用'), findsOneWidget);
  });

  testWidgets('unknown transfer total does not invent speed or ETA', (t) async {
    await mount(t, [
      managementJob('unknown', DownloadPageStatus.downloading, known: false),
    ]);
    expect(find.textContaining('/s'), findsNothing);
    expect(find.textContaining('约 5 秒'), findsNothing);
    expect(
      find.descendant(
        of: key('download-row-unknown'),
        matching: find.text('1.5 MB'),
      ),
      findsOneWidget,
    );
  });

  testWidgets('pause resume cancel remain wired to the matching job', (
    t,
  ) async {
    final f = await mount(t, [
      managementJob('active', DownloadPageStatus.downloading),
    ]);
    await tap(t, 'download-pause-active');
    expect(f.transport.pauses, hasLength(3));
    await tap(t, 'download-resume-active');
    expect(f.transport.resumes, hasLength(3));
    await tap(t, 'download-cancel-active');
    expect(
      f.manager.state.jobs.single.pages.every(
        (p) => p.status == DownloadPageStatus.canceled,
      ),
      isTrue,
    );
  });

  testWidgets('pause all excludes GIF and completed pages', (t) async {
    final f = await mount(t, [
      managementJob('active', DownloadPageStatus.downloading, complete: 1),
      managementJob(
        'gif',
        DownloadPageStatus.downloading,
        kind: DownloadKind.animationGif,
      ),
    ]);
    await tap(t, 'downloads-all');
    expect(f.transport.pauses, ['active-page-1', 'active-page-2']);
    expect(
      f.manager.state.jobs.firstWhere((j) => j.id == 'gif').hasActivePages,
      isTrue,
    );
  });

  testWidgets('retry only failed pages and cap inline chips', (t) async {
    final f = await mount(t, [
      managementJob('failed', DownloadPageStatus.failed, pages: 8, complete: 1),
    ]);
    await tap(t, 'downloads-tab-failed');
    expect(key('download-failure-failed-1'), findsOneWidget);
    expect(key('download-failure-failed-4'), findsNothing);
    expect(find.text('还有 4 页'), findsOneWidget);
    await tap(t, 'download-retry-failed');
    expect(f.transport.started, hasLength(7));
    expect(
      f.transport.started.any((r) => r.url.path.endsWith('/0.png')),
      isFalse,
    );
    expect(
      f.manager.state.jobs.single.pages.first.status,
      DownloadPageStatus.completed,
    );
  });

  testWidgets(
    'inline failure details expand and reset on account scope change',
    (t) async {
      final f = await mount(t, [
        managementJob('failed', DownloadPageStatus.failed, pages: 9),
      ]);
      await tap(t, 'downloads-tab-failed');
      await tap(t, 'download-failures-failed');
      expect(key('download-failure-detail-failed-0'), findsOneWidget);
      expect(key('download-failure-detail-failed-1'), findsOneWidget);
      expect(key('download-failure-detail-failed-2'), findsOneWidget);
      expect(key('download-failure-detail-failed-3'), findsNothing);
      await reveal(t, key('download-failure-more-failed'));
      await tap(t, 'download-failure-more-failed');
      expect(key('download-failure-detail-failed-8'), findsOneWidget);
      f.container.read(viewerScopeProvider.notifier).change();
      await t.pumpAndSettle();
      expect(key('download-failure-detail-failed-8'), findsNothing);
      expect(key('download-failure-detail-card-failed'), findsNothing);
      expect(key('download-failures-failed'), findsNothing);
    },
  );

  testWidgets('selection retains row position and tab switch exits edit', (
    t,
  ) async {
    await mount(t, [managementJob('done', DownloadPageStatus.completed)]);
    final before = t.getTopLeft(key('download-row-done'));
    await select(t, 'done');
    expect(t.getTopLeft(key('download-row-done')), before);
    expect(find.text('已选 1 项'), findsOneWidget);
    await tap(t, 'downloads-tab-failed');
    expect(key('downloads-delete-selected'), findsNothing);
  });

  testWidgets('system back exits edit before leaving the page', (t) async {
    await mount(t, [managementJob('done', DownloadPageStatus.completed)]);
    await select(t, 'done');
    await t.binding.handlePopRoute();
    await t.pumpAndSettle();
    expect(key('downloads-delete-selected'), findsNothing);
    expect(find.text('下载管理'), findsOneWidget);
  });

  testWidgets(
    'delete confirmation closes on manager replacement without writes',
    (t) async {
      final f = await mount(t, [
        managementJob('done', DownloadPageStatus.completed),
      ]);
      final other = ManagementFixture()
        ..seed([managementJob('done', DownloadPageStatus.completed)]);
      await other.manager.initialize();
      await select(t, 'done');
      await tap(t, 'downloads-delete-selected');
      expect(find.text('确认删除'), findsOneWidget);
      f.currentManager = other.manager;
      f.container.invalidate(downloadManagerProvider);
      await t.pumpAndSettle();
      expect(find.text('确认删除'), findsNothing);
      expect(f.files.attempts, isEmpty);
      expect(other.files.attempts, isEmpty);
      f.currentManager = f.manager;
      f.container.invalidate(downloadManagerProvider);
      await t.pumpAndSettle();
      f.extraManagers.add(other.manager);
    },
  );

  testWidgets('partial delete retries only remaining failures', (t) async {
    final f = await mount(t, [
      managementJob('a', DownloadPageStatus.completed),
      managementJob('b', DownloadPageStatus.completed),
    ], configure: (f) => f.files.failures.add('b'));
    await tap(t, 'downloads-edit');
    await t.tap(find.text('全选'));
    await t.pump();
    await tap(t, 'downloads-delete-selected');
    await t.tap(find.text('确认删除'));
    await settleImageWidgets(t);
    expect(f.store.jobs.keys, ['b']);
    expect(find.text('已选 1 项'), findsOneWidget);
    f.files.failures.clear();
    await tap(t, 'downloads-retry-delete');
    await t.tap(find.text('确认删除'));
    await settleImageWidgets(t);
    expect(f.files.attempts.where((p) => p.endsWith('/a')), hasLength(1));
    expect(f.store.jobs, isEmpty);
  });

  testWidgets(
    'failed intent persistence keeps completed selection in completed tab',
    (t) async {
      final f = await mount(t, [
        managementJob('done', DownloadPageStatus.completed),
      ], configure: (f) => f.store.failJobWrites.add('done'));
      await select(t, 'done');
      await tap(t, 'downloads-delete-selected');
      await t.tap(find.text('确认删除'));
      await settleImageWidgets(t);
      expect(f.manager.state.jobs.single.isCompleted, isTrue);
      expect(key('download-select-done'), findsOneWidget);
      expect(find.text('已选 1 项'), findsOneWidget);
      expect(f.files.attempts, isEmpty);
    },
  );

  testWidgets('export is explicit and keeps only failed jobs selected', (
    t,
  ) async {
    final f = await mount(t, [
      managementJob('a', DownloadPageStatus.completed),
      managementJob('b', DownloadPageStatus.completed),
    ], configure: (f) => f.media.failures.add('b'));
    await tap(t, 'downloads-edit');
    await t.tap(find.text('全选'));
    await t.pump();
    await tap(t, 'downloads-export-selected');
    expect(f.media.exported, isEmpty);
    await t.tap(find.text('开始保存'));
    await settleImageWidgets(t);
    expect(f.media.exported, hasLength(3));
    expect(find.text('已选 1 项'), findsOneWidget);
    expect(f.transport.started, isEmpty);
    expect(f.store.jobs, hasLength(2));
  });

  testWidgets('late export does not affect replacement selection or feedback', (
    t,
  ) async {
    final f = await mount(t, [
      managementJob('a', DownloadPageStatus.completed),
    ]);
    f.media.gate = Completer<void>();
    await select(t, 'a');
    await tap(t, 'downloads-export-selected');
    await t.tap(find.text('开始保存'));
    await t.pump();
    f.container.read(viewerScopeProvider.notifier).change();
    await t.pump();
    f.media.gate!.complete();
    await settleImageWidgets(t);
    expect(key('downloads-delete-selected'), findsNothing);
    expect(find.text('已保存到相册'), findsNothing);
  });

  testWidgets('cleanup defaults retain completed jobs and cache', (t) async {
    final f = await mount(t, [
      managementJob('done', DownloadPageStatus.completed),
      managementJob('paused', DownloadPageStatus.paused),
    ]);
    await t.tap(find.text('清理'));
    await settleImageWidgets(t);
    expect(t.widget<CheckboxListTile>(key('cleanup-completed')).value, isFalse);
    expect(t.widget<CheckboxListTile>(key('cleanup-images')).value, isFalse);
    await tap(t, 'cleanup-confirm');
    expect(f.files.attempts, isEmpty);
    await t.tap(find.text('确认删除'));
    await settleImageWidgets(t);
    expect(f.store.jobs.keys, ['done']);
    expect(f.cache.clears, 0);
  });

  testWidgets(
    'cleanup rechecks paused jobs resumed while confirmation is open',
    (t) async {
      final f = await mount(t, [
        managementJob('paused', DownloadPageStatus.paused),
      ]);
      await t.tap(find.text('清理'));
      await settleImageWidgets(t);
      await tap(t, 'cleanup-confirm');
      await f.manager.resume('paused');
      await t.pump();
      await t.tap(find.text('确认删除'));
      await settleImageWidgets(t);
      expect(f.files.attempts, isEmpty);
      expect(f.store.jobs, hasLength(1));
    },
  );

  testWidgets('cache failure retry does not repeat successful job deletion', (
    t,
  ) async {
    final f = await mount(t, [
      managementJob('failed', DownloadPageStatus.failed),
    ], configure: (f) => f.cache.failClear = true);
    await t.tap(find.text('清理'));
    await settleImageWidgets(t);
    await tap(t, 'cleanup-images');
    await tap(t, 'cleanup-confirm');
    await t.tap(find.text('确认清理'));
    await settleImageWidgets(t);
    expect(f.files.attempts, hasLength(1));
    expect(f.cache.clears, 1);
    f.cache.failClear = false;
    await tap(t, 'downloads-retry-cache');
    await t.tap(find.text('确认清理'));
    await settleImageWidgets(t);
    expect(f.files.attempts, hasLength(1));
    expect(f.cache.clears, 2);
  });

  testWidgets('cache adapter replacement closes stale cleanup sheet', (
    t,
  ) async {
    final f = await mount(t, []);
    await t.tap(find.text('清理'));
    await settleImageWidgets(t);
    final previous = f.cache;
    f.cache = ManagementCache();
    f.container.invalidate(imageCacheServiceProvider);
    await t.pumpAndSettle();
    expect(find.byType(DownloadCleanupSheet), findsNothing);
    expect(previous.clears, 0);
    expect(f.cache.clears, 0);
  });

  testWidgets('settings preserve medium and update one field', (t) async {
    final f = await mount(
      t,
      [],
      configure: (f) => f.store.preferences = const DownloadPreferences(
        quality: DownloadQuality.medium,
      ),
    );
    await t.tap(find.byTooltip('下载设置'));
    await settleImageWidgets(t);
    expect(
      t
          .widget<AppSegmentedControl<DownloadQuality>>(
            key('downloads-quality'),
          )
          .value,
      DownloadQuality.medium,
    );
    await tap(t, 'downloads-wifi-only');
    await t.tap(
      find.descendant(
        of: key('downloads-concurrent'),
        matching: find.text('4'),
      ),
    );
    await settleImageWidgets(t);
    expect(f.manager.state.preferences.wifiOnly, isTrue);
    expect(f.manager.state.preferences.maxConcurrent, 4);
    expect(f.manager.state.preferences.quality, DownloadQuality.medium);
  });

  testWidgets(
    'failed setting retries only its field against latest preferences',
    (t) async {
      final f = await mount(t, [], configure: (f) => f.store.failWrite = true);
      await t.tap(find.byTooltip('下载设置'));
      await settleImageWidgets(t);
      await tap(t, 'downloads-wifi-only');
      expect(f.manager.state.preferences.wifiOnly, isFalse);
      f.store.failWrite = false;
      await f.manager.setPreferences(
        f.manager.state.preferences.copyWith(quality: DownloadQuality.medium),
      );
      await settleImageWidgets(t);
      await tap(t, 'downloads-settings-retry');
      expect(f.manager.state.preferences.wifiOnly, isTrue);
      expect(f.manager.state.preferences.quality, DownloadQuality.medium);
    },
  );

  testWidgets('settings modal closes on account generation change', (t) async {
    final f = await mount(t, []);
    await t.tap(find.byTooltip('下载设置'));
    await settleImageWidgets(t);
    f.container.read(viewerScopeProvider.notifier).change();
    await t.pumpAndSettle();
    expect(find.byType(DownloadSettingsContent), findsNothing);
  });

  testWidgets('GIF failure navigates to exporter and never retries HTTP', (
    t,
  ) async {
    final f = await mount(t, [
      managementJob(
        'gif',
        DownloadPageStatus.failed,
        kind: DownloadKind.animationGif,
      ),
    ]);
    await tap(t, 'downloads-tab-failed');
    await tap(t, 'download-retry-gif');
    expect(find.text('synthetic GIF'), findsOneWidget);
    expect(f.transport.started, isEmpty);
  });

  testWidgets(
    'large dark settings can reach all qualities and private directory',
    (t) async {
      await mount(t, [], route: '/settings/downloads', large: true);
      await t.scrollUntilVisible(
        find.text('应用私有目录'),
        180,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('应用私有目录'), findsOneWidget);
      expect(t.takeException(), isNull);
    },
  );

  testWidgets(
    'large failed list and cleanup remain scrollable without overflow',
    (t) async {
      await mount(t, [
        managementJob('failed', DownloadPageStatus.failed, pages: 8),
      ], large: true);
      await tap(t, 'downloads-tab-failed');
      await tap(t, 'downloads-edit');
      expect(t.takeException(), isNull);
      await t.tap(find.text('取消'));
      await settleImageWidgets(t);
      await t.drag(find.byType(CustomScrollView), const Offset(0, 1000));
      await settleImageWidgets(t);
      await t.tap(find.text('清理'));
      await settleImageWidgets(t);
      await tap(t, 'cleanup-images');
      await tap(t, 'cleanup-confirm');
      expect(find.text('确认清理'), findsOneWidget);
      expect(t.takeException(), isNull);
    },
  );
}

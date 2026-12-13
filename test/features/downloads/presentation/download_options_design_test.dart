import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/features/downloads/application/download_controller.dart';
import 'package:pixivo/features/downloads/domain/download_models.dart';
import 'package:pixivo/features/downloads/presentation/download_options_sheet.dart';

import '../../../support/download_management_fakes.dart';
import '../../../support/download_options_fakes.dart';
import '../../../support/image_loading.dart';
import '../../../support/viewer_fakes.dart';

void main() {
  testWidgets('empty downloads offers discover without creating jobs', (
    t,
  ) async {
    final f = await mountDownloadOptionsBatch(t);
    expect(find.text('还没有下载任务'), findsOneWidget);
    expect(downloadKey('downloads-summary'), findsNothing);
    await downloadTap(t, 'downloads-empty-discover');
    expect(find.text('synthetic discover'), findsOneWidget);
    expect(f.store.jobs, isEmpty);
  });
  testWidgets('empty downloads settings remains available', (t) async {
    await mountDownloadOptionsBatch(t);
    await downloadTap(t, 'downloads-empty-settings');
    expect(downloadKey('downloads-settings-sheet'), findsOneWidget);
  });
  testWidgets('empty tab in nonempty account does not claim no tasks', (
    t,
  ) async {
    await mountDownloadOptionsBatch(
      t,
      jobs: [managementJob('done', DownloadPageStatus.completed)],
    );
    await downloadTap(t, 'downloads-tab-failed');
    expect(find.text('没有失败的下载'), findsOneWidget);
    expect(find.text('还没有下载任务'), findsNothing);
  });
  testWidgets(
    'export disclosure uses actual selection and cancel does not copy',
    (t) async {
      final f = await mountDownloadOptionsBatch(
        t,
        jobs: [managementJob('done', DownloadPageStatus.completed)],
      );
      await downloadTap(t, 'downloads-edit');
      await downloadTap(t, 'download-select-done');
      await downloadTap(t, 'downloads-export-selected');
      expect(find.text('1 项任务 · 已知 3.0 MB'), findsOneWidget);
      expect(find.textContaining('不会读取、修改或删除'), findsOneWidget);
      await t.tap(
        find.descendant(
          of: downloadKey('download-export-dialog'),
          matching: find.text('取消'),
        ),
      );
      await settleImageWidgets(t);
      expect(f.media.exported, isEmpty);
      expect(downloadKey('downloads-export-selected'), findsOneWidget);
    },
  );
  testWidgets('delete disclosure cancel preserves files and selection', (
    t,
  ) async {
    final f = await mountDownloadOptionsBatch(
      t,
      jobs: [managementJob('done', DownloadPageStatus.completed)],
    );
    await downloadTap(t, 'downloads-edit');
    await downloadTap(t, 'download-select-done');
    await downloadTap(t, 'downloads-delete-selected');
    expect(find.textContaining('不取消 Pixiv 收藏'), findsOneWidget);
    await t.tap(
      find.descendant(
        of: downloadKey('download-delete-dialog'),
        matching: find.text('取消'),
      ),
    );
    await settleImageWidgets(t);
    expect(f.files.attempts, isEmpty);
    expect(f.manager.state.jobs, hasLength(1));
  });
  testWidgets('missing preflight cancel never deletes files or record', (
    t,
  ) async {
    final job = managementJob('gone', DownloadPageStatus.completed, pages: 1);
    final f = await mountDownloadOptionsBatch(t, jobs: [job]);
    f.files.missingPaths.add(job.pages.single.relativePath!);
    await downloadTap(t, 'download-open-gone');
    expect(downloadKey('download-missing-dialog'), findsOneWidget);
    await t.tap(
      find.descendant(
        of: downloadKey('download-missing-dialog'),
        matching: find.text('取消'),
      ),
    );
    await settleImageWidgets(t);
    expect(f.files.attempts, isEmpty);
    expect(f.store.jobs, contains('gone'));
    expect(f.transport.started, isEmpty);
  });
  testWidgets(
    'remove missing record makes no file deletion or transfer calls',
    (t) async {
      final job = managementJob('gone', DownloadPageStatus.completed, pages: 1);
      final f = await mountDownloadOptionsBatch(t, jobs: [job]);
      f.files.missingPaths.add(job.pages.single.relativePath!);
      await downloadTap(t, 'download-open-gone');
      final inspections = f.files.inspected.length,
          opens = f.files.opened.length;
      await downloadTap(t, 'download-missing-remove');
      expect(f.manager.state.jobs, isEmpty);
      expect(f.store.jobs, isEmpty);
      expect(f.files.attempts, isEmpty);
      expect(f.files.deleted, isEmpty);
      expect(f.files.inspected.length, inspections);
      expect(f.files.opened.length, opens);
      expect(f.transport.started, isEmpty);
      expect(f.transport.cancels, isEmpty);
    },
  );
  testWidgets('missing record storage failure remains retryable', (t) async {
    final job = managementJob('gone', DownloadPageStatus.completed, pages: 1);
    final f = await mountDownloadOptionsBatch(t, jobs: [job]);
    f.files.missingPaths.add(job.pages.single.relativePath!);
    f.store.failRecordDeletes.add('gone');
    await downloadTap(t, 'download-open-gone');
    await downloadTap(t, 'download-missing-remove');
    expect(f.store.jobs, contains('gone'));
    f.store.failRecordDeletes.clear();
    await downloadTap(t, 'downloads-tab-failed');
    await downloadTap(t, 'download-missing-gone');
    await downloadTap(t, 'download-missing-remove');
    expect(f.store.jobs, isEmpty);
    expect(f.files.attempts, isEmpty);
  });
  testWidgets(
    'partial missing retains available pages and refuses record only removal',
    (t) async {
      final job = managementJob('partial', DownloadPageStatus.completed);
      final f = await mountDownloadOptionsBatch(t, jobs: [job]);
      f.files.missingPaths.add(job.pages.first.relativePath!);
      await downloadTap(t, 'download-open-partial');
      expect(downloadKey('download-missing-remove'), findsNothing);
      expect(find.textContaining('仍有 2 页'), findsOneWidget);
      await downloadTap(t, 'download-missing-available');
      expect(find.text('synthetic offline partial'), findsOneWidget);
      expect(f.transport.started, isEmpty);
    },
  );
  testWidgets('missing retry downloads only absent pages', (t) async {
    final job = managementJob('partial', DownloadPageStatus.completed);
    final f = await mountDownloadOptionsBatch(t, jobs: [job]);
    f.files.missingPaths.add(job.pages.first.relativePath!);
    await downloadTap(t, 'download-open-partial');
    await downloadTap(t, 'download-missing-retry');
    expect(f.transport.started, hasLength(1));
    expect(f.manager.state.jobs.single.completedPages, 2);
    expect(f.files.attempts, isEmpty);
  });
  testWidgets('record only removal refuses a task already resumed', (t) async {
    final f = await mountDownloadOptionsBatch(
      t,
      jobs: [managementJob('gone', DownloadPageStatus.missing, pages: 1)],
    );
    await f.manager.retry('gone');
    expect(await f.manager.removeMissingRecord('gone'), isFalse);
    expect(f.store.jobs, contains('gone'));
    expect(f.files.attempts, isEmpty);
  });
  testWidgets('record only removal refuses completed files', (t) async {
    final f = await mountDownloadOptionsBatch(
      t,
      jobs: [managementJob('done', DownloadPageStatus.completed)],
    );
    expect(await f.manager.removeMissingRecord('done'), isFalse);
    expect(f.store.jobs, contains('done'));
    expect(f.files.attempts, isEmpty);
  });
  testWidgets('missing confirmation disappears on account generation change', (
    t,
  ) async {
    final job = managementJob('gone', DownloadPageStatus.completed, pages: 1);
    final f = await mountDownloadOptionsBatch(t, jobs: [job]);
    f.files.missingPaths.add(job.pages.single.relativePath!);
    await downloadTap(t, 'download-open-gone');
    f.container.read(viewerScopeProvider.notifier).change();
    await settleImageWidgets(t);
    expect(downloadKey('download-missing-dialog'), findsNothing);
    expect(f.store.jobs, contains('gone'));
    expect(f.files.attempts, isEmpty);
  });
  testWidgets('late file preflight cannot navigate replacement account', (
    t,
  ) async {
    final f = await mountDownloadOptionsBatch(
      t,
      jobs: [managementJob('done', DownloadPageStatus.completed)],
    );
    final gate = Completer<void>();
    f.files.openGate = gate;
    await t.tap(downloadKey('download-open-done'));
    await t.pump();
    f.container.read(viewerScopeProvider.notifier).change();
    await t.pump();
    gate.complete();
    await settleImageWidgets(t);
    expect(find.text('synthetic offline done'), findsNothing);
    expect(downloadKey('download-missing-dialog'), findsNothing);
  });
  testWidgets('missing GIF routes to exporter without HTTP retry', (t) async {
    final job = managementJob(
      'gif',
      DownloadPageStatus.completed,
      pages: 1,
      kind: DownloadKind.animationGif,
    );
    final f = await mountDownloadOptionsBatch(t, jobs: [job]);
    f.files.missingPaths.add(job.pages.single.relativePath!);
    await downloadTap(t, 'download-open-gif');
    await downloadTap(t, 'download-missing-retry');
    expect(find.text('synthetic GIF'), findsOneWidget);
    expect(f.transport.started, isEmpty);
  });
  testWidgets('options preview keeps unknown size and cancel writes nothing', (
    t,
  ) async {
    final f = await mountDownloadOptionsBatch(t, detail: optionsDetail());
    await downloadTap(t, 'options-direct');
    expect(find.text('下载作品'), findsOneWidget);
    expect(find.textContaining('768 × 1376 · 5 页 · 大小下载后确定'), findsOneWidget);
    await downloadTap(t, 'download-options-cancel');
    expect(f.manager.state.jobs, isEmpty);
    expect(f.transport.started, isEmpty);
  });
  testWidgets('options selection preserves current page and WebP result', (
    t,
  ) async {
    DownloadOptions? selected;
    await mountDownloadOptionsBatch(
      t,
      detail: optionsDetail(),
      currentPage: 3,
      result: (v) => selected = v,
    );
    await downloadTap(t, 'options-direct');
    await t.tap(find.widgetWithText(ChoiceChip, '当前页'));
    await t.tap(find.widgetWithText(ChoiceChip, 'WebP'));
    await t.pump();
    await downloadTap(t, 'download-confirm');
    expect(selected?.fromPage, 3);
    expect(selected?.toPage, 3);
    expect(selected?.format, DownloadFormat.webp);
  });
  testWidgets('single page hides custom controls but preserves PNG selection', (
    t,
  ) async {
    DownloadOptions? selected;
    await mountDownloadOptionsBatch(
      t,
      detail: optionsDetail(count: 1),
      result: (v) => selected = v,
    );
    await downloadTap(t, 'options-direct');
    expect(find.text('自定义'), findsNothing);
    await t.tap(find.widgetWithText(ChoiceChip, 'PNG'));
    await t.pump();
    await downloadTap(t, 'download-confirm');
    expect(selected?.format, DownloadFormat.png);
    expect(selected?.toPage, 0);
  });
  testWidgets('custom invalid range cannot submit and draft survives toggle', (
    t,
  ) async {
    DownloadOptions? selected;
    await mountDownloadOptionsBatch(
      t,
      detail: optionsDetail(count: 240),
      result: (v) => selected = v,
    );
    await downloadTap(t, 'options-direct');
    await t.tap(find.text('自定义'));
    await t.pump();
    await t.enterText(downloadKey('download-from-page'), '240');
    await t.enterText(downloadKey('download-to-page'), '1');
    await t.pump();
    expect(
      t.widget<FilledButton>(downloadKey('download-confirm')).onPressed,
      isNull,
    );
    await t.enterText(downloadKey('download-from-page'), '2');
    await t.enterText(downloadKey('download-to-page'), '10');
    t.testTextInput.hide();
    await t.pump();
    await t.ensureVisible(find.text('全部'));
    await t.tap(find.text('全部'));
    await t.pump();
    await t.tap(find.text('自定义'));
    await t.pump();
    expect(
      t.widget<TextField>(downloadKey('download-from-page')).controller!.text,
      '2',
    );
    await downloadTap(t, 'download-confirm');
    expect(selected?.fromPage, 1);
    expect(selected?.toPage, 9);
  });
  testWidgets('options closes on manager replacement without enqueue', (
    t,
  ) async {
    final f = await mountDownloadOptionsBatch(t, detail: optionsDetail());
    await downloadTap(t, 'options-direct');
    final other = ManagementFixture();
    await other.manager.initialize();
    f.extraManagers.add(other.manager);
    f.currentManager = other.manager;
    f.container.invalidate(downloadManagerProvider);
    await settleImageWidgets(t);
    expect(downloadKey('download-options-sheet'), findsNothing);
    expect(f.manager.state.jobs, isEmpty);
    expect(other.manager.state.jobs, isEmpty);
  });
  testWidgets(
    'save action accepts one options sheet and uses confirmed medium default',
    (t) async {
      final f = await mountDownloadOptionsBatch(
        t,
        detail: optionsDetail(),
        configure: (f) => f.store.preferences = const DownloadPreferences(
          quality: DownloadQuality.medium,
        ),
      );
      await t.longPress(find.byTooltip('保存原图'));
      await settleImageWidgets(t);
      expect(find.byType(DownloadOptionsSheet), findsOneWidget);
      expect(
        t.widget<ChoiceChip>(find.widgetWithText(ChoiceChip, '中图')).selected,
        isTrue,
      );
      await downloadTap(t, 'download-confirm');
      expect(f.manager.state.jobs.single.quality, DownloadQuality.medium);
      expect(f.manager.state.jobs.single.format, DownloadFormat.jpeg);
    },
  );
  testWidgets('large keyboard options reach cancel without overflow', (
    t,
  ) async {
    final f = await mountDownloadOptionsBatch(
      t,
      detail: optionsDetail(count: 240),
      large: true,
    );
    await downloadTap(t, 'options-direct');
    await t.ensureVisible(find.text('自定义'));
    await t.tap(find.text('自定义'));
    await t.pump();
    t.view.viewInsets = const FakeViewPadding(bottom: 220);
    await t.pump();
    await t.ensureVisible(downloadKey('download-from-page'));
    await t.enterText(downloadKey('download-from-page'), '2');
    await downloadTap(t, 'download-options-cancel');
    expect(t.takeException(), isNull);
    expect(f.manager.state.jobs, isEmpty);
  });
  testWidgets('landscape confirmation actions scroll into reach', (t) async {
    final f = await mountDownloadOptionsBatch(
      t,
      jobs: [managementJob('done', DownloadPageStatus.completed)],
      large: true,
      landscape: true,
    );
    await downloadTap(t, 'downloads-edit');
    await downloadTap(t, 'download-select-done');
    await downloadTap(t, 'downloads-delete-selected');
    await downloadTap(t, 'download-dialog-confirm');
    expect(f.store.jobs, isEmpty);
    await t.ensureVisible(downloadKey('downloads-empty-discover'));
    await settleImageWidgets(t);
    expect(
      downloadKey('downloads-empty-discover').hitTestable(),
      findsOneWidget,
    );
    await t.ensureVisible(downloadKey('downloads-empty-settings'));
    await settleImageWidgets(t);
    expect(
      downloadKey('downloads-empty-settings').hitTestable(),
      findsOneWidget,
    );
    expect(t.takeException(), isNull);
  });
}

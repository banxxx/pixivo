import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/features/downloads/application/download_controller.dart';
import 'package:pixivo/features/downloads/domain/download_models.dart';
import 'package:pixivo/features/downloads/presentation/download_confirmation_dialog.dart';
import 'package:pixivo/features/downloads/presentation/download_management_components.dart';
import 'package:pixivo/features/downloads/presentation/downloads_page.dart';

import 'download_management_fakes.dart';
import 'image_loading.dart';

class DownloadConfirmationHarness extends ManagementFixture {
  final boundary = GlobalKey();
  late NavigatorState navigator;
  Finder key(String value) => find.byKey(ValueKey(value));
  Future<void> start(
    WidgetTester t, {
    List<DownloadJob>? jobs,
    bool large = false,
  }) async {
    t.view.devicePixelRatio = 1;
    t.view.physicalSize = large ? const Size(320, 568) : const Size(390, 844);
    t.view.padding = const FakeViewPadding(top: 44, bottom: 34);
    t.view.viewPadding = const FakeViewPadding(top: 44, bottom: 34);
    t.platformDispatcher.textScaleFactorTestValue = large ? 2 : 1;
    seed(
      jobs ??
          [
            managementJob('a', DownloadPageStatus.completed, pages: 1),
            managementJob('b', DownloadPageStatus.completed, pages: 1),
          ],
    );
    await mount(t, dark: large, captureKey: boundary);
    navigator = Navigator.of(t.element(find.byType(DownloadsPage)));
    addTearDown(() async {
      await dispose(t);
      t.view.reset();
      t.platformDispatcher.clearTextScaleFactorTestValue();
      t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    });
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

  Future<void> select(WidgetTester t, {String id = 'a'}) async {
    await tap(t, key('downloads-edit'));
    await tap(t, key('download-select-$id'));
  }

  Future<void> open(WidgetTester t, String action) async {
    if (action == 'cleanup') {
      await tap(t, find.text('清理'));
      await tap(t, key('cleanup-completed'));
      await tap(t, key('cleanup-confirm'));
    } else {
      await select(t);
      await tap(
        t,
        key(
          action == 'delete'
              ? 'downloads-delete-selected'
              : 'downloads-export-selected',
        ),
      );
    }
  }

  VoidCallback confirm(WidgetTester t) =>
      t.widget<DownloadDialogAction>(key('download-dialog-confirm')).onPressed!;
  VoidCallback cancel(WidgetTester t) =>
      t.widget<DownloadDialogAction>(key('download-dialog-cancel')).onPressed!;
  Future<void> accept(WidgetTester t) => tap(t, key('download-dialog-confirm'));
  Future<void> cover(WidgetTester t) async {
    unawaited(
      navigator.push(
        MaterialPageRoute<void>(
          builder: (_) => const Scaffold(body: Text('合成覆盖页')),
        ),
      ),
    );
    await t.pump();
    await t.pump(const Duration(milliseconds: 400));
  }

  Future<void> uncover(WidgetTester t) async {
    navigator.pop();
    await t.pump();
    await t.pump(const Duration(milliseconds: 400));
    if (find.byType(LinearProgressIndicator).evaluate().isEmpty) {
      await settleImageWidgets(t);
    }
  }

  Future<ManagementFixture> replace(WidgetTester t) async {
    final other = ManagementFixture()
      ..seed([managementJob('a', DownloadPageStatus.completed, pages: 1)]);
    await other.manager.initialize();
    extraManagers.add(other.manager);
    currentManager = other.manager;
    container.invalidate(downloadManagerProvider);
    await t.pump();
    await t.pump(const Duration(milliseconds: 100));
    return other;
  }

  VoidCallback edit(WidgetTester t) =>
      t.widget<DownloadTextAction>(key('downloads-edit')).onPressed!;
}

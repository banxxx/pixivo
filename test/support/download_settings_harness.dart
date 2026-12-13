import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/features/downloads/application/download_controller.dart';
import 'package:pixivo/features/downloads/domain/download_models.dart';
import 'package:pixivo/features/downloads/presentation/download_management_components.dart';
import 'package:pixivo/features/downloads/presentation/download_settings_page.dart';
import 'package:pixivo/features/downloads/presentation/downloads_page.dart';
import 'package:pixivo/shared/widgets/app_segmented_control.dart';
import 'package:pixivo/shared/widgets/app_switch.dart';

import 'download_management_fakes.dart';
import 'image_loading.dart';

class DownloadSettingsHarness extends ManagementFixture {
  final boundary = GlobalKey();
  late NavigatorState navigator;
  late bool sheet;
  Finder key(String value) => find.byKey(ValueKey(value));
  Future<void> start(
    WidgetTester t, {
    bool sheet = true,
    bool large = false,
    bool landscape = false,
  }) async {
    this.sheet = sheet;
    t.view.devicePixelRatio = 1;
    t.view.physicalSize = landscape
        ? const Size(844, 390)
        : large
        ? const Size(320, 568)
        : const Size(390, 844);
    t.view.padding = const FakeViewPadding(top: 44, bottom: 34);
    t.view.viewPadding = const FakeViewPadding(top: 44, bottom: 34);
    t.platformDispatcher.textScaleFactorTestValue = large ? 2 : 1;
    seed([managementJob('a', DownloadPageStatus.completed, pages: 1)]);
    await mount(
      t,
      route: sheet ? '/downloads' : '/fixture',
      dark: large,
      captureKey: boundary,
      fixturePage: const Scaffold(body: Text('合成设置来源')),
    );
    await open(t);
    navigator = Navigator.of(t.element(find.byType(DownloadSettingsContent)));
    addTearDown(() async {
      await dispose(t);
      t.view.reset();
      t.platformDispatcher.clearTextScaleFactorTestValue();
      t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    });
  }

  Future<void> open(WidgetTester t) async {
    if (sheet) {
      unawaited(showDownloadSettings(t.element(find.byType(DownloadsPage))));
    } else {
      unawaited(router.push('/settings/downloads'));
    }
    await pump(t);
  }

  Future<void> pump(WidgetTester t) async {
    await t.pump();
    await t.pump(const Duration(milliseconds: 400));
    if (find.byType(LinearProgressIndicator).evaluate().isEmpty) {
      await settleImageWidgets(t);
    }
  }

  Future<void> tap(WidgetTester t, Finder finder) async {
    await t.ensureVisible(finder);
    await t.pump();
    expect(finder.hitTestable(), findsOneWidget);
    await t.tap(finder);
    await pump(t);
  }

  ValueChanged<bool> wifi(WidgetTester t) =>
      t.widget<AppSwitch>(key('downloads-wifi-only')).onChanged!;
  ValueChanged<int> concurrency(WidgetTester t) => t
      .widget<AppSegmentedControl<int>>(key('downloads-concurrent'))
      .onChanged!;
  ValueChanged<DownloadQuality> quality(WidgetTester t) => t
      .widget<AppSegmentedControl<DownloadQuality>>(key('downloads-quality'))
      .onChanged!;
  VoidCallback retry(WidgetTester t) =>
      t.widget<DownloadTextAction>(key('downloads-settings-retry')).onPressed!;
  VoidCallback close(WidgetTester t) => sheet
      ? t.widget<DownloadSheetFrame>(key('downloads-settings-sheet')).onClose!
      : t.widget<BackButton>(find.byType(BackButton)).onPressed!;

  Future<void> cover(WidgetTester t) async {
    unawaited(
      navigator.push(
        MaterialPageRoute<void>(
          builder: (_) => const Scaffold(body: Text('合成设置覆盖页')),
        ),
      ),
    );
    await pump(t);
  }

  Future<void> uncover(WidgetTester t) async {
    navigator.pop();
    await pump(t);
  }

  Future<ManagementFixture> replace(WidgetTester t) async {
    final other = ManagementFixture();
    await other.manager.initialize();
    extraManagers.add(other.manager);
    currentManager = other.manager;
    container.invalidate(downloadManagerProvider);
    await pump(t);
    return other;
  }
}

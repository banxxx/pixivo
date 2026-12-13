import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/features/downloads/application/download_controller.dart';
import 'package:pixivo/features/downloads/domain/download_models.dart';
import 'package:pixivo/features/downloads/presentation/download_confirmation_dialog.dart';
import 'package:pixivo/features/downloads/presentation/downloads_page.dart';

import 'download_management_fakes.dart';
import 'image_loading.dart';

class MissingStore extends ManagementStore {
  Completer<void>? recordGate;
  final removals = <String>[];
  @override
  Future<void> deleteJob(String scope, String id) async {
    removals.add(id);
    await recordGate?.future;
    await super.deleteJob(scope, id);
  }
}

class MissingTransport extends ManagementTransport {
  Completer<void>? startGate;
  @override
  Future<bool> start(TransferRequest request) async {
    final result = await super.start(request);
    await startGate?.future;
    return result;
  }
}

/// Synthetic jobs and in-memory file/store/transport substitutes only.
/// Viewer and GIF destinations are text pages and never dereference file URIs.
class DownloadMissingHarness extends ManagementFixture {
  final _missingStore = MissingStore();
  final _missingTransport = MissingTransport();
  @override
  MissingStore get store => _missingStore;
  @override
  MissingTransport get transport => _missingTransport;
  final boundary = GlobalKey();
  late NavigatorState navigator;
  Finder key(String value) => find.byKey(ValueKey(value));

  Future<void> start(
    WidgetTester t, {
    bool partial = false,
    bool offline = false,
    bool gif = false,
    bool large = false,
    bool dark = false,
    List<DownloadJob>? jobs,
  }) async {
    t.view.devicePixelRatio = 1;
    t.view.physicalSize = large ? const Size(320, 568) : const Size(390, 844);
    t.view.padding = const FakeViewPadding(top: 44, bottom: 34);
    t.view.viewPadding = const FakeViewPadding(top: 44, bottom: 34);
    t.platformDispatcher.textScaleFactorTestValue = large ? 2 : 1;
    seed(
      jobs ??
          [
            managementJob(
              'a',
              DownloadPageStatus.completed,
              pages: partial ? 3 : 1,
              title: '蓝调肖像',
              kind: gif ? DownloadKind.animationGif : DownloadKind.images,
            ),
            managementJob('b', DownloadPageStatus.completed, pages: 1),
          ],
    );
    await mount(
      t,
      route: offline ? '/fixture' : '/downloads',
      fixturePage: const DownloadsPage(localOnly: true),
      dark: dark || large,
      captureKey: boundary,
    );
    navigator = Navigator.of(t.element(find.byType(DownloadsPage)));
    addTearDown(() async {
      for (final gate in [
        files.openGate,
        store.recordGate,
        transport.startGate,
      ]) {
        if (gate != null && !gate.isCompleted) gate.complete();
      }
      await dispose(t);
      t.view.reset();
      t.platformDispatcher.clearTextScaleFactorTestValue();
      t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    });
  }

  Future<void> settle(WidgetTester t) async {
    await t.pump();
    await t.pump(const Duration(milliseconds: 400));
    if (find.byType(LinearProgressIndicator).evaluate().isEmpty) {
      await settleImageWidgets(t);
    }
  }

  Future<void> tap(WidgetTester t, String id) async {
    await t.ensureVisible(key(id));
    await t.pump();
    expect(key(id).hitTestable(), findsOneWidget);
    await t.tap(key(id));
    await settle(t);
  }

  Future<void> missing(WidgetTester t, {String id = 'a'}) async {
    final job = currentManager.state.jobs.firstWhere((j) => j.id == id);
    files.missingPaths.add(job.pages.first.relativePath!);
    await tap(t, 'download-open-$id');
    expect(key('download-missing-dialog'), findsOneWidget);
  }

  VoidCallback action(WidgetTester t, String action) => t
      .widget<DownloadDialogAction>(key('download-missing-$action'))
      .onPressed!;

  Future<void> cover(WidgetTester t) async {
    unawaited(
      navigator.push(
        MaterialPageRoute<void>(
          builder: (_) => const Scaffold(body: Text('合成覆盖页')),
        ),
      ),
    );
    await settle(t);
  }

  Future<void> uncover(WidgetTester t) async {
    navigator.pop();
    await settle(t);
  }

  Future<ManagementFixture> replace(WidgetTester t) async {
    final other = ManagementFixture()
      ..seed([managementJob('a', DownloadPageStatus.completed, pages: 1)]);
    await other.manager.initialize();
    extraManagers.add(other.manager);
    currentManager = other.manager;
    container.invalidate(downloadManagerProvider);
    await settle(t);
    return other;
  }
}

import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/features/downloads/application/download_manager.dart';
import 'package:pixivo/features/downloads/domain/download_models.dart';

import 'detail_fakes.dart';
import 'storage_settings_fakes.dart';
import 'viewer_fakes.dart';

class ActionFeedbackStore extends SyntheticDownloadStore {
  bool failJob = false;
  int jobWrites = 0;
  Completer<void>? jobGate;
  @override
  Future<void> saveJob(String scope, DownloadJob job) async {
    jobWrites++;
    await jobGate?.future;
    if (failJob) throw const DownloadFailure(DownloadFailureKind.storage);
    await super.saveJob(scope, job);
  }
}

/// Real pages/controllers; every persistence, transfer and platform boundary is
/// an in-memory substitute. Public metadata uses synthetic IDs/bundled assets.
class ActionFeedbackFixture {
  late final base = DetailFixture(downloadManager: () => activeManager);
  final store = ActionFeedbackStore();
  final files = SyntheticStorageFiles();
  final transport = SyntheticStorageTransport();
  late final manager = DownloadManager(
    scope: 'synthetic-action-feedback',
    store: store,
    files: files,
    transport: transport,
    mediaActions: ViewerMedia(),
  );
  late DownloadManager? activeManager = manager;
  bool _disposed = false;

  Future<void> mount(WidgetTester t, {GlobalKey? captureKey}) async {
    t.view.physicalSize = const Size(390, 844);
    t.view.devicePixelRatio = 1;
    t.view.padding = const FakeViewPadding(top: 44, bottom: 34);
    t.view.viewPadding = const FakeViewPadding(top: 44, bottom: 34);
    addTearDown(t.view.reset);
    await manager.initialize();
    await base.mount(t, captureKey: captureKey);
    addTearDown(() => dispose(t));
  }

  Future<void> dispose(WidgetTester t) async {
    if (_disposed) return;
    _disposed = true;
    await t.pumpWidget(const SizedBox());
    await base.close(t);
    var done = false;
    final ending = manager.close().whenComplete(() => done = true);
    for (var i = 0; i < 50 && !done; i++) {
      await t.pump(const Duration(milliseconds: 1));
      await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 1)),
      );
    }
    expect(done, isTrue);
    await ending;
  }
}

Future<void> feedbackTap(WidgetTester t, String name) async {
  if (detailKey(name).evaluate().isEmpty) {
    await t.scrollUntilVisible(
      detailKey(name),
      200,
      scrollable: find.byType(Scrollable).first,
    );
  }
  await detailTap(t, name);
}

Future<void> feedbackShare(WidgetTester t) =>
    feedbackTap(t, 'share-artwork-100000001');
Future<void> feedbackBookmark(WidgetTester t) =>
    feedbackTap(t, 'bookmark-100000001');
Future<void> feedbackSave(WidgetTester t) =>
    feedbackTap(t, 'save-original-100000001');

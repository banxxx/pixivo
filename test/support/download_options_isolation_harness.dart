import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/features/artworks/domain/artwork_detail.dart';
import 'package:pixivo/features/downloads/application/download_controller.dart';
import 'package:pixivo/features/downloads/domain/download_models.dart';
import 'package:pixivo/features/downloads/presentation/artwork_download_actions.dart';
import 'package:pixivo/shared/widgets/app_image_action.dart';

import 'download_management_fakes.dart';
import 'download_options_fakes.dart';
import 'image_loading.dart';

class OptionsIsolationStore extends ManagementStore {
  Completer<void>? gate;
  bool failSaves = false;
  int saves = 0;
  @override
  Future<void> saveJob(String scope, DownloadJob job) async {
    saves++;
    await gate?.future;
    if (failSaves) throw const DownloadFailure(DownloadFailureKind.storage);
    await super.saveJob(scope, job);
  }
}

/// In-memory jobs, files, transfers, identities and platform substitutes.
class DownloadOptionsIsolationHarness extends ManagementFixture {
  final _store = OptionsIsolationStore();
  @override
  OptionsIsolationStore get store => _store;
  final boundary = GlobalKey();
  late ValueNotifier<ArtworkDetail> detail;
  final page = ValueNotifier<int>(0);
  late NavigatorState navigator;
  String style = 'icon';
  Finder key(String value) => find.byKey(ValueKey(value));

  Future<void> start(
    WidgetTester t, {
    int count = 5,
    String variant = 'icon',
    bool large = false,
    bool dark = false,
    bool original = true,
  }) async {
    style = variant;
    detail = ValueNotifier(optionsDetail(count: count, original: original));
    t.view.devicePixelRatio = 1;
    t.view.physicalSize = large ? const Size(320, 568) : const Size(390, 844);
    t.view.padding = const FakeViewPadding(top: 44, bottom: 34);
    t.view.viewPadding = const FakeViewPadding(top: 44, bottom: 34);
    t.platformDispatcher.textScaleFactorTestValue = large ? 2 : 1;
    await mount(
      t,
      route: '/fixture',
      dark: dark || large,
      captureKey: boundary,
      fixturePage: ListenableBuilder(
        listenable: Listenable.merge([detail, page]),
        builder: (_, _) => Scaffold(
          appBar: AppBar(title: const Text('合成作品详情')),
          body: Center(
            child: ArtworkSaveButton(
              detail: detail.value,
              currentPage: page.value,
              detailStyle: style == 'detail',
              viewerStyle: style == 'viewer',
            ),
          ),
        ),
      ),
    );
    navigator = Navigator.of(t.element(find.byType(ArtworkSaveButton)));
    addTearDown(() async {
      if (store.gate != null && !store.gate!.isCompleted) {
        store.gate!.complete();
      }
      await dispose(t);
      detail.dispose();
      page.dispose();
      t.view.reset();
      t.platformDispatcher.clearTextScaleFactorTestValue();
      t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    });
  }

  Future<void> settle(WidgetTester t) async {
    await t.pump();
    await t.pump(const Duration(milliseconds: 400));
    if (find.byType(CircularProgressIndicator).evaluate().isEmpty) {
      await settleImageWidgets(t);
    }
  }

  VoidCallback entry(WidgetTester t, {bool options = false}) {
    final origin = find.byType(ArtworkSaveButton);
    if (style == 'viewer') {
      final w = t.widget<AppImageAction>(
        find.descendant(of: origin, matching: find.byType(AppImageAction)),
      );
      return (options ? w.onLongPress : w.onPressed)!;
    }
    if (style == 'detail') {
      if (options) {
        return t
            .widget<GestureDetector>(
              find
                  .descendant(
                    of: origin,
                    matching: find.byType(GestureDetector),
                  )
                  .first,
            )
            .onLongPress!;
      }
      return t
          .widget<TextButton>(
            find.descendant(of: origin, matching: find.byType(TextButton)),
          )
          .onPressed!;
    }
    final w = t.widget<IconButton>(
      find.descendant(of: origin, matching: find.byType(IconButton)),
    );
    return (options ? w.onLongPress : w.onPressed)!;
  }

  Future<void> open(WidgetTester t) async {
    entry(t, options: true)();
    await settle(t);
    expect(key('download-options-sheet'), findsOneWidget);
  }

  Future<void> tap(WidgetTester t, String value) async {
    await t.ensureVisible(key(value));
    await t.pump();
    await t.tap(key(value));
    await settle(t);
  }

  Future<void> choice(WidgetTester t, String label) async {
    final f = find.widgetWithText(ChoiceChip, label);
    await t.ensureVisible(f);
    await t.tap(f);
    await settle(t);
  }

  VoidCallback submit(WidgetTester t) =>
      t.widget<FilledButton>(key('download-confirm')).onPressed!;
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
    final other = ManagementFixture();
    await other.manager.initialize();
    extraManagers.add(other.manager);
    currentManager = other.manager;
    container.invalidate(downloadManagerProvider);
    await settle(t);
    return other;
  }
}

import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/image_loading.dart';
import '../../support/storage_concurrency_harness.dart';

void main() {
  testWidgets('capture storage concurrency standard failure and narrow states', (
    tester,
  ) async {
    final oldShadows = debugDisableShadows;
    debugDisableShadows = false;
    addTearDown(() => debugDisableShadows = oldShadows);
    await tester.runAsync(() async {
      for (final font in {
        'Noto Sans SC': 'assets/fonts/NotoSansSC.ttf',
        'Noto Sans JP': 'assets/fonts/NotoSansJP.ttf',
        'Inter': 'assets/fonts/Inter.ttf',
        'MaterialIcons': 'E:/Flutter/flutter_windows_3.50.1-stable/flutter/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
      }.entries) {
        final bytes = await File(font.value).readAsBytes();
        await (FontLoader(
          font.key,
        )..addFont(Future.value(ByteData.sublistView(bytes)))).load();
      }
    });
    final h = StorageConcurrencyHarness();
    h.fixture.files.usedBytes = 4096;
    await h.mount(tester);
    await tester.runAsync(
      () => precacheImage(
        const AssetImage('assets/textures/frost-noise.png'),
        h.boundary.currentContext!,
      ),
    );
    final states = <Map<String, Object?>>[];
    Future<void> capture(String name) async {
      await settleImageWidgets(tester);
      expect(tester.takeException(), isNull, reason: name);
      List<double> rect(Finder finder) {
        final r = tester.getRect(finder);
        return [r.left, r.top, r.width, r.height];
      }

      states.add({
        'name': name,
        'quality': h.fixture.manager.state.preferences.quality.name,
        'concurrency': h.fixture.manager.state.preferences.maxConcurrent,
        'row': rect(find.byKey(const ValueKey('storage-concurrent-row'))),
        'control': rect(
          find.byKey(const ValueKey('storage-concurrent-control')),
        ),
        'options': [
          for (final value in [1, 2, 3, 4]) rect(h.option(value)),
        ],
        'storageLocation': rect(find.byKey(const ValueKey('storage-location'))),
      });
      await tester.runAsync(() async {
        final boundary =
            h.boundary.currentContext!.findRenderObject()!
                as RenderRepaintBoundary;
        final image = await boundary.toImage(pixelRatio: 1);
        try {
          final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
          await File(
            '../artifacts/ui-implementation/storage-concurrency-targets-$name.png',
          ).writeAsBytes(bytes!.buffer.asUint8List());
        } finally {
          image.dispose();
        }
      });
    }

    await capture('o16-390x980-light');
    await tester.tap(find.widgetWithText(TextButton, '大图'));
    await capture('o17-390x980-light');
    h.fixture.store.failWrite = true;
    await tester.tap(h.option(4));
    await capture('save-failure-390x980');
    h.fixture.store.failWrite = false;
    await tester.tap(find.text('重试'));
    await tester.pumpAndSettle();
    h.dark.value = true;
    h.viewport(tester, const Size(320, 640), scale: 2);
    await tester.pumpAndSettle();
    await tester.ensureVisible(
      find.byKey(const ValueKey('storage-concurrent-row')),
    );
    await capture('320x640-dark-large');
    await tester.ensureVisible(
      find.byKey(const ValueKey('storage-clean-downloads')),
    );
    await capture('320x640-dark-large-bottom');
    await tester.runAsync(
      () => File(
        '../artifacts/ui-implementation/storage-concurrency-targets-render-states.json',
      ).writeAsString(const JsonEncoder.withIndent('  ').convert(states)),
    );
  });
}

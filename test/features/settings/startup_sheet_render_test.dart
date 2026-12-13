import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/image_loading.dart';
import '../../support/startup_sheet_harness.dart';

void main() {
  testWidgets('capture startup sheet standard narrow failure and page states', (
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
    final h = StartupSheetHarness();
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
      final rectangles = <String, List<double>>{};
      for (final key in [
        'startup-sheet',
        'startup-sheet-header',
        'startup-save-error',
        'interaction-save-error',
      ]) {
        final f = find.byKey(ValueKey(key));
        if (f.evaluate().isEmpty) continue;
        final r = tester.getRect(f);
        rectangles[key] = [r.left, r.top, r.width, r.height];
      }
      states.add({
        'name': name,
        'rectangles': rectangles,
        'startup': h.repo.value.interaction.startup.name,
      });
      await tester.runAsync(() async {
        final boundary =
            h.boundary.currentContext!.findRenderObject()!
                as RenderRepaintBoundary;
        final image = await boundary.toImage(pixelRatio: 1);
        try {
          final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
          await File(
            '../artifacts/ui-implementation/startup-sheet-accessibility-$name.png',
          ).writeAsBytes(bytes!.buffer.asUint8List());
        } finally {
          image.dispose();
        }
      });
    }

    h.viewport(tester, const Size(390, 900));
    await capture('o13-light');
    h.repo.fail = true;
    await tester.tap(find.byKey(const ValueKey('interaction-direct')));
    await capture('o15-page-failure');
    h.repo.fail = false;
    await tester.tap(find.text('重试'));
    await tester.pumpAndSettle();
    h.viewport(tester, const Size(390, 844));
    await tester.pumpAndSettle();
    await h.open(tester);
    await capture('o14-light');
    await tester.tap(find.byTooltip('关闭'));
    await tester.pumpAndSettle();
    h.dark.value = true;
    h.viewport(tester, const Size(320, 568), scale: 2);
    await tester.pumpAndSettle();
    await h.open(tester);
    await capture('320x568-dark-large');
    h.repo.fail = true;
    await h.choose(tester, 'manga');
    await capture('320x568-dark-large-failure');
    h.viewport(tester, const Size(568, 320), scale: 2);
    await capture('568x320-dark-large-failure');
    await tester.runAsync(
      () => File(
        '../artifacts/ui-implementation/startup-sheet-accessibility-render-states.json',
      ).writeAsString(const JsonEncoder.withIndent('  ').convert(states)),
    );
  });
}

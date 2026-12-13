import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/image_loading.dart';
import '../../support/language_sheet_harness.dart';

void main() {
  testWidgets('capture language drafts standard narrow large and failure', (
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
    final h = LanguageSheetHarness();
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
        'appearance-interface-language',
        'appearance-content-language',
        'interface-language-sheet',
        'content-language-sheet',
        'language-save',
        'language-save-error',
        'language-restore-error',
      ]) {
        final f = find.byKey(ValueKey(key));
        if (f.evaluate().isEmpty) continue;
        final r = tester.getRect(f);
        rectangles[key] = [r.left, r.top, r.width, r.height];
      }
      states.add({
        'name': name,
        'viewport': [
          tester.view.physicalSize.width,
          tester.view.physicalSize.height,
        ],
        'rectangles': rectangles,
      });
      await tester.runAsync(() async {
        final boundary =
            h.boundary.currentContext!.findRenderObject()!
                as RenderRepaintBoundary;
        final image = await boundary.toImage(pixelRatio: 1);
        try {
          final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
          await File(
            '../artifacts/ui-implementation/language-draft-isolation-$name.png',
          ).writeAsBytes(bytes!.buffer.asUint8List());
        } finally {
          image.dispose();
        }
      });
    }

    await capture('o18-light');
    await h.open(tester, content: false);
    await capture('o19-light');
    await tester.tap(find.byTooltip('关闭'));
    await tester.pumpAndSettle();
    await h.open(tester);
    await capture('o20-light');
    await tester.tap(find.byTooltip('关闭'));
    await tester.pumpAndSettle();
    h.dark.value = true;
    h.viewport(tester, const Size(320, 568), scale: 2);
    await tester.pumpAndSettle();
    await h.open(tester, content: false);
    await capture('o19-dark-large-header');
    await tester.ensureVisible(find.byKey(const ValueKey('language-save')));
    await capture('o19-dark-large-footer');
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    await h.open(tester);
    await h.tap(tester, 'content-language-japanese');
    h.repo.failWrite = true;
    await h.tap(tester, 'language-save');
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const ValueKey('language-save')));
    await capture('o20-dark-large-failure');
    h.viewport(tester, const Size(568, 320), scale: 2);
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const ValueKey('language-save')));
    await capture('o20-landscape-failure');
    await tester.runAsync(
      () => File(
        '../artifacts/ui-implementation/language-draft-isolation-render-states.json',
      ).writeAsString(const JsonEncoder.withIndent('  ').convert(states)),
    );
  });
}

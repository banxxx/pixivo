import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/image_loading.dart';
import '../../support/mirror_editor_harness.dart';

void main() {
  testWidgets('capture mirror editor confirmation failure and large text', (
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
    final h = MirrorEditorHarness();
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
        'mirror-name',
        'mirror-address',
        'mirror-test',
        'mirror-save',
        'mirror-remove',
        'mirror-remove-confirm',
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
        final image =
            await (h.boundary.currentContext!.findRenderObject()!
                    as RenderRepaintBoundary)
                .toImage(pixelRatio: 1);
        try {
          final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
          await File(
            '../artifacts/ui-implementation/mirror-editor-isolation-$name.png',
          ).writeAsBytes(bytes!.buffer.asUint8List());
        } finally {
          image.dispose();
        }
      });
    }

    await capture('o39-light');
    await h.tap(tester, 'mirror-remove');
    await capture('o40-light');
    h.dark.value = true;
    h.viewport(tester, const Size(320, 568), scale: 2);
    await tester.pumpAndSettle();
    await tester.ensureVisible(
      find.byKey(const ValueKey('mirror-remove-confirm')),
    );
    await capture('o40-dark-large');
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    await h.name(tester, '合成修改名称');
    h.repo.failWrite = true;
    h.save(tester)();
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('保存失败，旧来源和配置已保留，请重试。'));
    await capture('o39-dark-large-failure');
    h.dark.value = false;
    h.viewport(tester, const Size(390, 1066));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('保存失败，旧来源和配置已保留，请重试。'));
    await capture('o39-light-failure');
    h.replace(MirrorConfigurationMemory(label: '新的合成来源'));
    await tester.pumpAndSettle();
    await capture('o39-reloaded');
    await tester.runAsync(
      () => File(
        '../artifacts/ui-implementation/mirror-editor-isolation-render-states.json',
      ).writeAsString(const JsonEncoder.withIndent('  ').convert(states)),
    );
  });
}

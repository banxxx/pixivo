import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/image_loading.dart';
import '../../support/release_flow_harness.dart';

void main() {
  testWidgets('capture about and release retry notes and narrow dark states', (
    t,
  ) async {
    final oldShadows = debugDisableShadows;
    debugDisableShadows = false;
    addTearDown(() => debugDisableShadows = oldShadows);
    await t.runAsync(() async {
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
    final h = ReleaseFlowHarness();
    await h.mount(t, page: 'about');
    await t.runAsync(
      () => precacheImage(
        const AssetImage('assets/textures/frost-noise.png'),
        h.boundary.currentContext!,
      ),
    );
    final states = <Map<String, Object?>>[];
    Future<void> capture(String name) async {
      await settleImageWidgets(t);
      expect(t.takeException(), isNull, reason: name);
      final rectangles = <String, List<double>>{};
      for (final key in [
        'about-identity',
        'about-version',
        'about-links',
        'release-dialog',
        'release-icon',
        'release-meta',
        'release-notes',
        'release-actions',
        'release-confirm',
        'release-cancel',
        'release-status',
      ]) {
        final f = find.byKey(ValueKey(key));
        if (f.evaluate().isEmpty) continue;
        final r = t.getRect(f);
        rectangles[key] = [r.left, r.top, r.width, r.height];
      }
      states.add({
        'name': name,
        'viewport': [t.view.physicalSize.width, t.view.physicalSize.height],
        'rectangles': rectangles,
      });
      await t.runAsync(() async {
        final image =
            await (h.boundary.currentContext!.findRenderObject()!
                    as RenderRepaintBoundary)
                .toImage(pixelRatio: 1);
        try {
          final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
          await File(
            '../artifacts/ui-implementation/release-flow-isolation-$name.png',
          ).writeAsBytes(bytes!.buffer.asUint8List());
        } finally {
          image.dispose();
        }
      });
    }

    await capture('o44-light');
    await h.tap(t, find.text('检查更新'));
    h.repository.fail = true;
    await h.tap(t, find.widgetWithText(FilledButton, '检查更新'));
    await capture('check-failed-light');
    h.repository.fail = false;
    await h.tap(t, find.widgetWithText(FilledButton, '检查更新'));
    await capture('r1-light');
    await h.tap(t, find.byKey(const ValueKey('release-notes-action')));
    await capture('notes-light');
    await h.tap(t, find.byTooltip('关闭'));
    h.launcher.result = false;
    await h.tap(t, find.byKey(const ValueKey('release-confirm')));
    await capture('r1-failed-light');
    h.dark.value = true;
    h.viewport(t, const Size(320, 568), scale: 2);
    await t.pumpAndSettle();
    await t.ensureVisible(find.byKey(const ValueKey('release-confirm')));
    await t.pumpAndSettle();
    expect(
      find.byKey(const ValueKey('release-confirm')).hitTestable(),
      findsOneWidget,
    );
    await capture('r1-dark-large');
    await h.tap(t, find.byKey(const ValueKey('release-cancel')));
    h.router.go('/settings/about');
    await settleImageWidgets(t);
    await t.ensureVisible(find.text('项目主页'));
    await t.pumpAndSettle();
    expect(find.text('项目主页').hitTestable(), findsOneWidget);
    await capture('o44-dark-large');
    await t.runAsync(
      () => File(
        '../artifacts/ui-implementation/release-flow-isolation-render-states.json',
      ).writeAsString(const JsonEncoder.withIndent('  ').convert(states)),
    );
  });
}

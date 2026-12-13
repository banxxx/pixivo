import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../support/download_options_isolation_harness.dart';
import '../../../support/image_loading.dart';

Future<void> loadFonts(WidgetTester t) async {
  final shadows = debugDisableShadows;
  debugDisableShadows = false;
  addTearDown(() => debugDisableShadows = shadows);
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
}

class Capture {
  Capture(this.h, this.t);
  final DownloadOptionsIsolationHarness h;
  final WidgetTester t;
  final states = <Map<String, Object?>>[];
  Future<void> save(String name) async {
    await settleImageWidgets(t);
    expect(t.takeException(), isNull, reason: name);
    final rectangles = <String, List<double>>{};
    for (final key in [
      'download-options-sheet',
      'download-options-close',
      'download-options-preview',
      'download-options-range',
      'download-from-page',
      'download-to-page',
      'download-options-cancel',
      'download-confirm',
      'action-feedback-body',
    ]) {
      final f = h.key(key);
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
      final img =
          await (h.boundary.currentContext!.findRenderObject()!
                  as RenderRepaintBoundary)
              .toImage(pixelRatio: 1);
      try {
        final bytes = await img.toByteData(format: ui.ImageByteFormat.png);
        await File(
          '../artifacts/ui-implementation/download-options-isolation-$name.png',
        ).writeAsBytes(bytes!.buffer.asUint8List());
      } finally {
        img.dispose();
      }
    });
  }

  Future<void> finish(String variant) => t.runAsync(
    () => File(
      '../artifacts/ui-implementation/download-options-isolation-render-$variant.json',
    ).writeAsString(const JsonEncoder.withIndent('  ').convert(states)),
  );
}

void main() {
  for (final variant in ['multi', 'custom', 'single', 'dark-large']) {
    testWidgets('render options $variant and reachable controls', (t) async {
      await loadFonts(t);
      final h = DownloadOptionsIsolationHarness();
      final large = variant == 'dark-large';
      await h.start(
        t,
        count: variant == 'single'
            ? 1
            : variant == 'multi'
            ? 5
            : 240,
        large: large,
      );
      await t.runAsync(
        () => precacheImage(
          const AssetImage('assets/textures/frost-noise.png'),
          h.boundary.currentContext!,
        ),
      );
      await h.open(t);
      if (variant == 'custom' || large) await h.choice(t, '自定义');
      if (variant == 'single') await h.choice(t, 'PNG');
      final c = Capture(h, t);
      await c.save('$variant-top');
      if (variant == 'custom' || large) {
        await t.ensureVisible(h.key('download-from-page'));
        await t.enterText(h.key('download-from-page'), '240');
        await t.enterText(h.key('download-to-page'), '1');
        await h.settle(t);
        expect(
          t.widget<FilledButton>(h.key('download-confirm')).onPressed,
          isNull,
        );
        await t.ensureVisible(h.key('download-options-summary'));
        await c.save('$variant-invalid');
        await t.ensureVisible(h.key('download-from-page'));
        await t.enterText(h.key('download-from-page'), '2');
        await t.ensureVisible(h.key('download-to-page'));
        await t.enterText(h.key('download-to-page'), '10');
        t.testTextInput.hide();
        await h.settle(t);
      }
      if (large) {
        t.view.viewInsets = const FakeViewPadding(bottom: 220);
        await h.settle(t);
        await t.ensureVisible(h.key('download-confirm'));
        await c.save('$variant-keyboard-actions');
        expect(h.key('download-confirm').hitTestable(), findsOneWidget);
        t.view.viewInsets = const FakeViewPadding();
        t.view.physicalSize = const Size(844, 390);
        await h.settle(t);
        await t.ensureVisible(h.key('download-confirm'));
        await c.save('$variant-landscape-actions');
      }
      for (final key in [
        'download-options-cancel',
        'download-confirm',
        'download-options-close',
      ]) {
        await t.ensureVisible(h.key(key));
        await h.settle(t);
        expect(h.key(key).hitTestable(), findsOneWidget);
        expect(t.getSize(h.key(key)).height, greaterThanOrEqualTo(48));
      }
      await h.tap(t, 'download-confirm');
      expect(h.manager.state.jobs, hasLength(1));
      if (!large) await c.save('$variant-feedback');
      await c.finish(variant);
    });
  }
}

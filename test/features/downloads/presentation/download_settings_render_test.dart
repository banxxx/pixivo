import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/features/downloads/domain/download_models.dart';
import 'package:pixivo/shared/widgets/app_frosted_modal_surface.dart';

import '../../../support/download_settings_harness.dart';
import '../../../support/image_loading.dart';

Future<void> loadSettingsFonts(WidgetTester t) async {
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

class SettingsCapture {
  SettingsCapture(this.h, this.t);
  final DownloadSettingsHarness h;
  final WidgetTester t;
  final states = <Map<String, Object?>>[];
  Finder option(String key, String label) => find.descendant(
    of: h.key(key),
    matching: find.widgetWithText(TextButton, label),
  );

  Future<void> verifyTargets() async {
    for (final pair in {
      'downloads-concurrent': ['1', '2', '3', '4'],
      'downloads-quality': ['原图', '大图', '中图'],
    }.entries) {
      for (final label in pair.value) {
        final f = option(pair.key, label);
        await t.ensureVisible(f);
        await settleImageWidgets(t);
        final size = t.getSize(f);
        expect(size.width, greaterThanOrEqualTo(48), reason: '$label width');
        expect(size.height, greaterThanOrEqualTo(48), reason: '$label height');
        expect(f.hitTestable(), findsOneWidget);
      }
    }
  }

  Future<void> save(String name) async {
    await settleImageWidgets(t);
    expect(t.takeException(), isNull, reason: name);
    final rectangles = <String, List<double>>{};
    void rect(String name, Finder finder) {
      if (finder.evaluate().isEmpty) return;
      final r = t.getRect(finder);
      rectangles[name] = [r.left, r.top, r.width, r.height];
    }

    for (final key in [
      'downloads-settings-sheet',
      'downloads-settings-panel',
      'downloads-concurrent',
      'downloads-quality',
      'downloads-wifi-only',
      'downloads-settings-error',
      'downloads-settings-retry',
    ]) {
      rect(key, h.key(key));
    }
    for (final label in ['1', '2', '3', '4']) {
      rect('concurrency-$label', option('downloads-concurrent', label));
    }
    for (final label in ['原图', '大图', '中图']) {
      rect('quality-$label', option('downloads-quality', label));
    }
    rect('modal-surface', find.byType(AppFrostedModalSurface));
    states.add({
      'name': name,
      'viewport': [t.view.physicalSize.width, t.view.physicalSize.height],
      'rectangles': rectangles,
    });
    if (const bool.fromEnvironment('PIXIVO_SETTINGS_FAILURE_IMAGES') &&
        !name.contains('failed')) {
      return;
    }
    await t.runAsync(() async {
      final img =
          await (h.boundary.currentContext!.findRenderObject()!
                  as RenderRepaintBoundary)
              .toImage(pixelRatio: 1);
      try {
        final bytes = await img.toByteData(format: ui.ImageByteFormat.png);
        await File(
          '../artifacts/ui-implementation/download-settings-isolation-$name.png',
        ).writeAsBytes(bytes!.buffer.asUint8List());
      } finally {
        img.dispose();
      }
    });
  }

  Future<void> finish(String variant) => t.runAsync(
    () => File(
      '../artifacts/ui-implementation/download-settings-isolation-render-$variant.json',
    ).writeAsString(const JsonEncoder.withIndent('  ').convert(states)),
  );
}

void main() {
  for (final sheet in [true, false]) {
    final surface = sheet ? 'sheet' : 'page';
    testWidgets(
      '$surface standard settings targets and field failure rendering',
      (t) async {
        await loadSettingsFonts(t);
        final h = DownloadSettingsHarness();
        await h.start(t, sheet: sheet);
        if (sheet) {
          await t.runAsync(
            () => precacheImage(
              const AssetImage('assets/textures/frost-noise.png'),
              h.boundary.currentContext!,
            ),
          );
        }
        final c = SettingsCapture(h, t);
        await c.verifyTargets();
        await c.save('$surface-standard');
        if (sheet) {
          await h.tap(t, c.option('downloads-concurrent', '3'));
          await h.tap(t, h.key('downloads-wifi-only'));
          await h.tap(t, c.option('downloads-quality', '中图'));
          expect(h.store.preferences.maxConcurrent, 3);
          expect(h.store.preferences.quality, DownloadQuality.medium);
          await c.save('sheet-saved');
        }
        h.store.failWrite = true;
        await h.tap(t, h.key('downloads-wifi-only'));
        expect(h.key('downloads-settings-error').hitTestable(), findsOneWidget);
        expect(
          t.getRect(h.key('downloads-settings-error')).top,
          greaterThanOrEqualTo(sheet ? 44 : 100),
        );
        await c.save('$surface-failed');
        h.store.failWrite = false;
        await h.tap(t, h.key('downloads-settings-retry'));
        expect(h.key('downloads-settings-error'), findsNothing);
        await c.finish('$surface-standard');
      },
    );

    testWidgets(
      '$surface dark large settings remain reachable after rotation',
      (t) async {
        await loadSettingsFonts(t);
        final h = DownloadSettingsHarness();
        await h.start(t, sheet: sheet, large: true);
        final c = SettingsCapture(h, t);
        await c.verifyTargets();
        await h.tap(t, c.option('downloads-quality', '中图'));
        expect(h.store.preferences.quality, DownloadQuality.medium);
        await c.save('$surface-dark-large');
        h.store.failWrite = true;
        h.wifi(t)(true);
        await h.pump(t);
        expect(h.key('downloads-settings-error').hitTestable(), findsOneWidget);
        expect(
          t.getRect(h.key('downloads-settings-error')).top,
          greaterThanOrEqualTo(sheet ? 44 : 100),
        );
        expect(h.key('downloads-settings-retry').hitTestable(), findsOneWidget);
        await c.save('$surface-failed-dark-large');
        h.store.failWrite = false;
        await h.tap(t, h.key('downloads-settings-retry'));
        t.view.physicalSize = const Size(844, 390);
        await h.pump(t);
        await c.verifyTargets();
        await h.tap(t, c.option('downloads-concurrent', '4'));
        expect(h.store.preferences.maxConcurrent, 4);
        await c.save('$surface-landscape-large');
        await c.finish('$surface-dark-large');
      },
    );
  }
}

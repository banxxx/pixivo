import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/shared/widgets/app_frosted_modal_surface.dart';

import '../../../support/download_missing_harness.dart';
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
  final DownloadMissingHarness h;
  final WidgetTester t;
  final states = <Map<String, Object?>>[];

  Future<void> save(String name) async {
    await settleImageWidgets(t);
    expect(t.takeException(), isNull, reason: name);
    final rectangles = <String, List<double>>{};
    for (final key in [
      'download-missing-cancel',
      'download-missing-remove',
      'download-missing-retry',
      'download-missing-available',
      'download-open-a',
      'downloads-offline-notice',
      'downloads-tab-completed',
    ]) {
      final f = h.key(key);
      if (f.evaluate().isEmpty) continue;
      final r = t.getRect(f);
      rectangles[key] = [r.left, r.top, r.width, r.height];
    }
    final surface = find.byType(AppFrostedModalSurface);
    if (surface.evaluate().isNotEmpty) {
      final r = t.getRect(surface.last);
      rectangles['modal-surface'] = [r.left, r.top, r.width, r.height];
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
        final data = await img.toByteData(format: ui.ImageByteFormat.png);
        await File(
          '../artifacts/ui-implementation/download-missing-isolation-$name.png',
        ).writeAsBytes(data!.buffer.asUint8List());
      } finally {
        img.dispose();
      }
    });
  }

  Future<void> finish(String variant) => t.runAsync(
    () => File(
      '../artifacts/ui-implementation/download-missing-isolation-render-$variant.json',
    ).writeAsString(const JsonEncoder.withIndent('  ').convert(states)),
  );
}

void main() {
  for (final offline in [false, true]) {
    for (final large in [false, true]) {
      final variant =
          '${offline ? 'offline' : 'online'}-${large ? 'dark-large' : 'standard'}';
      testWidgets('capture missing recovery $variant', (t) async {
        await loadFonts(t);
        final h = DownloadMissingHarness();
        await h.start(t, offline: offline, partial: offline, large: large);
        await t.runAsync(
          () => precacheImage(
            const AssetImage('assets/textures/frost-noise.png'),
            h.boundary.currentContext!,
          ),
        );
        final c = Capture(h, t);
        if (offline) await c.save('$variant-list');
        await h.missing(t);
        await c.save('$variant-dialog-top');
        final actions = offline
            ? ['cancel', 'available']
            : ['cancel', 'remove', 'retry'];
        for (final action in actions) {
          final f = h.key('download-missing-$action');
          await t.ensureVisible(f);
          await settleImageWidgets(t);
          expect(f.hitTestable(), findsOneWidget);
          expect(t.getSize(f).height, greaterThanOrEqualTo(48));
          expect(t.getSize(f).width, greaterThanOrEqualTo(48));
        }
        if (large) {
          await c.save('$variant-dialog-actions');
          t.view.physicalSize = const Size(844, 390);
          await settleImageWidgets(t);
          await t.ensureVisible(h.key('download-missing-${actions.last}'));
          await c.save('$variant-landscape-actions');
        }
        await h.tap(
          t,
          offline ? 'download-missing-available' : 'download-missing-cancel',
        );
        expect(h.key('download-missing-dialog'), findsNothing);
        if (offline) {
          expect(find.text('synthetic offline a'), findsOneWidget);
          expect(h.cache.requests, isEmpty);
        }
        expect(h.transport.started, isEmpty);
        expect(h.files.deleted, isEmpty);
        await c.finish(variant);
      });
    }
  }
}

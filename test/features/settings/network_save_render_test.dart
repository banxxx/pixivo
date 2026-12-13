import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/features/settings/domain/app_preferences.dart';
import 'package:pixivo/features/settings/domain/image_source_probe.dart';
import 'package:pixivo/shared/widgets/app_notice.dart';

import '../../support/image_loading.dart';
import '../../support/network_save_harness.dart';

void main() {
  testWidgets(
    'capture network save feedback normal failure recovery and large text',
    (tester) async {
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
      final h = NetworkSaveHarness()
        ..network = const ProbeNetwork(
          connection: ProbeConnection.wifi,
          metered: false,
          generation: 1,
        );
      h.repo.value = const AppPreferences(
        listQuality: ListImageQuality.adaptive,
        autoplay: AnimationAutoplay.wifi,
      );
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
        void add(String key, Finder finder) {
          if (finder.evaluate().isEmpty) return;
          final r = tester.getRect(finder);
          rectangles[key] = [r.left, r.top, r.width, r.height];
        }

        for (final key in [
          'network-source-group',
          'network-browsing-group',
          'network-quality-control',
          'cellular-preload-setting',
          'network-autoplay-control',
        ]) {
          add(key, find.byKey(ValueKey(key)));
        }
        add('save-notice', find.byType(AppNotice));
        add('autoplay-last-option', find.widgetWithText(TextButton, '始终'));
        states.add({
          'name': name,
          'viewport': [
            tester.view.physicalSize.width,
            tester.view.physicalSize.height,
          ],
          'scale': tester.platformDispatcher.textScaleFactor,
          'rectangles': rectangles,
        });
        await tester.runAsync(() async {
          final boundary =
              h.boundary.currentContext!.findRenderObject()!
                  as RenderRepaintBoundary;
          final image = await boundary.toImage(pixelRatio: 1);
          try {
            final bytes = await image.toByteData(
              format: ui.ImageByteFormat.png,
            );
            await File(
              '../artifacts/ui-implementation/network-save-isolation-$name.png',
            ).writeAsBytes(bytes!.buffer.asUint8List());
          } finally {
            image.dispose();
          }
        });
      }

      Future<void> bottom() async {
        await tester.drag(find.byType(ListView), const Offset(0, -3500));
        await tester.pumpAndSettle();
      }

      await capture('o21-light');
      h.repo.failWrite = true;
      await h.chooseHigh(tester);
      await bottom();
      await capture('light-failure');
      h.dark.value = true;
      h.viewport(tester, const Size(320, 568), scale: 2);
      await tester.pumpAndSettle();
      await bottom();
      await capture('dark-large-failure');
      h.viewport(tester, const Size(568, 320), scale: 2);
      await tester.pumpAndSettle();
      await bottom();
      await capture('landscape-failure');
      final next = NetworkPreferencesMemory()
        ..value = const AppPreferences(listQuality: ListImageQuality.medium);
      h.replace(next);
      await tester.pumpAndSettle();
      h.viewport(tester, const Size(320, 568), scale: 2);
      await tester.pumpAndSettle();
      await bottom();
      await capture('dark-large-reloaded');
      expect(find.byType(AppNotice), findsNothing);
      h.dark.value = false;
      h.viewport(tester, const Size(390, 1098));
      h.changes.add(
        const ProbeNetwork(connection: ProbeConnection.offline, generation: 2),
      );
      await tester.pumpAndSettle();
      await tester.drag(find.byType(ListView), const Offset(0, 4000));
      await capture('offline-reloaded');
      await tester.runAsync(
        () => File(
          '../artifacts/ui-implementation/network-save-isolation-render-states.json',
        ).writeAsString(const JsonEncoder.withIndent('  ').convert(states)),
      );
    },
  );
}

import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/features/settings/application/app_preferences_provider.dart';
import 'package:pixivo/features/settings/domain/app_preferences.dart';

import '../../../support/viewer_fakes.dart';

void main() {
  testWidgets('capture H1-H3 viewer comparisons in both themes', (
    tester,
  ) async {
    final oldShadows = debugDisableShadows;
    debugDisableShadows = false;
    addTearDown(() => debugDisableShadows = oldShadows);

    await tester.runAsync(() async {
      final manifest = jsonDecode(
        await rootBundle.loadString('FontManifest.json'),
      ) as List<dynamic>;
      for (final font in manifest.cast<Map<String, dynamic>>()) {
        final assets = (font['fonts'] as List<dynamic>)
            .cast<Map<String, dynamic>>();
        final asset = assets.first['asset'] as String;
        if (!asset.startsWith('assets/fonts/') &&
            asset != 'fonts/MaterialIcons-Regular.otf') {
          continue;
        }
        await (FontLoader(
          font['family'] as String,
        )..addFont(rootBundle.load(asset))).load();
      }
    });

    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);
    tester.view.padding = const FakeViewPadding(top: 44, bottom: 34);
    tester.view.viewPadding = const FakeViewPadding(top: 44, bottom: 34);
    tester.platformDispatcher.textScaleFactorTestValue = 1;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    final output = Directory(
      '../artifacts/ui-implementation/viewer-review/app',
    );
    await tester.runAsync(() => output.create(recursive: true));

    ViewerFixture? fixture;
    var boundary = GlobalKey();

    Future<void> unmount() async {
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
      if (fixture != null) await fixture!.close(tester);
      fixture = null;
    }

    addTearDown(unmount);

    Future<void> mount(AppAppearance appearance) async {
      await unmount();
      final current = fixture = ViewerFixture();
      await current.container
          .read(appPreferencesProvider.notifier)
          .update(AppPreferences(appearance: appearance));
      boundary = GlobalKey();
      await current.mount(tester, captureKey: boundary);
    }

    Future<void> capture(String name) async {
      await settleViewer(tester);
      expect(tester.takeException(), isNull, reason: name);
      final renderObject =
          boundary.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      await tester.runAsync(() async {
        final frame = await renderObject.toImage(pixelRatio: 1);
        try {
          final bytes = (await frame.toByteData(
            format: ui.ImageByteFormat.png,
          ))!;
          await File('${output.path}/$name.png').writeAsBytes(
            bytes.buffer.asUint8List(bytes.offsetInBytes, bytes.lengthInBytes),
          );
        } finally {
          frame.dispose();
        }
      });
    }

    for (final (theme, appearance) in [
      ('light', AppAppearance.light),
      ('dark', AppAppearance.dark),
    ]) {
      await mount(appearance);
      await capture('H1-$theme');
      await viewerMenu(tester, 'fullscreen');
      await capture('H2-$theme');
      await viewerMenu(tester, 'thumbnails');
      await capture('H3-$theme');
    }
  });
}

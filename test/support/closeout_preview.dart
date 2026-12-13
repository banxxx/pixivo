import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'image_loading.dart';

/// Fixed bundled fonts and synthetic view metrics for S21 host previews.
Future<void> prepareCloseoutView(WidgetTester t, {required bool narrow}) async {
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
  t.view.devicePixelRatio = 1;
  t.view.physicalSize = narrow ? const Size(320, 640) : const Size(390, 844);
  t.view.padding = const FakeViewPadding(top: 44, bottom: 34);
  t.view.viewPadding = const FakeViewPadding(top: 44, bottom: 34);
  t.platformDispatcher.textScaleFactorTestValue = narrow ? 2 : 1;
  addTearDown(t.view.reset);
  addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
}

Future<void> closeoutShot(WidgetTester t, GlobalKey screen, String name) async {
  await settleImageWidgets(t);
  expect(t.takeException(), isNull);
  final boundary =
      screen.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  await t.runAsync(() async {
    final image = await boundary.toImage(pixelRatio: 1);
    try {
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      await File('../artifacts/ui-implementation/$name.png')
          .writeAsBytes(data!.buffer.asUint8List());
    } finally {
      image.dispose();
    }
  });
}

import 'dart:io';
import 'dart:convert';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/app/router.dart';
import 'package:pixivo/features/settings/domain/app_preferences.dart';
import 'package:pixivo/features/settings/domain/artwork_display_preferences.dart';
import 'package:pixivo/features/settings/domain/interaction_preferences.dart';
import 'package:pixivo/features/settings/presentation/settings_sections.dart';

import '../../support/image_loading.dart';
import '../../support/mobile_test_app.dart';
import '../../support/settings_fakes.dart';

void main() {
  testWidgets('capture O1 settings overview at standard and large sizes', (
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
    final boundaryKey = GlobalKey();
    final states = <Map<String, Object?>>[];
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    Future<void> mount({required bool large}) async {
      final preferences = SyntheticAppPreferences()
        ..value = AppPreferences(
          appearance: large ? AppAppearance.dark : AppAppearance.light,
          backgroundPrivacy: !large,
          artworkDisplay: ArtworkDisplayPreferences(
            compactColumns: large ? 1 : 2,
            pureImages: false,
            showTitle: true,
          ),
          interaction: InteractionPreferences(
            startup: large
                ? StartupDestination.discover
                : StartupDestination.recommended,
            bookmarkRange: large
                ? DefaultBookmarkRange.private
                : DefaultBookmarkRange.public,
          ),
        );
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = large
          ? const Size(320, 640)
          : const Size(390, 988);
      tester.view.padding = const FakeViewPadding(top: 44, bottom: 24);
      tester.view.viewPadding = const FakeViewPadding(top: 44, bottom: 24);
      tester.platformDispatcher.textScaleFactorTestValue = large ? 2 : 1;
      final container = await mountMobileApp(
        tester,
        size: large ? const Size(320, 640) : const Size(390, 988),
        scale: large ? 2 : 1,
        preferences: preferences,
        captureKey: boundaryKey,
      );
      container.read(appRouterProvider).push('/settings');
      await settleImageWidgets(tester);
      expect(find.text('账号与隐私'), findsOneWidget);
      expect(find.text('浏览与内容'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.runAsync(
        () => precacheImage(
          const AssetImage('assets/textures/frost-noise.png'),
          boundaryKey.currentContext!,
        ),
      );
    }

    Future<void> capture(String name) async {
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: name);
      final rows = <Map<String, Object?>>[];
      for (final element in find.byType(SettingsLink).evaluate()) {
        final link = element.widget as SettingsLink;
        final rect = tester.getRect(find.byWidget(link));
        rows.add({
          'route': link.route,
          'value': link.value,
          'rect': [rect.left, rect.top, rect.width, rect.height],
        });
      }
      states.add({'name': name, 'rows': rows});
      await tester.runAsync(() async {
        final boundary =
            boundaryKey.currentContext!.findRenderObject()!
                as RenderRepaintBoundary;
        final image = await boundary.toImage(pixelRatio: 1);
        try {
          final data = await image.toByteData(format: ui.ImageByteFormat.png);
          await File(
            '../artifacts/ui-implementation/o1-settings-home-refinement-app-$name.png',
          ).writeAsBytes(data!.buffer.asUint8List());
        } finally {
          image.dispose();
        }
      });
    }

    await mount(large: false);
    await capture('390x988-light');
    await tester.ensureVisible(find.text('关于 Pixivo'));
    await capture('390x988-light-bottom');
    await tester.pumpWidget(const SizedBox.shrink());
    await mount(large: true);
    await capture('320x640-dark-large');
    await tester.scrollUntilVisible(
      find.text('AI 翻译'),
      240,
      scrollable: find.byType(Scrollable).last,
    );
    await capture('320x640-dark-large-browsing');
    await tester.scrollUntilVisible(
      find.text('关于 Pixivo'),
      240,
      scrollable: find.byType(Scrollable).last,
    );
    await capture('320x640-dark-large-bottom');
    await tester.runAsync(
      () => File(
        '../artifacts/ui-implementation/o1-settings-home-refinement-render-states.json',
      ).writeAsString(const JsonEncoder.withIndent('  ').convert(states)),
    );
  });
}

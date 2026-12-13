import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/app/router.dart';
import 'package:pixivo/features/settings/domain/app_preferences.dart';
import 'package:pixivo/features/settings/domain/artwork_display_preferences.dart';
import 'package:pixivo/features/settings/domain/interaction_preferences.dart';
import 'package:pixivo/shared/widgets/app_switch.dart';

import '../../support/settings_flow.dart';
import '../../support/settings_fakes.dart';
import '../../support/image_loading.dart';

void main() {
  testWidgets(
    'network controls save selections and restore confirmed switch after failure',
    (tester) async {
      final preferences = SyntheticAppPreferences();
      final container = await mountSettingsApp(
        tester,
        preferences: preferences,
      );
      container.read(appRouterProvider).push('/settings/network');
      await settleImageWidgets(tester);
      await tapSettingsText(tester, '高清');
      expect(preferences.value.listQuality, ListImageQuality.large);
      await tester.ensureVisible(
        find.byKey(const ValueKey('cellular-preload-setting')),
      );
      final preload = find.descendant(
        of: find.byKey(const ValueKey('cellular-preload-setting')),
        matching: find.byType(AppSwitch),
      );
      await tester.tap(preload);
      await tester.pumpAndSettle();
      expect(preferences.value.cellularPreload, true);
      preferences.fail = true;
      await tester.tap(preload);
      await tester.pumpAndSettle();
      expect(tester.widget<AppSwitch>(preload).value, true);
      expect(preferences.value.cellularPreload, true);
      preferences.fail = false;
      await tapSettingsText(tester, '仅 Wi-Fi');
      expect(preferences.value.autoplay, AnimationAutoplay.wifi);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'settings shows confirmed appearance without fake capacity or version data',
    (tester) async {
      final preferences = SyntheticAppPreferences()
        ..value = const AppPreferences(appearance: AppAppearance.dark);
      final container = await mountSettingsApp(
        tester,
        preferences: preferences,
      );
      container.read(appRouterProvider).push('/settings');
      await settleImageWidgets(tester);
      expect(find.text('深色'), findsOneWidget);
      expect(find.text('2.3 GB'), findsNothing);
      expect(find.text('v0.2.0'), findsNothing);
      expect(find.text('自动换源'), findsNothing);
      await tapSettingsText(tester, '外观与语言');
      await tapSettingsText(tester, '浅色');
      container.read(appRouterProvider).pop();
      await settleImageWidgets(tester);
      expect(find.text('浅色'), findsOneWidget);
    },
  );

  testWidgets(
    'settings overview groups routes and summarizes confirmed local preferences',
    (tester) async {
      final preferences = SyntheticAppPreferences()
        ..value = const AppPreferences(
          backgroundPrivacy: false,
          artworkDisplay: ArtworkDisplayPreferences(
            compactColumns: 3,
            showTitle: false,
            showAuthor: true,
            showBookmark: false,
          ),
          interaction: InteractionPreferences(
            startup: StartupDestination.discover,
            bookmarkRange: DefaultBookmarkRange.private,
          ),
        );
      final container = await mountSettingsApp(
        tester,
        preferences: preferences,
      );
      container.read(appRouterProvider).push('/settings');
      await settleImageWidgets(tester);

      expect(find.text('账号与隐私'), findsOneWidget);
      expect(find.text('浏览与内容'), findsOneWidget);
      expect(find.text('应用'), findsOneWidget);
      expect(find.text('后台遮罩关'), findsOneWidget);
      expect(find.text('3 列 · 作者名称'), findsOneWidget);
      expect(find.text('发现 · 私密'), findsOneWidget);
      expect(find.text('AI 翻译'), findsOneWidget);
      expect(find.text('未配置'), findsOneWidget);
      expect(find.text('2.3 GB'), findsNothing);
      expect(find.text('v0.2.0'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'settings overview remains scrollable at narrow width and large text',
    (tester) async {
      final container = await mountSettingsApp(
        tester,
        size: const Size(320, 640),
        scale: 2,
      );
      container.read(appRouterProvider).push('/settings');
      await settleImageWidgets(tester);

      for (final label in [
        '账号与安全',
        '隐私与记录',
        '作品展示',
        '启动与交互',
        'AI 翻译',
        '关于 Pixivo',
      ]) {
        final item = find.text(label);
        await tester.ensureVisible(item);
        await tester.pumpAndSettle();
        expect(item.hitTestable(), findsOneWidget, reason: label);
      }
      expect(tester.takeException(), isNull);
    },
  );
}

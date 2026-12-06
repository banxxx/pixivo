import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/app/router.dart';
import 'package:pixivo/features/settings/domain/app_preferences.dart';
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
}

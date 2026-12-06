import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/app/router.dart';
import 'package:pixivo/app/theme/app_theme.dart';
import 'package:pixivo/features/settings/application/app_preferences_provider.dart';
import 'package:pixivo/features/settings/domain/app_preferences.dart';
import 'package:pixivo/features/settings/domain/theme_preferences.dart';

import '../support/mobile_test_app.dart';
import '../support/settings_fakes.dart';

void main() {
  testWidgets(
    'theme updates preserve navigation and persist through preference reload',
    (tester) async {
      final preferences = SyntheticAppPreferences();
      final container = await mountMobileApp(tester, preferences: preferences);
      final router = container.read(appRouterProvider);
      router.go('/settings/appearance');
      await tester.pumpAndSettle();
      const next = AppPreferences(
        appearance: AppAppearance.dark,
        motion: MotionPreference.reduce,
        theme: ThemePreferences(accentArgb: 0xff7e335f),
      );
      await container.read(appPreferencesProvider.notifier).update(next);
      await tester.pumpAndSettle();
      MaterialApp app() => tester.widget<MaterialApp>(find.byType(MaterialApp));
      expect(app().themeMode, ThemeMode.dark);
      expect(
        app().darkTheme!.colorScheme.primary,
        AppTheme.build(
          brightness: Brightness.dark,
          accent: const Color(0xff7e335f),
        ).colorScheme.primary,
      );
      expect(app().themeAnimationDuration, Duration.zero);
      expect(container.read(appRouterProvider), same(router));
      expect(
        router.routeInformationProvider.value.uri.path,
        '/settings/appearance',
      );
      container.invalidate(appPreferencesProvider);
      await tester.pumpAndSettle();
      expect(
        container.read(appPreferencesProvider).value.theme.accentArgb,
        0xff7e335f,
      );
      expect(app().themeMode, ThemeMode.dark);
      expect(tester.takeException(), isNull);
    },
  );
}

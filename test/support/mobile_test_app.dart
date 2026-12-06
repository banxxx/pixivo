import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/app/app.dart';
import 'package:pixivo/app/providers.dart';
import 'package:pixivo/features/settings/application/about_providers.dart';
import 'package:pixivo/features/settings/application/app_preferences_provider.dart';
import 'package:pixivo/features/settings/data/platform_app_info.dart';

import 'image_loading.dart';
import 'settings_fakes.dart';

/// Only in-memory repositories, local demo images and synthetic release data.
Future<ProviderContainer> mountMobileApp(
  WidgetTester tester, {
  Size size = const Size(390, 844),
  double scale = 1,
  SyntheticAppPreferences? preferences,
  GlobalKey? captureKey,
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  tester.platformDispatcher.textScaleFactorTestValue = scale;
  addTearDown(tester.view.resetDevicePixelRatio);
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  final container = ProviderContainer(
    overrides: [
      artworkRepositoryOverride,
      discoveryRepositoryOverride,
      artistRepositoryOverride,
      demoCurrentUserIdOverride,
      appPreferencesRepositoryProvider.overrideWithValue(
        preferences ?? SyntheticAppPreferences(),
      ),
      releaseRepositoryProvider.overrideWithValue(SyntheticReleases()),
      appBuildInfoProvider.overrideWith(
        (_) async => const AppBuildInfo('1.0.0', '1'),
      ),
      externalLinkLauncherProvider.overrideWithValue((_) async => true),
    ],
  );
  addTearDown(container.dispose);
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: RepaintBoundary(key: captureKey, child: const PixivoApp()),
    ),
  );
  await settleImageWidgets(tester);
  return container;
}

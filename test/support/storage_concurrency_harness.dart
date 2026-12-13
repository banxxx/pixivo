import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/app/theme/app_theme.dart';
import 'package:pixivo/features/artworks/application/artwork_account_scope.dart';
import 'package:pixivo/features/downloads/application/download_controller.dart';
import 'package:pixivo/features/settings/application/storage_usage_provider.dart';
import 'package:pixivo/features/settings/presentation/storage_settings_page.dart';
import 'package:pixivo/l10n/generated/app_localizations.dart';

import 'image_loading.dart';
import 'storage_settings_fakes.dart';

class StorageConcurrencyHarness {
  final fixture = SyntheticStorageFixture();
  final boundary = GlobalKey();
  final dark = ValueNotifier(false);
  late final ProviderContainer container;

  void viewport(WidgetTester tester, Size size, {double scale = 1}) {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = size;
    tester.view.padding = const FakeViewPadding(top: 44, bottom: 34);
    tester.view.viewPadding = const FakeViewPadding(top: 44, bottom: 34);
    tester.platformDispatcher.textScaleFactorTestValue = scale;
  }

  Future<void> mount(WidgetTester tester) async {
    viewport(tester, const Size(390, 980));
    await fixture.manager.initialize();
    container = ProviderContainer(
      overrides: [
        downloadManagerProvider.overrideWithValue(fixture.manager),
        artworkAccountScopeProvider.overrideWithValue(
          const ArtworkAccountScope(
            accountScope: 'synthetic-concurrency',
            accountEpoch: 1,
          ),
        ),
        imageCacheUsageProvider.overrideWith((_) async => 2048),
      ],
    );
    addTearDown(() async {
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
      container.dispose();
      var closed = false;
      final close = fixture.manager.close().whenComplete(() => closed = true);
      for (var i = 0; i < 50 && !closed; i++) {
        await tester.pump(const Duration(milliseconds: 1));
      }
      await close;
      dark.dispose();
      tester.view.reset();
      tester.platformDispatcher.clearTextScaleFactorTestValue();
    });
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: RepaintBoundary(
          key: boundary,
          child: ValueListenableBuilder(
            valueListenable: dark,
            builder: (context, isDark, _) => MaterialApp(
              debugShowCheckedModeBanner: false,
              theme: isDark ? AppTheme.dark : AppTheme.light,
              locale: const Locale('zh', 'CN'),
              localizationsDelegates: [
                AppLocalizations.delegate,
                ...GlobalMaterialLocalizations.delegates,
              ],
              supportedLocales: const [Locale('zh', 'CN')],
              initialRoute: '/storage',
              routes: {
                '/': (_) => const Scaffold(),
                '/storage': (_) => const StorageSettingsPage(),
              },
            ),
          ),
        ),
      ),
    );
    await settleImageWidgets(tester);
  }

  Finder option(int value) => find.descendant(
    of: find.byKey(const ValueKey('storage-concurrent-control')),
    matching: find.widgetWithText(TextButton, '$value'),
  );

  Future<void> reveal(WidgetTester tester, int value) async {
    await tester.ensureVisible(option(value));
    await settleImageWidgets(tester);
  }
}

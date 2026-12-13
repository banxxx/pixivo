import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/app/theme/app_theme.dart';
import 'package:pixivo/features/settings/application/app_preferences_provider.dart';
import 'package:pixivo/features/settings/domain/app_preferences.dart';
import 'package:pixivo/features/settings/presentation/interaction_page.dart';
import 'package:pixivo/l10n/generated/app_localizations.dart';

import 'image_loading.dart';

class StartupPreferencesFixture implements AppPreferencesRepository {
  AppPreferences value = const AppPreferences();
  bool fail = false;
  Completer<void>? gate;
  int writes = 0;
  @override
  Future<AppPreferences> read() async => value;
  @override
  Future<void> write(AppPreferences value) async {
    writes++;
    await gate?.future;
    if (fail) throw StateError('synthetic preference failure');
    this.value = value;
  }
}

class StartupSheetHarness {
  final repo = StartupPreferencesFixture();
  final boundary = GlobalKey();
  final navigator = GlobalKey<NavigatorState>();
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
    viewport(tester, const Size(390, 844));
    container = ProviderContainer(
      overrides: [appPreferencesRepositoryProvider.overrideWithValue(repo)],
    );
    addTearDown(() async {
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
      container.dispose();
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
            builder: (context, value, _) => MaterialApp(
              navigatorKey: navigator,
              debugShowCheckedModeBanner: false,
              theme: value ? AppTheme.dark : AppTheme.light,
              locale: const Locale('zh', 'CN'),
              supportedLocales: const [Locale('zh', 'CN')],
              localizationsDelegates: [
                AppLocalizations.delegate,
                ...GlobalMaterialLocalizations.delegates,
              ],
              initialRoute: '/interaction',
              routes: {
                '/': (_) => const Scaffold(),
                '/interaction': (_) => const InteractionPage(),
              },
            ),
          ),
        ),
      ),
    );
    await settleImageWidgets(tester);
  }

  Future<void> open(WidgetTester tester) async {
    final row = find.byKey(const ValueKey('interaction-startup'));
    await tester.ensureVisible(row);
    await tester.pumpAndSettle();
    await tester.tap(row);
    await settleImageWidgets(tester);
  }

  Future<void> choose(WidgetTester tester, String value) async {
    final row = find.byKey(ValueKey('startup-$value'));
    await tester.ensureVisible(row);
    await tester.pumpAndSettle();
    await tester.tap(row);
    await tester.pump();
  }
}

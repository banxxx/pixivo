import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/app/theme/app_theme.dart';
import 'package:pixivo/features/artworks/application/artwork_account_scope.dart';
import 'package:pixivo/features/auth/application/auth_providers.dart';
import 'package:pixivo/features/novels/application/novel_reading_providers.dart';
import 'package:pixivo/features/settings/application/app_preferences_provider.dart';
import 'package:pixivo/features/settings/domain/app_preferences.dart';
import 'package:pixivo/features/settings/presentation/appearance_page.dart';
import 'package:pixivo/l10n/generated/app_localizations.dart';

import 'image_loading.dart';
import 'novel_fakes.dart';

class LanguagePreferencesFixture implements AppPreferencesRepository {
  AppPreferences value = const AppPreferences();
  bool failRead = false, failWrite = false;
  Completer<void>? readGate, writeGate;
  int writes = 0;
  @override
  Future<AppPreferences> read() async {
    await readGate?.future;
    if (failRead) throw StateError('synthetic read failure');
    return value;
  }

  @override
  Future<void> write(AppPreferences next) async {
    writes++;
    final fail = failWrite;
    await writeGate?.future;
    if (fail) throw StateError('synthetic write failure');
    value = next;
  }
}

class LanguageSheetHarness {
  var repo = LanguagePreferencesFixture();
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

  void replace(LanguagePreferencesFixture next) {
    repo = next;
    container.invalidate(appPreferencesRepositoryProvider);
  }

  Future<void> mount(WidgetTester tester) async {
    viewport(tester, const Size(390, 844));
    container = ProviderContainer(
      overrides: [
        appPreferencesRepositoryProvider.overrideWith((_) => repo),
        novelReadingRepositoryProvider.overrideWithValue(
          FakeNovelReadingRepository(),
        ),
        artworkAccountScopeProvider.overrideWithValue(
          const ArtworkAccountScope(
            accountScope: 'language-fixture',
            accountEpoch: 1,
          ),
        ),
        currentUserIdProvider.overrideWithValue(null),
      ],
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
            builder: (_, value, _) => MaterialApp(
              navigatorKey: navigator,
              debugShowCheckedModeBanner: false,
              theme: value ? AppTheme.dark : AppTheme.light,
              locale: const Locale('zh', 'CN'),
              supportedLocales: const [Locale('zh', 'CN')],
              localizationsDelegates: [
                AppLocalizations.delegate,
                ...GlobalMaterialLocalizations.delegates,
              ],
              initialRoute: '/appearance',
              routes: {
                '/': (_) => const Scaffold(),
                '/appearance': (_) => const AppearancePage(),
              },
            ),
          ),
        ),
      ),
    );
    await settleImageWidgets(tester);
  }

  Future<void> open(WidgetTester tester, {bool content = true}) async {
    final row = find.byKey(
      ValueKey(
        content
            ? 'appearance-content-language'
            : 'appearance-interface-language',
      ),
    );
    await tester.ensureVisible(row);
    await tester.pumpAndSettle();
    await tester.tap(row);
    await settleImageWidgets(tester);
  }

  Future<void> tap(WidgetTester tester, String key) async {
    final target = find.byKey(ValueKey(key));
    await tester.ensureVisible(target);
    await tester.pumpAndSettle();
    await tester.tap(target);
    await tester.pump();
  }
}

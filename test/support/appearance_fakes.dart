import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/app/theme/app_theme.dart';
import 'package:pixivo/features/artworks/application/artwork_account_scope.dart';
import 'package:pixivo/features/novels/application/novel_reading_providers.dart';
import 'package:pixivo/features/novels/domain/novel_reading.dart';
import 'package:pixivo/features/settings/application/app_preferences_provider.dart';
import 'package:pixivo/features/settings/application/viewing_preferences.dart';
import 'package:pixivo/features/settings/domain/app_preferences.dart';
import 'package:pixivo/features/settings/domain/viewing_preferences_repository.dart';
import 'package:pixivo/features/settings/presentation/appearance_page.dart';
import 'package:pixivo/l10n/generated/app_localizations.dart';

import 'image_loading.dart';
import 'novel_fakes.dart';
import 'settings_fakes.dart';

class AppearancePreferences extends SyntheticAppPreferences {
  bool failRead = false;
  int writes = 0;
  Completer<void>? writeGate;
  @override
  Future<AppPreferences> read() async {
    if (failRead) throw StateError('synthetic');
    return value;
  }

  @override
  Future<void> write(AppPreferences next) async {
    writes++;
    if (writeGate != null) await writeGate!.future;
    await super.write(next);
  }
}

class AppearanceReading extends FakeNovelReadingRepository {
  Completer<void>? writeGate;
  int writes = 0;
  @override
  Future<void> savePreferences(NovelReadingPreferences value) async {
    writes++;
    if (writeGate != null) await writeGate!.future;
    await super.savePreferences(value);
  }
}

class AppearanceViewing implements ViewingPreferencesRepository {
  bool value = false, failRead = false, failWrite = false;
  int writes = 0;
  @override
  Future<bool?> readImmersiveArtwork() async {
    if (failRead) throw StateError('synthetic');
    return value;
  }

  @override
  Future<void> writeImmersiveArtwork(bool next) async {
    writes++;
    if (failWrite) throw StateError('synthetic');
    value = next;
  }
}

class AppearanceFixture {
  final preferences = AppearancePreferences();
  final reading = AppearanceReading();
  final viewing = AppearanceViewing();
  var scope = const ArtworkAccountScope(
    accountScope: 'appearance-a',
    accountEpoch: 1,
  );
  late final ProviderContainer container = ProviderContainer(
    overrides: [
      appPreferencesRepositoryProvider.overrideWithValue(preferences),
      novelReadingRepositoryProvider.overrideWithValue(reading),
      viewingPreferencesRepositoryProvider.overrideWithValue(viewing),
      artworkAccountScopeProvider.overrideWith((_) => scope),
    ],
  );

  void changeAccount() {
    scope = const ArtworkAccountScope(
      accountScope: 'appearance-b',
      accountEpoch: 2,
    );
    container.invalidate(artworkAccountScopeProvider);
  }

  Widget app({GlobalKey? boundary}) => UncontrolledProviderScope(
    container: container,
    child: RepaintBoundary(
      key: boundary,
      child: Consumer(
        builder: (context, ref, _) {
          final p = ref.watch(appPreferencesProvider).value;
          return MaterialApp(
            debugShowCheckedModeBanner: false,
            theme: AppTheme.light,
            darkTheme: AppTheme.dark,
            themeMode: switch (p.appearance) {
              AppAppearance.system => ThemeMode.system,
              AppAppearance.light => ThemeMode.light,
              AppAppearance.dark => ThemeMode.dark,
            },
            locale: const Locale('zh', 'CN'),
            localizationsDelegates: [
              AppLocalizations.delegate,
              ...GlobalMaterialLocalizations.delegates,
            ],
            supportedLocales: const [Locale('zh', 'CN')],
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context).copyWith(
                disableAnimations:
                    p.motion == MotionPreference.reduce ||
                    p.motion == MotionPreference.system &&
                        MediaQuery.disableAnimationsOf(context),
              ),
              child: child!,
            ),
            initialRoute: '/appearance',
            routes: {
              '/': (_) => const Scaffold(),
              '/appearance': (_) => const AppearancePage(),
            },
          );
        },
      ),
    ),
  );

  Future<void> mount(
    WidgetTester tester, {
    Size size = const Size(390, 844),
    double scale = 1,
  }) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = size;
    tester.platformDispatcher.textScaleFactorTestValue = scale;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    addTearDown(() async {
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
      container.dispose();
    });
    await tester.pumpWidget(app());
    await settleImageWidgets(tester);
  }
}

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/app/router.dart';
import 'package:pixivo/app/theme/app_theme.dart';
import 'package:pixivo/core/images/image_cache_service_provider.dart';
import 'package:pixivo/features/artworks/application/artwork_account_scope.dart';
import 'package:pixivo/features/artworks/application/artwork_providers.dart';
import 'package:pixivo/features/artworks/data/demo_artwork_repository.dart';
import 'package:pixivo/features/auth/application/auth_providers.dart';
import 'package:pixivo/features/auth/application/auth_session_manager.dart';
import 'package:pixivo/features/auth/domain/session_collection.dart';
import 'package:pixivo/features/auth/presentation/login_recovery_feedback_host.dart';
import 'package:pixivo/features/discover/application/discovery_providers.dart';
import 'package:pixivo/features/content_control/application/content_control_providers.dart';
import 'package:pixivo/features/novels/application/novel_providers.dart';
import 'package:pixivo/features/novels/application/novel_reading_providers.dart';
import 'package:pixivo/features/settings/application/bookmark_preferences.dart';
import 'package:pixivo/features/settings/presentation/interaction_feedback_host.dart';
import 'package:pixivo/l10n/generated/app_localizations.dart';

import 'auth_fakes.dart';
import 'content_fakes.dart';
import 'image_loading.dart';
import 'main_discovery_fakes.dart';
import 'novel_detail_fakes.dart';
import 'novel_fakes.dart';

/// Real router and account lifecycle, with only memory data and fake images.
class LoginRecoveryFixture {
  LoginRecoveryFixture({
    MemorySessionStore? store,
    SyntheticAuthRepository? authRepository,
  }) : store =
           store ??
           MemorySessionStore(
             accounts: SessionCollection(
               accounts: [StoredAccount(id: 'synthetic-account')],
               activeId: 'synthetic-account',
             ),
           ),
       authRepository = authRepository ?? SyntheticAuthRepository();
  final MemorySessionStore store;
  final SyntheticAuthRepository authRepository;
  DetailRemote remote = DetailRemote();
  final preferences = DetailPreferenceStore();
  final images = DetailImages();
  final local = FakeNovelReadingRepository();
  final controls = SyntheticContentControls();
  final managers = <AuthSessionManager>[];
  late AuthSessionManager manager;
  late ProviderContainer container;
  late GoRouter router;
  String get route => router.routerDelegate.currentConfiguration.uri.path;

  AuthSessionManager createManager() {
    final value = AuthSessionManager(
      repository: authRepository,
      store: store,
      now: () => DateTime.utc(2026, 12, 4),
    );
    managers.add(value);
    return value;
  }

  Future<void> mount(
    WidgetTester t, {
    String route = '/novels/810001',
    bool dark = false,
    bool large = false,
    bool reduceMotion = false,
    GlobalKey? captureKey,
  }) async {
    t.view.devicePixelRatio = 1;
    t.view.physicalSize = large ? const Size(320, 568) : const Size(390, 844);
    t.view.padding = const FakeViewPadding(top: 44, bottom: 34);
    t.view.viewPadding = const FakeViewPadding(top: 44, bottom: 34);
    manager = createManager();
    await manager.initialize();
    container = ProviderContainer(
      overrides: [
        authSessionManagerProvider.overrideWith((ref) => manager),
        artworkAccountScopeProvider.overrideWith((ref) {
          final s = ref.watch(authStateProvider);
          return ArtworkAccountScope(
            accountScope: s.accountScope,
            accountEpoch: s.accountEpoch,
          );
        }),
        novelRepositoryProvider.overrideWith((ref) => remote),
        novelReadingRepositoryProvider.overrideWithValue(local),
        bookmarkPreferencesRepositoryProvider.overrideWithValue(preferences),
        imageCacheServiceProvider.overrideWithValue(images),
        artworkRepositoryProvider.overrideWithValue(DemoArtworkRepository()),
        discoveryRepositoryProvider.overrideWithValue(MainTags()),
        contentControlsRepositoryProvider.overrideWithValue(controls),
      ],
    );
    router = container.read(appRouterProvider)..go(route);
    await t.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp.router(
          debugShowCheckedModeBanner: false,
          theme: dark ? AppTheme.dark : AppTheme.light,
          routerConfig: router,
          locale: const Locale('zh'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: const [
            AppLocalizations.delegate,
            ...GlobalMaterialLocalizations.delegates,
          ],
          builder: (context, child) => RepaintBoundary(
            key: captureKey,
            child: MediaQuery(
              data: MediaQuery.of(context).copyWith(
                textScaler: TextScaler.linear(large ? 2 : 1),
                disableAnimations: reduceMotion,
              ),
              child: InteractionFeedbackHost(
                child: LoginRecoveryFeedbackHost(
                  location: () => this.route,
                  child: child!,
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await settleImageWidgets(t);
  }

  Future<void> dispose(WidgetTester t) async {
    await t.pumpWidget(const SizedBox.shrink());
    await t.pump();
    container.dispose();
    for (final value in managers) {
      value.dispose();
    }
    t.view.reset();
  }
}

Future<void> recoveryTap(WidgetTester t, String key) async {
  await t.ensureVisible(find.byKey(ValueKey(key)));
  await t.pumpAndSettle();
  await t.tap(find.byKey(ValueKey(key)));
  await settleImageWidgets(t);
}

Future<void> openLoginRecovery(WidgetTester t) =>
    recoveryTap(t, 'novel-top-bookmark');

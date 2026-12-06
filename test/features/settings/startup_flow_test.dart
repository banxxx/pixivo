import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/app/app.dart';
import 'package:pixivo/app/providers.dart'
    show artworkRepositoryOverride, discoveryRepositoryOverride;
import 'package:pixivo/app/router.dart';
import 'package:pixivo/core/config/app_data_mode.dart';
import 'package:pixivo/features/auth/application/auth_providers.dart';
import 'package:pixivo/features/auth/application/auth_session_manager.dart';
import 'package:pixivo/features/auth/domain/session_record.dart';
import 'package:pixivo/features/settings/application/app_preferences_provider.dart';
import 'package:pixivo/features/settings/application/interaction_preferences_provider.dart';
import 'package:pixivo/features/settings/domain/app_preferences.dart';
import 'package:pixivo/features/settings/domain/interaction_preferences.dart';

import '../../support/auth_fakes.dart';
import '../../support/image_loading.dart';

void main() {
  Future<ProviderContainer> mount(
    WidgetTester tester, {
    required _Preferences preferences,
    AuthSessionManager? auth,
    _Last? last,
    String? route,
  }) async {
    final c = ProviderContainer(
      overrides: [
        artworkRepositoryOverride,
        discoveryRepositoryOverride,
        appPreferencesRepositoryProvider.overrideWithValue(preferences),
        if (auth != null) ...[
          appDataModeProvider.overrideWithValue(AppDataMode.online),
          authSessionManagerProvider.overrideWithValue(auth),
        ],
        if (last != null) lastHomeRepositoryProvider.overrideWithValue(last),
      ],
    );
    addTearDown(c.dispose);
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    if (route != null) c.read(appRouterProvider).go(route);
    await tester.pumpWidget(
      UncontrolledProviderScope(container: c, child: const PixivoApp()),
    );
    await tester.pump();
    return c;
  }

  testWidgets(
    'pending startup restoration never replaces a received artwork link',
    (tester) async {
      final p = _Preferences()..pending = Completer<AppPreferences>();
      final c = await mount(tester, preferences: p);
      final router = c.read(appRouterProvider);
      expect(
        router.routerDelegate.currentConfiguration.last.matchedLocation,
        '/startup',
      );
      router.go('/artworks/1001');
      await tester.pump();
      p.pending!.complete(
        const AppPreferences(
          interaction: InteractionPreferences(
            startup: StartupDestination.profile,
          ),
        ),
      );
      await settleImageWidgets(tester);
      expect(
        router.routerDelegate.currentConfiguration.last.matchedLocation,
        '/artworks/1001',
      );
    },
  );

  testWidgets(
    'initial authentication restoration also preserves an explicit artwork link',
    (tester) async {
      final pending = Completer<SessionRecord?>();
      final auth = AuthSessionManager(
        repository: SyntheticAuthRepository(),
        store: MemorySessionStore(onRead: () => pending.future),
        now: () => DateTime.utc(2026, 12, 4),
      );
      addTearDown(auth.dispose);
      final c = await mount(
        tester,
        preferences: _Preferences(),
        auth: auth,
        route: '/artworks/1001',
      );
      pending.complete(syntheticSessionRecord());
      await settleImageWidgets(tester);
      expect(
        c
            .read(appRouterProvider)
            .routerDelegate
            .currentConfiguration
            .last
            .matchedLocation,
        '/artworks/1001',
      );
    },
  );

  testWidgets(
    'login precedes preferred root and guest continuation retains target',
    (tester) async {
      final auth = AuthSessionManager(
        repository: SyntheticAuthRepository(),
        store: MemorySessionStore(),
        now: () => DateTime.utc(2026, 12, 4),
      );
      addTearDown(auth.dispose);
      final p = _Preferences()
        ..value = const AppPreferences(
          interaction: InteractionPreferences(
            startup: StartupDestination.manga,
          ),
        );
      final c = await mount(tester, preferences: p, auth: auth);
      await settleImageWidgets(tester);
      final router = c.read(appRouterProvider);
      expect(
        router.routerDelegate.currentConfiguration.last.matchedLocation,
        '/login',
      );
      await auth.useGuest();
      await settleImageWidgets(tester);
      expect(
        router.routerDelegate.currentConfiguration.uri.toString(),
        '/home?category=manga',
      );
    },
  );

  testWidgets(
    'last home waits for root restore and malformed or failed restore falls home',
    (tester) async {
      final p = _Preferences()
        ..value = const AppPreferences(
          interaction: InteractionPreferences(
            startup: StartupDestination.lastHome,
          ),
        );
      final last = _Last()..pending = Completer<StartupDestination?>();
      final c = await mount(tester, preferences: p, last: last);
      await tester.pump();
      expect(
        c
            .read(appRouterProvider)
            .routerDelegate
            .currentConfiguration
            .last
            .matchedLocation,
        '/startup',
      );
      last.pending!.complete(StartupDestination.animation);
      await settleImageWidgets(tester);
      expect(
        c
            .read(appRouterProvider)
            .routerDelegate
            .currentConfiguration
            .uri
            .toString(),
        '/home?category=animation',
      );
    },
  );

  testWidgets(
    'failed settings restore falls back without overwriting preferences',
    (tester) async {
      final p = _Preferences()..failRead = true;
      final c = await mount(tester, preferences: p);
      await settleImageWidgets(tester);
      expect(
        c.read(appRouterProvider).routerDelegate.currentConfiguration.uri.path,
        '/home',
      );
      expect(c.read(appPreferencesProvider).restoreFailed, true);
      expect(p.writes, 0);
    },
  );
}

class _Preferences implements AppPreferencesRepository {
  AppPreferences value = const AppPreferences();
  Completer<AppPreferences>? pending;
  bool failRead = false;
  int writes = 0;
  @override
  Future<AppPreferences> read() async {
    if (failRead) throw StateError('synthetic');
    return pending?.future ?? value;
  }

  @override
  Future<void> write(AppPreferences v) async {
    writes++;
    value = v;
  }
}

class _Last implements LastHomeRepository {
  Completer<StartupDestination?>? pending;
  @override
  Future<StartupDestination?> read() async => pending?.future;
  @override
  Future<void> write(StartupDestination d) async {}
}

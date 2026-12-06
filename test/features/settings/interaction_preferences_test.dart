import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/app/router.dart';
import 'package:pixivo/app/widgets/startup_page.dart';
import 'package:pixivo/features/settings/application/app_preferences_provider.dart';
import 'package:pixivo/features/settings/application/bookmark_preferences.dart';
import 'package:pixivo/features/settings/application/interaction_preferences_provider.dart';
import 'package:pixivo/features/settings/data/app_preferences_repository.dart';
import 'package:pixivo/features/settings/domain/app_preferences.dart';
import 'package:pixivo/features/settings/domain/interaction_preferences.dart';
import 'package:pixivo/features/artworks/application/artwork_account_scope.dart';
import 'package:pixivo/features/artworks/domain/bookmark_visibility.dart';
import 'package:pixivo/shared/widgets/app_switch.dart';

import '../../support/settings_flow.dart';
import '../../support/settings_fakes.dart';
import '../../support/image_loading.dart';

void main() {
  test('new defaults and legacy account range migration are explicit', () {
    expect(
      const AppPreferences().interaction.bookmarkRange,
      DefaultBookmarkRange.public,
    );
    for (final version in [1, 2]) {
      final old = StoredAppPreferences.decode('{"version":$version}');
      expect(old.interaction.bookmarkRange, DefaultBookmarkRange.lastUsed);
    }
    for (final d in StartupDestination.values) {
      final value = AppPreferences(
        interaction: InteractionPreferences(
          startup: d,
          bookmarkRange: DefaultBookmarkRange.private,
          directBookmark: false,
          bookmarkNotice: false,
          likeHaptics: false,
          bookmarkHaptics: false,
        ),
      );
      expect(
        StoredAppPreferences.encode(
          StoredAppPreferences.decode(StoredAppPreferences.encode(value)),
        ),
        StoredAppPreferences.encode(value),
      );
    }
    expect(
      () => StoredAppPreferences.decode(
        '{"version":2,"interaction":{"bookmarkRange":"invalid"}}',
      ),
      throwsFormatException,
    );
    expect(
      () => StoredAppPreferences.decode(
        '{"version":2,"interaction":{"directBookmark":"true"}}',
      ),
      throwsFormatException,
    );
  });

  test('last home accepts roots and categories only', () async {
    final repo = _LastHome();
    final c = ProviderContainer(
      overrides: [lastHomeRepositoryProvider.overrideWithValue(repo)],
    );
    addTearDown(c.dispose);
    final controller = c.read(lastHomeProvider.notifier);
    await Future<void>.delayed(Duration.zero);
    for (final path in [
      '/artworks/123',
      '/settings',
      '/home?category=novel&private=yes',
      '/profile?draft=yes',
      'https://example.com/home',
      '/home?category=invalid',
      '/home#secret',
    ]) {
      controller.remember(path);
      expect(safeStartupContinuation(path), '/home');
    }
    expect(repo.writes, isEmpty);
    controller.remember('/home?category=manga');
    controller.remember('/discover');
    await Future<void>.delayed(Duration.zero);
    expect(repo.writes, [
      StartupDestination.manga,
      StartupDestination.discover,
    ]);
    expect(c.read(lastHomeProvider).asData!.value, StartupDestination.discover);
  });

  test('late restore cannot overwrite a newly visited root', () async {
    final repo = _LastHome()..pending = Completer<StartupDestination?>();
    final c = ProviderContainer(
      overrides: [lastHomeRepositoryProvider.overrideWithValue(repo)],
    );
    addTearDown(c.dispose);
    c.read(lastHomeProvider.notifier).remember('/profile');
    await Future<void>.delayed(Duration.zero);
    repo.pending!.complete(StartupDestination.manga);
    await Future<void>.delayed(Duration.zero);
    expect(c.read(lastHomeProvider).asData!.value, StartupDestination.profile);
    expect(repo.writes, [StartupDestination.profile]);
  });

  test(
    'rapid root changes serialize even when returning to the persisted root',
    () async {
      final repo = _LastHome()..writeGate = Completer<void>();
      final c = ProviderContainer(
        overrides: [lastHomeRepositoryProvider.overrideWithValue(repo)],
      );
      addTearDown(c.dispose);
      final controller = c.read(lastHomeProvider.notifier);
      await Future<void>.delayed(Duration.zero);
      controller.remember('/profile');
      controller.remember('/home');
      expect(
        c.read(lastHomeProvider).asData!.value,
        StartupDestination.recommended,
      );
      repo.writeGate!.complete();
      await Future<void>.delayed(Duration.zero);
      expect(repo.writes, [
        StartupDestination.profile,
        StartupDestination.recommended,
      ]);
    },
  );

  test(
    'last-used range stays account scoped while settings stay app scoped',
    () async {
      final c = ProviderContainer(
        overrides: [
          artworkAccountScopeProvider.overrideWithValue(
            const ArtworkAccountScope(
              accountScope: 'synthetic-one',
              accountEpoch: 1,
            ),
          ),
        ],
      );
      addTearDown(c.dispose);
      await c
          .read(appPreferencesProvider.notifier)
          .update(
            const AppPreferences(
              interaction: InteractionPreferences(
                bookmarkRange: DefaultBookmarkRange.lastUsed,
              ),
            ),
          );
      await c
          .read(bookmarkPreferencesProvider.notifier)
          .setVisibility(BookmarkVisibility.private);
      expect(
        c.read(effectiveBookmarkVisibilityProvider),
        BookmarkVisibility.private,
      );
      c.updateOverrides([
        artworkAccountScopeProvider.overrideWithValue(
          const ArtworkAccountScope(
            accountScope: 'synthetic-two',
            accountEpoch: 2,
          ),
        ),
      ]);
      expect(c.read(effectiveBookmarkVisibilityProvider), null);
      expect(
        c.read(interactionPreferencesProvider).bookmarkRange,
        DefaultBookmarkRange.lastUsed,
      );
    },
  );

  testWidgets(
    'O13 failure restores confirmed value and explicit retry succeeds',
    (tester) async {
      final repo = SyntheticAppPreferences();
      final c = await mountSettingsApp(
        tester,
        preferences: repo,
        size: const Size(390, 900),
      );
      c.read(appRouterProvider).push('/settings/interaction');
      await settleImageWidgets(tester);
      repo.fail = true;
      await tester.tap(find.byKey(const ValueKey('interaction-direct')));
      await settleImageWidgets(tester);
      expect(find.text('设置未保存，已恢复原值'), findsOneWidget);
      expect(repo.value.interaction.directBookmark, true);
      expect(
        tester
            .widget<AppSwitch>(
              find.descendant(
                of: find.byKey(const ValueKey('interaction-direct')),
                matching: find.byType(AppSwitch),
              ),
            )
            .value,
        true,
      );
      repo.fail = false;
      await tester.tap(find.text('重试'));
      await settleImageWidgets(tester);
      expect(repo.value.interaction.directBookmark, false);
      expect(find.text('设置未保存，已恢复原值'), findsNothing);
    },
  );

  testWidgets(
    'startup sheet cancels without saving and commits one selection',
    (tester) async {
      final repo = SyntheticAppPreferences();
      final c = await mountSettingsApp(tester, preferences: repo);
      c.read(appRouterProvider).push('/settings/interaction');
      await settleImageWidgets(tester);
      await tester.tap(find.byKey(const ValueKey('interaction-startup')));
      await settleImageWidgets(tester);
      expect(find.byKey(const ValueKey('startup-sheet')), findsOneWidget);
      await tester.tap(find.byTooltip('关闭'));
      await settleImageWidgets(tester);
      expect(repo.value.interaction.startup, StartupDestination.recommended);
      await tester.tap(find.byKey(const ValueKey('interaction-startup')));
      await settleImageWidgets(tester);
      await tester.tap(find.byKey(const ValueKey('startup-manga')));
      await settleImageWidgets(tester);
      expect(repo.value.interaction.startup, StartupDestination.manga);
      expect(find.byKey(const ValueKey('startup-sheet')), findsNothing);
      expect(
        c
            .read(appRouterProvider)
            .routerDelegate
            .currentConfiguration
            .last
            .matchedLocation,
        '/settings/interaction',
      );
    },
  );

  for (final d in StartupDestination.values.where(
    (v) => v != StartupDestination.lastHome,
  )) {
    testWidgets(
      'cold start selects ${d.name} and background resume keeps current route',
      (tester) async {
        final repo = SyntheticAppPreferences()
          ..value = AppPreferences(
            interaction: InteractionPreferences(startup: d),
          );
        final c = await mountSettingsApp(tester, preferences: repo);
        final router = c.read(appRouterProvider);
        expect(
          router.routeInformationProvider.value.uri.toString(),
          d.location,
        );
        router.push('/settings/interaction');
        await settleImageWidgets(tester);
        tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
        tester.binding.handleAppLifecycleStateChanged(
          AppLifecycleState.resumed,
        );
        await settleImageWidgets(tester);
        expect(
          router.routerDelegate.currentConfiguration.last.matchedLocation,
          '/settings/interaction',
        );
      },
    );
  }

  testWidgets('large text keeps settings and sheet usable on small screens', (
    tester,
  ) async {
    final c = await mountSettingsApp(
      tester,
      size: const Size(320, 568),
      scale: 2,
    );
    c.read(appRouterProvider).push('/settings/interaction');
    await settleImageWidgets(tester);
    await tester.tap(find.byKey(const ValueKey('interaction-startup')));
    await settleImageWidgets(tester);
    await tester.ensureVisible(find.byKey(const ValueKey('startup-lastHome')));
    await tester.tap(find.byKey(const ValueKey('startup-lastHome')));
    await settleImageWidgets(tester);
    expect(tester.takeException(), isNull);
  });
}

class _LastHome implements LastHomeRepository {
  final writes = <StartupDestination>[];
  Completer<StartupDestination?>? pending;
  Completer<void>? writeGate;
  @override
  Future<StartupDestination?> read() async => pending?.future;
  @override
  Future<void> write(StartupDestination value) async {
    await writeGate?.future;
    writes.add(value);
  }
}

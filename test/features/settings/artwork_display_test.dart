import 'dart:async';
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/app/router.dart';
import 'package:pixivo/features/artworks/application/artwork_feed_controller.dart';
import 'package:pixivo/features/artworks/domain/feed_query.dart';
import 'package:pixivo/features/settings/application/app_preferences_provider.dart';
import 'package:pixivo/features/settings/data/app_preferences_repository.dart';
import 'package:pixivo/features/settings/domain/app_preferences.dart';
import 'package:pixivo/features/settings/domain/artwork_display_preferences.dart';
import 'package:pixivo/shared/widgets/app_segmented_control.dart';
import 'package:pixivo/shared/widgets/app_switch.dart';

import '../../support/image_loading.dart';
import '../../support/settings_fakes.dart';
import '../../support/settings_flow.dart';

void main() {
  test(
    'old records and malformed cosmetic fields retain safe display defaults',
    () {
      for (final version in [1, 2]) {
        final value = StoredAppPreferences.decode(
          jsonEncode({'version': version}),
        );
        expect(value.artworkDisplay.compactColumns, 2);
        expect(value.artworkDisplay.expandedColumns, 4);
        expect(value.artworkDisplay.pureImages, false);
      }
      final value = StoredAppPreferences.decode(
        jsonEncode({
          'version': 2,
          'privacyMode': true,
          'artworkDisplay': {
            'compactColumns': 0,
            'expandedColumns': 3,
            'pureImages': 'false',
            'showTitle': false,
            'infoPosition': 'future',
            'typePosition': 'inside',
          },
        }),
      );
      expect(value.privacyMode, true);
      expect(value.artworkDisplay.compactColumns, 2);
      expect(value.artworkDisplay.expandedColumns, 3);
      expect(value.artworkDisplay.showTitle, false);
      expect(value.artworkDisplay.infoPosition, ArtworkInfoPosition.below);
      expect(value.artworkDisplay.typePosition, ArtworkTypePosition.inside);
      expect(
        () =>
            StoredAppPreferences.decode('{"version":2,"privacyMode":"false"}'),
        throwsFormatException,
      );
    },
  );

  test(
    'all display selections round-trip without changing other preferences',
    () {
      const p = AppPreferences(
        privacyMode: true,
        cellularPreload: true,
        artworkDisplay: ArtworkDisplayPreferences(
          compactColumns: 3,
          expandedColumns: 5,
          pureImages: true,
          showTitle: false,
          showAuthor: false,
          showBookmark: false,
          infoPosition: ArtworkInfoPosition.inside,
          typePosition: ArtworkTypePosition.hidden,
        ),
      );
      final restored = StoredAppPreferences.decode(
        StoredAppPreferences.encode(p),
      );
      expect(
        StoredAppPreferences.encode(restored),
        StoredAppPreferences.encode(p),
      );
      expect(
        restored.copyWith(appearance: AppAppearance.dark).artworkDisplay,
        same(restored.artworkDisplay),
      );
    },
  );

  test('layout uses window breakpoint and reduces effective columns only', () {
    const p = ArtworkDisplayPreferences(compactColumns: 3, expandedColumns: 5);
    expect(p.preferredColumns(599), 3);
    expect(p.preferredColumns(600), 5);
    expect(
      p.effectiveColumns(windowWidth: 390, availableWidth: 358, textScale: 1),
      3,
    );
    expect(
      p.effectiveColumns(windowWidth: 390, availableWidth: 358, textScale: 2),
      1,
    );
    expect(
      p.effectiveColumns(windowWidth: 1024, availableWidth: 992, textScale: 1),
      5,
    );
    expect(
      p.effectiveColumns(windowWidth: 600, availableWidth: 568, textScale: 3),
      1,
    );
    expect(p.compactColumns, 3);
    expect(p.expandedColumns, 5);
  });

  test(
    'pending and failed saves never publish unconfirmed display settings',
    () async {
      final repo = _DeferredPreferences();
      final c = ProviderContainer(
        overrides: [appPreferencesRepositoryProvider.overrideWithValue(repo)],
      );
      addTearDown(c.dispose);
      c.read(appPreferencesProvider);
      await Future<void>.delayed(Duration.zero);
      repo.pending = Completer<void>();
      final next = c
          .read(appPreferencesProvider)
          .value
          .copyWith(
            artworkDisplay: const ArtworkDisplayPreferences(pureImages: true),
          );
      final saving = c.read(appPreferencesProvider.notifier).update(next);
      expect(c.read(artworkDisplayPreferencesProvider).pureImages, false);
      expect(c.read(appPreferencesProvider).busy, true);
      repo.pending!.completeError(StateError('synthetic save failure'));
      expect(await saving, false);
      expect(c.read(artworkDisplayPreferencesProvider).pureImages, false);
      repo.pending = null;
      expect(await c.read(appPreferencesProvider.notifier).update(next), true);
      c.invalidate(appPreferencesProvider);
      c.read(appPreferencesProvider);
      await Future<void>.delayed(Duration.zero);
      expect(c.read(artworkDisplayPreferencesProvider).pureImages, true);
    },
  );

  testWidgets(
    'phone and tablet selections persist separately and pure mode preserves options',
    (tester) async {
      final repo = SyntheticAppPreferences();
      final c = await mountSettingsApp(tester, preferences: repo);
      final feed = c.read(artworkFeedProvider(const FeedQuery.recommended()));
      c.read(appRouterProvider).push('/settings');
      await settleImageWidgets(tester);
      await tapSettingsText(tester, '作品展示');
      await tapSettingsText(tester, '3 列');
      expect(repo.value.artworkDisplay.compactColumns, 3);
      tester.view.physicalSize = const Size(1024, 1024);
      await tester.pumpAndSettle();
      await tapSettingsText(tester, '5 列');
      expect(repo.value.artworkDisplay.expandedColumns, 5);
      tester.view.physicalSize = const Size(390, 1101);
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<AppSegmentedControl<int>>(
              find.byType(AppSegmentedControl<int>),
            )
            .value,
        3,
      );
      final title = _toggle('display-title');
      await tester.tap(title);
      await tester.pumpAndSettle();
      await tester.tap(_toggle('display-pure'));
      await tester.pumpAndSettle();
      expect(tester.widget<AppSwitch>(title).value, false);
      expect(tester.widget<AppSwitch>(title).onChanged, isNull);
      expect(find.text('纯图模式下隐藏'), findsNWidgets(3));
      expect(repo.value.artworkDisplay.showAuthor, true);
      await tester.tap(_toggle('display-pure'));
      await tester.pumpAndSettle();
      expect(tester.widget<AppSwitch>(title).value, false);
      expect(tester.widget<AppSwitch>(title).onChanged, isNotNull);
      expect(repo.value.artworkDisplay.showAuthor, true);
      expect(tester.takeException(), isNull);
      expect(
        c.read(artworkFeedProvider(const FeedQuery.recommended())),
        same(feed),
      );
    },
  );

  testWidgets(
    'save failure keeps selection and compact segments reflow at 200 percent',
    (tester) async {
      final repo = SyntheticAppPreferences();
      final c = await mountSettingsApp(
        tester,
        preferences: repo,
        size: const Size(320, 760),
        scale: 2,
      );
      c.read(appRouterProvider).push('/settings/display');
      await settleImageWidgets(tester);
      repo.fail = true;
      await tapSettingsText(tester, '3 列');
      expect(repo.value.artworkDisplay.compactColumns, 2);
      expect(
        tester
            .widget<AppSegmentedControl<int>>(
              find.byType(AppSegmentedControl<int>),
            )
            .value,
        2,
      );
      repo.fail = false;
      await tapSettingsText(tester, '3 列');
      expect(repo.value.artworkDisplay.compactColumns, 3);
      expect(find.textContaining('当前字号下显示 1 列'), findsOneWidget);
      await tester.ensureVisible(
        find.byKey(const ValueKey('display-type-position')),
      );
      await tester.pumpAndSettle();
      final buttons = find.descendant(
        of: find.byKey(const ValueKey('display-type-position')),
        matching: find.byType(TextButton),
      );
      expect(buttons, findsNWidgets(3));
      for (final button in buttons.evaluate()) {
        expect(
          (button.findRenderObject()! as RenderBox).size.height,
          greaterThanOrEqualTo(48),
        );
      }
      expect(tester.takeException(), isNull);
    },
  );
}

Finder _toggle(String key) => find.descendant(
  of: find.byKey(ValueKey(key)),
  matching: find.byType(AppSwitch),
);

class _DeferredPreferences implements AppPreferencesRepository {
  AppPreferences value = const AppPreferences();
  Completer<void>? pending;
  @override
  Future<AppPreferences> read() async => value;
  @override
  Future<void> write(AppPreferences next) async {
    await pending?.future;
    value = next;
  }
}

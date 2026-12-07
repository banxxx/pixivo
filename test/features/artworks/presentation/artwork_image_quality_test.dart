import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/app/theme/app_theme.dart';
import 'package:pixivo/features/artworks/application/artwork_account_scope.dart';
import 'package:pixivo/features/artworks/domain/artist.dart';
import 'package:pixivo/features/artworks/domain/artwork.dart';
import 'package:pixivo/features/artworks/domain/artwork_page.dart';
import 'package:pixivo/features/artworks/domain/image_variants.dart';
import 'package:pixivo/features/artworks/presentation/widgets/artwork_image.dart';
import 'package:pixivo/features/content_control/application/content_control_providers.dart';
import 'package:pixivo/features/content_control/domain/content_controls.dart';
import 'package:pixivo/features/settings/application/app_preferences_provider.dart';
import 'package:pixivo/features/settings/data/app_preferences_repository.dart';
import 'package:pixivo/features/settings/domain/app_preferences.dart';
import 'package:pixivo/l10n/generated/app_localizations.dart';
import 'package:pixivo/shared/widgets/app_image.dart';

import '../../../support/content_fakes.dart';
import '../../../support/image_loading.dart';

final medium = Uri.parse('https://images.example.invalid/medium.png');
final large = Uri.parse('https://images.example.invalid/large.png');
final original = Uri.parse('https://images.example.invalid/original.png');
final variants = ImageVariants(
  medium: medium,
  large: large,
  original: original,
);
Artwork work(String id, {bool sensitive = false}) => Artwork(
  id: id,
  title: '合成作品',
  artist: const Artist(id: 'synthetic', name: '合成'),
  images: variants,
  ageRestriction: sensitive ? 1 : 0,
);

class _DelayedPreferences implements AppPreferencesRepository {
  final pending = Completer<AppPreferences>();
  @override
  Future<AppPreferences> read() => pending.future;
  @override
  Future<void> write(AppPreferences value) async {}
}

Future<void> mount(
  WidgetTester tester,
  ProviderContainer container,
  ArtworkImage child,
) async {
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: MaterialApp(
        theme: AppTheme.light,
        localizationsDelegates: [
          AppLocalizations.delegate,
          ...GlobalMaterialLocalizations.delegates,
        ],
        supportedLocales: const [Locale('zh', 'CN')],
        home: Scaffold(body: SizedBox(width: 200, height: 200, child: child)),
      ),
    ),
  );
  await settleImageWidgets(tester);
}

void main() {
  test(
    'adaptive round trips and old standard/high values retain their meaning',
    () {
      for (final value in ListImageQuality.values) {
        expect(
          StoredAppPreferences.decode(
            StoredAppPreferences.encode(AppPreferences(listQuality: value)),
          ).listQuality,
          value,
        );
      }
      expect(
        StoredAppPreferences.decode('{"version":1}').listQuality,
        ListImageQuality.medium,
      );
      expect(
        StoredAppPreferences.decode('{"version":2,"listQuality":"large"}')
            .listQuality,
        ListImageQuality.large,
      );
      expect(
        () => StoredAppPreferences.decode(
          '{"version":2,"listQuality":"invalid"}',
        ),
        throwsFormatException,
      );
    },
  );

  for (final network in NetworkAccess.values) {
    testWidgets('adaptive uses a preview at $network, both flow and detail', (
      tester,
    ) async {
      final c = ProviderContainer(
        overrides: [
          networkAccessProvider.overrideWith((_) => Stream.value(network)),
          contentControlsRepositoryProvider.overrideWithValue(
            SyntheticContentControls(),
          ),
        ],
      );
      addTearDown(c.dispose);
      await c
          .read(appPreferencesProvider.notifier)
          .update(const AppPreferences(listQuality: ListImageQuality.adaptive));
      for (final usage in [
        ArtworkImageUsage.thumbnail,
        ArtworkImageUsage.detail,
      ]) {
        await mount(
          tester,
          c,
          ArtworkImage(artwork: work('one'), usage: usage),
        );
        expect(
          tester.widget<AppImage>(find.byType(AppImage)).uri,
          network == NetworkAccess.wifi || network == NetworkAccess.other
              ? large
              : medium,
        );
      }
    });
  }

  testWidgets(
    'changing quality or network preserves mounted URI until identity changes',
    (tester) async {
      final changes = StreamController<NetworkAccess>();
      final c = ProviderContainer(
        overrides: [
          networkAccessProvider.overrideWith((_) async* {
            yield NetworkAccess.wifi;
            yield* changes.stream;
          }),
          contentControlsRepositoryProvider.overrideWithValue(
            SyntheticContentControls(),
          ),
        ],
      );
      addTearDown(() async {
        c.dispose();
        await changes.close();
      });
      await c
          .read(appPreferencesProvider.notifier)
          .update(const AppPreferences(listQuality: ListImageQuality.adaptive));
      await mount(tester, c, ArtworkImage(artwork: work('one')));
      expect(tester.widget<AppImage>(find.byType(AppImage)).uri, large);
      changes.add(NetworkAccess.cellular);
      await tester.pump();
      expect(tester.widget<AppImage>(find.byType(AppImage)).uri, large);
      await c
          .read(appPreferencesProvider.notifier)
          .update(const AppPreferences());
      await tester.pump();
      expect(tester.widget<AppImage>(find.byType(AppImage)).uri, large);
      await mount(tester, c, ArtworkImage(artwork: work('two')));
      expect(tester.widget<AppImage>(find.byType(AppImage)).uri, medium);
      await c
          .read(appPreferencesProvider.notifier)
          .update(const AppPreferences(listQuality: ListImageQuality.large));
      await mount(
        tester,
        c,
        ArtworkImage(
          artwork: work('two'),
          page: ArtworkPage(index: 1, images: variants),
        ),
      );
      expect(tester.widget<AppImage>(find.byType(AppImage)).uri, large);
    },
  );

  testWidgets(
    'explicit originals ignore quality, account changes re-evaluate preview',
    (tester) async {
      var scope = const ArtworkAccountScope(
        accountScope: 'synthetic-a',
        accountEpoch: 1,
      );
      final c = ProviderContainer(
        overrides: [
          artworkAccountScopeProvider.overrideWith((_) => scope),
          contentControlsRepositoryProvider.overrideWithValue(
            SyntheticContentControls(),
          ),
        ],
      );
      addTearDown(c.dispose);
      await mount(
        tester,
        c,
        ArtworkImage(artwork: work('one'), usage: ArtworkImageUsage.original),
      );
      expect(tester.widget<AppImage>(find.byType(AppImage)).uri, original);
      await mount(tester, c, ArtworkImage(artwork: work('one')));
      expect(tester.widget<AppImage>(find.byType(AppImage)).uri, medium);
      await c
          .read(appPreferencesProvider.notifier)
          .update(const AppPreferences(listQuality: ListImageQuality.large));
      scope = const ArtworkAccountScope(
        accountScope: 'synthetic-b',
        accountEpoch: 2,
      );
      c.invalidate(artworkAccountScopeProvider);
      await settleImageWidgets(tester);
      expect(tester.widget<AppImage>(find.byType(AppImage)).uri, large);
    },
  );

  testWidgets(
    'restoration and content gate defer quality selection until first load',
    (tester) async {
      final preferences = _DelayedPreferences();
      final c = ProviderContainer(
        overrides: [
          appPreferencesRepositoryProvider.overrideWithValue(preferences),
          contentControlsRepositoryProvider.overrideWithValue(
            SyntheticContentControls()
              ..value = LocalContentControls(confirmSensitive: true),
          ),
        ],
      );
      addTearDown(c.dispose);
      await mount(tester, c, ArtworkImage(artwork: work('one')));
      expect(tester.widget<AppImage>(find.byType(AppImage)).uri, isNull);
      preferences.pending.complete(
        const AppPreferences(listQuality: ListImageQuality.large),
      );
      await settleImageWidgets(tester);
      expect(tester.widget<AppImage>(find.byType(AppImage)).uri, large);
      await mount(
        tester,
        c,
        ArtworkImage(artwork: work('two', sensitive: true)),
      );
      expect(find.byType(AppImage), findsNothing);
      await c
          .read(appPreferencesProvider.notifier)
          .update(const AppPreferences());
      await tester.tap(find.byKey(const ValueKey('content-reveal-two')));
      await settleImageWidgets(tester);
      expect(find.byType(AppImage), findsNothing);
      await tester.tap(find.byKey(const ValueKey('sensitive-continue')));
      await settleImageWidgets(tester);
      expect(tester.widget<AppImage>(find.byType(AppImage)).uri, medium);
    },
  );
}

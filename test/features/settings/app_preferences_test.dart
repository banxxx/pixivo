import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pixivo/features/settings/application/app_preferences_provider.dart';
import 'package:pixivo/features/settings/data/app_preferences_repository.dart';
import 'package:pixivo/features/settings/domain/app_preferences.dart';
import 'package:pixivo/features/settings/domain/theme_preferences.dart';
import 'package:pixivo/app/providers.dart';
import 'package:pixivo/core/network/api_session.dart';
import 'package:pixivo/core/network/cancellation_signal.dart';
import 'package:pixivo/features/auth/data/pixiv_auth_configuration.dart';

final class _SyntheticSession implements ApiSessionSource {
  @override
  final current = ApiSession(
    accountScope: 'synthetic-settings',
    accountEpoch: 1,
    accessToken: 'synthetic-placeholder',
  );
}

class FakeAppPreferences implements AppPreferencesRepository {
  AppPreferences value = const AppPreferences();
  bool failRead = false, failWrite = false;
  Completer<AppPreferences>? pending;
  int writes = 0;
  @override
  Future<AppPreferences> read() async {
    if (failRead) throw StateError('synthetic');
    return pending?.future ?? value;
  }

  @override
  Future<void> write(AppPreferences next) async {
    writes++;
    if (failWrite) throw StateError('synthetic');
    value = next;
  }
}

Future<void> flush() async {
  for (var i = 0; i < 8; i++) {
    await Future<void>.delayed(Duration.zero);
  }
}

void main() {
  test('content language rebuilds and closes old API client while appearance preserves it', () async {
    final source = _SyntheticSession();
    final c = ProviderContainer(
      overrides: [
        apiSessionSourceProvider.overrideWithValue(source),
        pixivAuthConfigurationProvider.overrideWithValue(
          const PixivAuthConfiguration(
            clientId: 'placeholder',
            clientSecret: 'placeholder',
          ),
        ),
      ],
    );
    addTearDown(c.dispose);
    final sub = c.listen(pixivApiClientProvider, (_, _) {});
    addTearDown(sub.close);
    final original = c.read(pixivApiClientProvider);
    expect(original.requireSession(), same(source.current));
    await c
        .read(appPreferencesProvider.notifier)
        .update(const AppPreferences(appearance: AppAppearance.dark));
    expect(c.read(pixivApiClientProvider), same(original));
    await c
        .read(appPreferencesProvider.notifier)
        .update(
          const AppPreferences(theme: ThemePreferences(accentArgb: 0xff7e335f)),
        );
    expect(c.read(pixivApiClientProvider), same(original));
    await c
        .read(appPreferencesProvider.notifier)
        .update(
          const AppPreferences(contentLanguage: ContentLanguage.japanese),
        );
    final next = c.read(pixivApiClientProvider);
    expect(next, isNot(same(original)));
    expect(original.requireSession, throwsA(isA<RequestCancelled>()));
    expect(next.requireSession(), same(source.current));
  });
  test('app preferences round trip all persisted fields', () {
    const value = AppPreferences(
      appearance: AppAppearance.dark,
      motion: MotionPreference.reduce,
      followSystemLanguage: true,
      contentLanguage: ContentLanguage.japanese,
      listQuality: ListImageQuality.large,
      cellularPreload: true,
      autoplay: AnimationAutoplay.wifi,
    );
    final saved = StoredAppPreferences.decode(
      StoredAppPreferences.encode(value),
    );
    expect(saved.appearance, AppAppearance.dark);
    expect(saved.motion, MotionPreference.reduce);
    expect(saved.followSystemLanguage, true);
    expect(saved.acceptLanguage, 'ja');
    expect(saved.listQuality, ListImageQuality.large);
    expect(saved.cellularPreload, true);
    expect(saved.autoplay, AnimationAutoplay.wifi);
  });
  for (final raw in [
    '{}',
    '{"version":99}',
    'null',
    'broken',
    StoredAppPreferences.encode(const AppPreferences())
        .replaceFirst('"medium"', '"unsupported"'),
  ]) {
    test(
      'malformed or future preference remains an error: $raw',
      () => expect(
        () => StoredAppPreferences.decode(raw),
        throwsA(isA<FormatException>()),
      ),
    );
  }
  test('restores and saves across controller reconstruction', () async {
    final repo = FakeAppPreferences();
    final c = ProviderContainer(
      overrides: [appPreferencesRepositoryProvider.overrideWithValue(repo)],
    );
    addTearDown(c.dispose);
    c.read(appPreferencesProvider);
    await flush();
    expect(
      await c
          .read(appPreferencesProvider.notifier)
          .update(const AppPreferences(appearance: AppAppearance.dark)),
      true,
    );
    c.invalidate(appPreferencesProvider);
    c.read(appPreferencesProvider);
    await flush();
    expect(c.read(appPreferencesProvider).value.appearance, AppAppearance.dark);
  });
  test('failed save retains confirmed settings and allows retry', () async {
    final repo = FakeAppPreferences()..failWrite = true;
    final c = ProviderContainer(
      overrides: [appPreferencesRepositoryProvider.overrideWithValue(repo)],
    );
    addTearDown(c.dispose);
    c.read(appPreferencesProvider);
    await flush();
    expect(
      await c
          .read(appPreferencesProvider.notifier)
          .update(const AppPreferences(appearance: AppAppearance.dark)),
      false,
    );
    expect(
      c.read(appPreferencesProvider).value.appearance,
      AppAppearance.system,
    );
    expect(c.read(appPreferencesProvider).error, isNotNull);
    repo.failWrite = false;
    expect(
      await c
          .read(appPreferencesProvider.notifier)
          .update(const AppPreferences(appearance: AppAppearance.dark)),
      true,
    );
  });
  test('failed restore cannot overwrite preserved settings', () async {
    final repo = FakeAppPreferences()..failRead = true;
    final c = ProviderContainer(
      overrides: [appPreferencesRepositoryProvider.overrideWithValue(repo)],
    );
    addTearDown(c.dispose);
    c.read(appPreferencesProvider);
    await flush();
    expect(c.read(appPreferencesProvider).restoreFailed, true);
    expect(
      await c
          .read(appPreferencesProvider.notifier)
          .update(const AppPreferences()),
      false,
    );
    expect(repo.writes, 0);
  });
  test(
    'cannot write while restoring and late restore after dispose is ignored',
    () async {
      final pending = Completer<AppPreferences>();
      final repo = FakeAppPreferences()..pending = pending;
      final c = ProviderContainer(
        overrides: [appPreferencesRepositoryProvider.overrideWithValue(repo)],
      );
      c.read(appPreferencesProvider);
      await flush();
      expect(
        await c
            .read(appPreferencesProvider.notifier)
            .update(const AppPreferences()),
        false,
      );
      c.dispose();
      pending.complete(const AppPreferences(appearance: AppAppearance.dark));
      await flush();
      expect(repo.writes, 0);
    },
  );
  for (final network in NetworkAccess.values) {
    test('preload and autoplay respect network $network', () async {
      final c = ProviderContainer(
        overrides: [
          networkAccessProvider.overrideWith((_) => Stream.value(network)),
        ],
      );
      addTearDown(c.dispose);
      final sub = c.listen(networkAccessProvider, (_, _) {});
      addTearDown(sub.close);
      await flush();
      expect(
        c.read(allowImagePreloadProvider),
        network == NetworkAccess.wifi || network == NetworkAccess.other,
      );
      await c
          .read(appPreferencesProvider.notifier)
          .update(
            const AppPreferences(
              cellularPreload: true,
              autoplay: AnimationAutoplay.wifi,
            ),
          );
      expect(
        c.read(allowImagePreloadProvider),
        {
          NetworkAccess.wifi,
          NetworkAccess.other,
          NetworkAccess.cellular,
        }.contains(network),
      );
      expect(
        c.read(allowAnimationAutoplayProvider),
        network == NetworkAccess.wifi,
      );
      await c
          .read(appPreferencesProvider.notifier)
          .update(
            const AppPreferences(
              motion: MotionPreference.reduce,
              autoplay: AnimationAutoplay.always,
            ),
          );
      expect(c.read(allowAnimationAutoplayProvider), false);
    });
  }
}

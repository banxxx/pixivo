import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:pixivo/features/settings/data/app_preferences_repository.dart';
import 'package:pixivo/features/settings/domain/app_preferences.dart';
import 'package:pixivo/features/settings/domain/theme_preferences.dart';

void main() {
  final legacy = <String, Object?>{
    'version': 1,
    'appearance': 'dark',
    'motion': 'reduce',
    'systemLanguage': true,
    'contentLanguage': 'japanese',
    'listQuality': 'large',
    'cellularPreload': false,
    'autoplay': 'wifi',
  };
  test(
    'v1 remains readable and next save upgrades without changing choices',
    () {
      final value = StoredAppPreferences.decode(jsonEncode(legacy));
      expect(value.theme.accentArgb, isNull);
      expect(value.appearance, AppAppearance.dark);
      expect(value.motion, MotionPreference.reduce);
      expect(value.followSystemLanguage, isTrue);
      expect(value.contentLanguage, ContentLanguage.japanese);
      expect(value.listQuality, ListImageQuality.large);
      expect(value.cellularPreload, isFalse);
      expect(value.autoplay, AnimationAutoplay.wifi);
      final saved = jsonDecode(StoredAppPreferences.encode(value)) as Map;
      expect(saved['version'], 2);
      for (final key in legacy.keys.where((k) => k != 'version')) {
        expect(saved[key], legacy[key], reason: key);
      }
    },
  );
  test('known versions fill absent optional fields conservatively', () {
    for (final version in [1, 2]) {
      final value = StoredAppPreferences.decode('{"version":$version}');
      expect(value.appearance, AppAppearance.system);
      expect(value.motion, MotionPreference.system);
      expect(value.cellularPreload, isFalse);
      expect(value.autoplay, AnimationAutoplay.never);
    }
  });
  test('cosmetic corruption recovers without resetting other preferences', () {
    final value = StoredAppPreferences.decode(
      jsonEncode({
        ...legacy,
        'version': 2,
        'appearance': 'removed-theme-mode',
        'motion': null,
        'theme': {'accentArgb': 'invalid'},
      }),
    );
    expect(value.appearance, AppAppearance.system);
    expect(value.motion, MotionPreference.system);
    expect(value.theme.accentArgb, isNull);
    expect(value.contentLanguage, ContentLanguage.japanese);
    expect(value.autoplay, AnimationAutoplay.wifi);
  });
  test('custom accent survives unrelated updates and can be reset', () {
    final value = const AppPreferences(
      theme: ThemePreferences(accentArgb: 0xff7e335f),
    ).copyWith(motion: MotionPreference.reduce);
    final restored = StoredAppPreferences.decode(
      StoredAppPreferences.encode(value),
    );
    expect(restored.theme.accentArgb, 0xff7e335f);
    expect(restored.motion, MotionPreference.reduce);
    expect(
      restored.copyWith(theme: const ThemePreferences()).theme.accentArgb,
      isNull,
    );
  });
  test(
    'invalid color values never create translucent or out of range themes',
    () {
      for (final color in [-1, 0x88112233, 0x100000000, 1.5, 'red', null]) {
        final value = StoredAppPreferences.decode(
          jsonEncode({
            ...legacy,
            'version': 2,
            'theme': {'accentArgb': color},
          }),
        );
        expect(value.theme.accentArgb, isNull);
      }
    },
  );
  test(
    'malformed behavioral settings and unknown schema still fail closed',
    () {
      for (final patch in <Map<String, Object?>>[
        {'version': 99},
        {'version': '2'},
        {'cellularPreload': 'yes'},
        {'autoplay': 'unexpected'},
        {'contentLanguage': null},
      ]) {
        expect(
          () => StoredAppPreferences.decode(jsonEncode({...legacy, ...patch})),
          throwsFormatException,
        );
      }
    },
  );
}

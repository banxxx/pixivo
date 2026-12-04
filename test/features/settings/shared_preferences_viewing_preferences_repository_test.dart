import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:pixivo/features/settings/data/shared_preferences_viewing_preferences_repository.dart';

void main() {
  test(
    'reads and writes only the declared non-sensitive preference key',
    () async {
      final preferences = _SyntheticPreferences()..value = false;
      final repository = SharedPreferencesViewingPreferencesRepository(
        preferences: preferences,
      );
      expect(await repository.readImmersiveArtwork(), isFalse);
      await repository.writeImmersiveArtwork(true);
      expect(preferences.value, isTrue);
      expect(preferences.readKeys, [
        SharedPreferencesViewingPreferencesRepository.immersiveArtworkKey,
      ]);
      expect(preferences.writeKeys, [
        SharedPreferencesViewingPreferencesRepository.immersiveArtworkKey,
      ]);
    },
  );

  test(
    'missing and malformed legacy values use the default contract',
    () async {
      final preferences = _SyntheticPreferences();
      final repository = SharedPreferencesViewingPreferencesRepository(
        preferences: preferences,
      );
      for (final value in <Object?>[null, 'false', 1, <String>[]]) {
        preferences.value = value;
        expect(await repository.readImmersiveArtwork(), isNull);
      }
      expect(preferences.writeKeys, isEmpty);
    },
  );

  test('read and write failures reach the application for recovery', () async {
    final preferences = _SyntheticPreferences()..fail = true;
    final repository = SharedPreferencesViewingPreferencesRepository(
      preferences: preferences,
    );
    await expectLater(repository.readImmersiveArtwork(), throwsStateError);
    await expectLater(
      repository.writeImmersiveArtwork(false),
      throwsStateError,
    );
  });
}

/// Implements the package interface without constructing a platform client.
final class _SyntheticPreferences implements SharedPreferencesAsync {
  final _state = _PreferenceValues();
  Object? get value => _state.value;
  set value(Object? value) => _state.value = value;
  bool get fail => _state.fail;
  set fail(bool value) => _state.fail = value;
  final readKeys = <String>[];
  final writeKeys = <String>[];

  @override
  Future<bool?> getBool(String key) async {
    readKeys.add(key);
    if (fail) throw StateError('synthetic read failure');
    return value as bool?;
  }

  @override
  Future<void> setBool(String key, bool enabled) async {
    writeKeys.add(key);
    if (fail) throw StateError('synthetic write failure');
    value = enabled;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnsupportedError('Unexpected synthetic preference operation.');
}

final class _PreferenceValues {
  Object? value;
  bool fail = false;
}

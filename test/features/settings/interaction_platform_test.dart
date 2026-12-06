import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pixivo/features/settings/data/interaction_platform.dart';
import 'package:pixivo/features/settings/domain/interaction_preferences.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test(
    'last root adapter touches only its allowlisted key and never stores a URI',
    () async {
      final storage = _Storage();
      final repo = StoredLastHome(preferences: storage);
      expect(await repo.read(), null);
      for (final value in StartupDestination.values.where(
        (v) => v != StartupDestination.lastHome,
      )) {
        await repo.write(value);
        expect(await repo.read(), value);
        expect(storage.value, value.name);
      }
      for (final corrupt in [
        '/artworks/123',
        'lastHome',
        'unknown',
        '/profile?draft=synthetic',
      ]) {
        storage.value = corrupt;
        expect(await repo.read(), null);
      }
      expect(
        () => repo.write(StartupDestination.lastHome),
        throwsArgumentError,
      );
      expect(storage.keys, everyElement(StoredLastHome.key));
    },
  );
  test('haptic adapter requests exactly one platform light impact', () async {
    final calls = <MethodCall>[];
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      calls.add(call);
      return null;
    });
    addTearDown(
      () => messenger.setMockMethodCallHandler(SystemChannels.platform, null),
    );
    await const PlatformInteractionHaptics().lightImpact();
    expect(calls.single.method, 'HapticFeedback.vibrate');
    expect(calls.single.arguments, 'HapticFeedbackType.lightImpact');
  });
}

class _Storage implements SharedPreferencesAsync {
  final _values = <String?>[null];
  String? get value => _values.single;
  set value(String? next) => _values[0] = next;
  final keys = <String>[];
  @override
  Future<String?> getString(String key) async {
    keys.add(key);
    return value;
  }

  @override
  Future<void> setString(String key, String next) async {
    keys.add(key);
    value = next;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnsupportedError('Unexpected synthetic storage operation');
}

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pixivo/features/settings/data/platform_app_info.dart';
import 'package:pixivo/features/settings/data/app_preferences_repository.dart';
import 'package:pixivo/features/settings/domain/app_preferences.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _Preferences implements SharedPreferencesAsync {
  final _values = <String?>[null];
  String? get value => _values.single;
  set value(String? next) => _values[0] = next;
  final readKeys = <String>[], writeKeys = <String>[];
  @override
  Future<String?> getString(String key) async {
    readKeys.add(key);
    return value;
  }

  @override
  Future<void> setString(String key, String value) async {
    writeKeys.add(key);
    this.value = value;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnsupportedError('Unexpected preference operation');
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('version is read from platform package metadata and failures remain unknown', () async {
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    addTearDown(
      () => messenger.setMockMethodCallHandler(PlatformAppInfo.channel, null),
    );
    messenger.setMockMethodCallHandler(PlatformAppInfo.channel, (call) async {
      expect(call.method, 'version');
      return {'version': '2.3.4', 'build': '42'};
    });
    expect((await PlatformAppInfo().read()).label, '2.3.4 (42)');
    messenger.setMockMethodCallHandler(
      PlatformAppInfo.channel,
      (_) async => {'version': '2.3.4'},
    );
    await expectLater(PlatformAppInfo().read(), throwsFormatException);
    messenger.setMockMethodCallHandler(
      PlatformAppInfo.channel,
      (_) async => throw PlatformException(code: 'synthetic'),
    );
    await expectLater(
      PlatformAppInfo().read(),
      throwsA(isA<PlatformException>()),
    );
  });
  test(
    'persistent app preferences touch only their own public preference key',
    () async {
      final storage = _Preferences(),
          repo = StoredAppPreferences(preferences: storage);
      expect((await repo.read()).appearance, AppAppearance.system);
      await repo.write(const AppPreferences(appearance: AppAppearance.dark));
      expect((await repo.read()).appearance, AppAppearance.dark);
      expect(storage.readKeys, everyElement(StoredAppPreferences.key));
      expect(storage.writeKeys, [StoredAppPreferences.key]);
      storage.value = '{"version":99}';
      await expectLater(repo.read(), throwsFormatException);
      expect(storage.value, '{"version":99}');
    },
  );
}

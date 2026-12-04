import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pixivo/core/errors/app_failure.dart';
import 'package:pixivo/features/auth/data/secure_session_store.dart';
import 'package:pixivo/features/auth/domain/session_record.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('plugins.it_nomads.com/flutter_secure_storage');
  late _SyntheticSecureStorage platform;
  late SecureSessionStore store;

  setUp(() {
    platform = _SyntheticSecureStorage();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, platform.handle);
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    store = SecureSessionStore();
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null);
    debugDefaultTargetPlatformOverride = null;
  });

  test('missing session reads only its declared key', () async {
    expect(await store.read(), isNull);
    expect(platform.calls.single.method, 'read');
    expect(
      platform.calls.single.arguments['key'],
      SecureSessionStore.sessionKey,
    );
    expect(platform.values, isEmpty);
  });

  test(
    'rotation stores one complete value and restores across instances',
    () async {
      final first = _session('first');
      final rotated = _session('rotated');
      await store.write(first);
      await store.write(rotated);

      expect(platform.calls.map((call) => call.method), ['write', 'write']);
      expect(platform.values.keys, [SecureSessionStore.sessionKey]);
      final restored = await SecureSessionStore().read();
      expect(restored?.accountId, rotated.accountId);
      expect(restored?.accessToken, rotated.accessToken);
      expect(restored?.refreshToken, rotated.refreshToken);
      expect(restored?.expiresAt, rotated.expiresAt);
      expect(restored?.expiresAt.isUtc, isTrue);
      expect(restored.toString(), isNot(contains('rotated')));
    },
  );

  test('clear preserves unrelated secure values', () async {
    platform.values['other.synthetic.key'] = 'unrelated synthetic data';
    await store.write(_session('first'));
    await store.clear();
    expect(await store.read(), isNull);
    expect(platform.values, {
      'other.synthetic.key': 'unrelated synthetic data',
    });
    expect(platform.calls.map((call) => call.method), [
      'write',
      'delete',
      'read',
    ]);
    expect(
      platform.calls.every(
        (call) => call.arguments['key'] == SecureSessionStore.sessionKey,
      ),
      isTrue,
    );
  });

  test(
    'malformed and unknown records fail without destroying stored data',
    () async {
      final valid = _jsonRecord();
      final invalidValues = [
        '',
        'synthetic malformed json',
        'null',
        '[]',
        jsonEncode({...valid, 'version': 2}),
        jsonEncode({...valid, 'version': 1.0}),
        jsonEncode({...valid, 'accountId': ''}),
        jsonEncode({...valid, 'accessToken': null}),
        jsonEncode({...valid, 'refreshToken': ''}),
        jsonEncode({...valid, 'expiresAtMilliseconds': 'tomorrow'}),
        jsonEncode({...valid, 'expiresAtMilliseconds': 8640000000000001}),
      ];
      for (final value in invalidValues) {
        platform.values[SecureSessionStore.sessionKey] = value;
        await expectLater(
          store.read(),
          _throwsFailure(AppFailureKind.invalidData),
        );
        expect(platform.values[SecureSessionStore.sessionKey], value);
      }
      expect(platform.calls.every((call) => call.method == 'read'), isTrue);
    },
  );

  test(
    'old expired records remain available to the refresh lifecycle',
    () async {
      platform.values[SecureSessionStore.sessionKey] = jsonEncode({
        ..._jsonRecord(),
        'expiresAtMilliseconds': DateTime.utc(2020).millisecondsSinceEpoch,
        'futureOptionalField': 'synthetic',
      });
      final session = await store.read();
      expect(session?.expiresAt, DateTime.utc(2020));
      expect(platform.calls.single.method, 'read');
    },
  );

  test('platform failures expose only a safe error category', () async {
    platform.fail = true;
    await expectLater(store.read(), _throwsFailure(AppFailureKind.unknown));
    await expectLater(
      store.write(_session('first')),
      _throwsFailure(AppFailureKind.unknown),
    );
    await expectLater(store.clear(), _throwsFailure(AppFailureKind.unknown));
    expect(platform.values, isEmpty);
  });

  test(
    'Android uses isolated storage and preserves failures for recovery',
    () async {
      await store.read();
      final options = platform.calls.single.arguments['options'] as Map;
      expect(options['storageNamespace'], 'pixivo.auth');
      expect(options['resetOnError'], 'false');
    },
  );

  test('iOS stores on this device with synchronization disabled', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    await store.write(_session('first'));
    final options = platform.calls.single.arguments['options'] as Map;
    expect(options['accountName'], 'com.poso.pixivo.auth');
    expect(options['accessibility'], 'unlocked_this_device');
    expect(options['synchronizable'], 'false');
  });
}

SessionRecord _session(String revision) => SessionRecord(
  accountId: 'synthetic-account',
  accessToken: 'synthetic-access-$revision',
  refreshToken: 'synthetic-refresh-$revision',
  expiresAt: DateTime.utc(2030, 1, 2),
);

Map<String, Object> _jsonRecord() => {
  'version': 1,
  'accountId': 'synthetic-account',
  'accessToken': 'synthetic-access',
  'refreshToken': 'synthetic-refresh',
  'expiresAtMilliseconds': DateTime.utc(2030).millisecondsSinceEpoch,
};

Matcher _throwsFailure(AppFailureKind kind) => throwsA(
  isA<AppFailure>()
      .having((failure) => failure.kind, 'kind', kind)
      .having(
        (failure) => failure.toString(),
        'safe message',
        isNot(contains('synthetic platform detail')),
      ),
);

final class _SyntheticSecureStorage {
  final values = <String, String>{};
  final calls = <MethodCall>[];
  bool fail = false;

  Future<Object?> handle(MethodCall call) async {
    calls.add(call);
    if (fail) {
      throw PlatformException(
        code: 'synthetic_failure',
        message: 'synthetic platform detail',
      );
    }
    final arguments = call.arguments as Map;
    final key = arguments['key'] as String;
    switch (call.method) {
      case 'read':
        return values[key];
      case 'write':
        values[key] = arguments['value'] as String;
        return null;
      case 'delete':
        values.remove(key);
        return null;
      default:
        throw StateError('Unexpected synthetic storage operation.');
    }
  }
}

import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pixivo/core/errors/app_failure.dart';
import 'package:pixivo/features/auth/data/secure_session_store.dart';
import 'package:pixivo/features/auth/domain/session_record.dart';
import 'package:pixivo/features/auth/domain/session_collection.dart';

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
    expect((await store.read()).accounts, isEmpty);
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
      await store.write(SessionCollection.single(first));
      await store.write(SessionCollection.single(rotated));

      expect(platform.calls.map((call) => call.method), ['write', 'write']);
      expect(platform.values.keys, [SecureSessionStore.sessionKey]);
      final collection = await SecureSessionStore().read();
      final restored = collection.account(collection.activeId)?.session;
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
    await store.write(SessionCollection.single(_session('first')));
    await store.clear();
    expect((await store.read()).accounts, isEmpty);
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
    'guest choice survives reload and old v2 data stays signed out',
    () async {
      await store.write(SessionCollection(guestSelected: true));
      expect((await SecureSessionStore().read()).guestSelected, isTrue);
      platform.values[SecureSessionStore.sessionKey] = jsonEncode({
        'version': 2,
        'activeId': null,
        'accounts': <Object>[],
      });
      expect((await store.read()).guestSelected, isFalse);
      platform.values[SecureSessionStore.sessionKey] = jsonEncode({
        'version': 2,
        'activeId': null,
        'accounts': <Object>[],
        'guestSelected': 'true',
      });
      await expectLater(store.read(), throwsA(isA<AppFailure>()));
    },
  );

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
      final collection = await store.read();
      final session = collection.account(collection.activeId)?.session;
      expect(session?.expiresAt, DateTime.utc(2020));
      expect(platform.calls.single.method, 'read');
    },
  );

  test('platform failures expose only a safe error category', () async {
    platform.fail = true;
    await expectLater(store.read(), _throwsFailure(AppFailureKind.unknown));
    await expectLater(
      store.write(SessionCollection.single(_session('first'))),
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
    await store.write(SessionCollection.single(_session('first')));
    final options = platform.calls.single.arguments['options'] as Map;
    expect(options['accountName'], 'com.poso.pixivo.auth');
    expect(options['accessibility'], 'unlocked_this_device');
    expect(options['synchronizable'], 'false');
  });

  test(
    'legacy single account migrates on the next write in the same key',
    () async {
      final legacy = jsonEncode(_jsonRecord());
      platform.values[SecureSessionStore.sessionKey] = legacy;
      final first = await store.read();
      expect(first.activeId, 'synthetic-account');
      expect(first.accounts, hasLength(1));
      expect(platform.values[SecureSessionStore.sessionKey], legacy);
      final next = first.put(StoredAccount(id: 'synthetic-B')).select(null);
      await store.write(next);
      final restored = await SecureSessionStore().read();
      expect(restored.activeId, isNull);
      expect(restored.accounts, hasLength(2));
      expect(restored.account('synthetic-B')!.session, isNull);
      expect(
        restored.account('synthetic-account')!.session!.refreshToken,
        'synthetic-refresh',
      );
      expect(
        jsonDecode(platform.values[SecureSessionStore.sessionKey]!)['version'],
        2,
      );
      expect(platform.values.keys, [SecureSessionStore.sessionKey]);
    },
  );

  test(
    'malformed collections and unknown versions never discard other accounts',
    () async {
      final valid = {
        'version': 2,
        'activeId': 'synthetic-account',
        'accounts': [
          {'id': 'synthetic-account', 'session': _jsonRecord()},
        ],
      };
      final malformed = [
        {...valid, 'version': 3},
        {...valid, 'activeId': 'missing'},
        {...valid, 'accounts': null},
        {
          ...valid,
          'accounts': [
            {'id': 'synthetic-account'},
          ],
        },
        {
          ...valid,
          'accounts': [
            {'id': 'wrong', 'session': _jsonRecord()},
          ],
        },
        {
          ...valid,
          'accounts': [
            {'id': 'synthetic-account', 'session': _jsonRecord()},
            {'id': 'synthetic-account', 'session': null},
          ],
        },
        {'version': 2, 'accounts': []},
      ];
      for (final data in malformed) {
        final raw = jsonEncode(data);
        platform.values[SecureSessionStore.sessionKey] = raw;
        await expectLater(
          store.read(),
          _throwsFailure(AppFailureKind.invalidData),
        );
        expect(platform.values[SecureSessionStore.sessionKey], raw);
      }
      expect(platform.calls.every((call) => call.method == 'read'), isTrue);
    },
  );

  test('account removal and guest selection round-trip without erasing other records', () async {
    final accounts = SessionCollection(
      accounts: [
        StoredAccount(id: 'synthetic-account', session: _session('first')),
        StoredAccount(id: 'synthetic-expired'),
      ],
      activeId: 'synthetic-account',
    );
    await store.write(accounts.remove('synthetic-account'));
    final restored = await store.read();
    expect(restored.activeId, isNull);
    expect(restored.accounts.single.id, 'synthetic-expired');
    expect(restored.accounts.single.session, isNull);
    expect(restored.toString(), isNot(contains('synthetic')));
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

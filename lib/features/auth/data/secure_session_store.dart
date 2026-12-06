import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../../../core/errors/app_failure.dart';
import '../domain/session_record.dart';
import '../domain/session_collection.dart';
import '../domain/session_store.dart';

/// Keeps each credential rotation in one versioned secure-storage value.
final class SecureSessionStore implements SessionStore {
  SecureSessionStore({FlutterSecureStorage? storage})
    : _storage =
          storage ??
          const FlutterSecureStorage(
            aOptions: AndroidOptions(
              storageNamespace: 'pixivo.auth',
              resetOnError: false,
            ),
            iOptions: IOSOptions(
              accountName: 'com.poso.pixivo.auth',
              accessibility: KeychainAccessibility.unlocked_this_device,
            ),
          );

  static const sessionKey = 'pixivo.auth.session.v1';

  final FlutterSecureStorage _storage;

  @override
  Future<SessionCollection> read() async {
    final String? value;
    try {
      value = await _storage.read(key: sessionKey);
    } catch (_) {
      throw const AppFailure(AppFailureKind.unknown);
    }
    if (value == null) return SessionCollection();

    try {
      final data = jsonDecode(value);
      if (data is! Map<String, dynamic> || data['version'] is! int) {
        throw const AppFailure(AppFailureKind.invalidData);
      }
      if (data['version'] == 1) {
        return SessionCollection.single(_decodeRecord(data));
      }
      if (data['version'] != 2 ||
          data['accounts'] is! List ||
          !data.containsKey('activeId') ||
          (data['activeId'] != null && data['activeId'] is! String) ||
          (data.containsKey('guestSelected') &&
              data['guestSelected'] is! bool)) {
        throw const AppFailure(AppFailureKind.invalidData);
      }
      return SessionCollection(
        activeId: data['activeId'] as String?,
        guestSelected: data['guestSelected'] as bool? ?? false,
        accounts: (data['accounts'] as List).map((entry) {
          if (entry is! Map<String, dynamic> ||
              entry['id'] is! String ||
              !entry.containsKey('session')) {
            throw const AppFailure(AppFailureKind.invalidData);
          }
          return StoredAccount(
            id: entry['id'] as String,
            session: entry['session'] == null
                ? null
                : _decodeRecord(entry['session']),
          );
        }),
      );
    } catch (_) {
      // Storage content and platform exceptions never become diagnostics.
      throw const AppFailure(AppFailureKind.invalidData);
    }
  }

  @override
  Future<void> write(SessionCollection accounts) async {
    final value = jsonEncode({
      'version': 2,
      'activeId': accounts.activeId,
      'guestSelected': accounts.guestSelected,
      'accounts': [
        for (final account in accounts.accounts)
          {
            'id': account.id,
            'session': account.session == null
                ? null
                : {
                    'accountId': account.session!.accountId,
                    'accessToken': account.session!.accessToken,
                    'refreshToken': account.session!.refreshToken,
                    'expiresAtMilliseconds':
                        account.session!.expiresAt.millisecondsSinceEpoch,
                  },
          },
      ],
    });
    try {
      await _storage.write(key: sessionKey, value: value);
    } catch (_) {
      throw const AppFailure(AppFailureKind.unknown);
    }
  }

  @override
  Future<void> clear() async {
    try {
      await _storage.delete(key: sessionKey);
    } catch (_) {
      throw const AppFailure(AppFailureKind.unknown);
    }
  }
}

SessionRecord _decodeRecord(Object? value) {
  if (value is! Map<String, dynamic> ||
      value['accountId'] is! String ||
      value['accessToken'] is! String ||
      value['refreshToken'] is! String ||
      value['expiresAtMilliseconds'] is! int) {
    throw const AppFailure(AppFailureKind.invalidData);
  }
  return SessionRecord(
    accountId: value['accountId'] as String,
    accessToken: value['accessToken'] as String,
    refreshToken: value['refreshToken'] as String,
    expiresAt: DateTime.fromMillisecondsSinceEpoch(
      value['expiresAtMilliseconds'] as int,
      isUtc: true,
    ),
  );
}

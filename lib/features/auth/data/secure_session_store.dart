import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../../../core/errors/app_failure.dart';
import '../domain/session_record.dart';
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
  Future<SessionRecord?> read() async {
    final String? value;
    try {
      value = await _storage.read(key: sessionKey);
    } catch (_) {
      throw const AppFailure(AppFailureKind.unknown);
    }
    if (value == null) return null;

    try {
      final data = jsonDecode(value);
      if (data is! Map<String, dynamic> ||
          data['version'] is! int ||
          data['version'] != 1 ||
          data['accountId'] is! String ||
          data['accessToken'] is! String ||
          data['refreshToken'] is! String ||
          data['expiresAtMilliseconds'] is! int) {
        throw const AppFailure(AppFailureKind.invalidData);
      }
      return SessionRecord(
        accountId: data['accountId'] as String,
        accessToken: data['accessToken'] as String,
        refreshToken: data['refreshToken'] as String,
        expiresAt: DateTime.fromMillisecondsSinceEpoch(
          data['expiresAtMilliseconds'] as int,
          isUtc: true,
        ),
      );
    } catch (_) {
      // Storage content and platform exceptions never become diagnostics.
      throw const AppFailure(AppFailureKind.invalidData);
    }
  }

  @override
  Future<void> write(SessionRecord session) async {
    final value = jsonEncode({
      'version': 1,
      'accountId': session.accountId,
      'accessToken': session.accessToken,
      'refreshToken': session.refreshToken,
      'expiresAtMilliseconds': session.expiresAt.millisecondsSinceEpoch,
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

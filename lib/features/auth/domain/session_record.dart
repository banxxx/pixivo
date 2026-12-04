/// Owned by the authentication module. Never expose this object in UI state.
final class SessionRecord {
  SessionRecord({
    required this.accountId,
    required this.accessToken,
    required this.refreshToken,
    required DateTime expiresAt,
  }) : expiresAt = expiresAt.toUtc() {
    if (accountId.trim().isEmpty ||
        !_validToken(accessToken) ||
        !_validToken(refreshToken)) {
      throw ArgumentError('Invalid session record.');
    }
  }

  final String accountId;
  final String accessToken;
  final String refreshToken;
  final DateTime expiresAt;

  bool expiresWithin(DateTime now, Duration margin) =>
      !expiresAt.isAfter(now.toUtc().add(margin));

  @override
  String toString() => 'SessionRecord';
}

bool _validToken(String value) =>
    value.trim().isNotEmpty && !RegExp(r'[\r\n]').hasMatch(value);

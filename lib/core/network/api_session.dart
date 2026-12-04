import 'cancellation_signal.dart';

/// A stable account lifetime. Credential rotation keeps its cursor/cache scope.
/// The auth module invalidates this handle on logout or a new login.
final class ApiSession {
  ApiSession({
    required this.accountScope,
    required this.accountEpoch,
    required String accessToken,
  }) : _accessToken = accessToken {
    if (accountScope.trim().isEmpty ||
        accountEpoch < 0 ||
        accessToken.trim().isEmpty ||
        RegExp(r'[\r\n]').hasMatch(accessToken)) {
      throw ArgumentError('Invalid API session.');
    }
  }

  final String accountScope;
  final int accountEpoch;
  String _accessToken;
  int _credentialRevision = 0;
  final CancellationSignal cancellation = CancellationSignal();

  String get authorizationHeader => 'Bearer $_accessToken';

  int get credentialRevision => _credentialRevision;

  void updateAccessToken(String accessToken) {
    cancellation.throwIfCancelled();
    if (accessToken.trim().isEmpty || RegExp(r'[\r\n]').hasMatch(accessToken)) {
      throw ArgumentError('Invalid API credential.');
    }
    _accessToken = accessToken;
    _credentialRevision++;
  }

  void invalidate() => cancellation.cancel();

  @override
  String toString() => 'ApiSession';
}

abstract interface class ApiSessionSource {
  ApiSession? get current;
}

/// Shared authentication work is owned by the session source. Cancelling one
/// metadata request stops only that caller's wait for initialization or refresh.
abstract interface class RefreshingApiSessionSource
    implements ApiSessionSource {
  Future<ApiSession> ensureSession();

  Future<void> refresh(ApiSession session, {required int rejectedRevision});

  Future<void> reject(ApiSession session, {required int rejectedRevision});
}

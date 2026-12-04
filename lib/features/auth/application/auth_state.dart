import '../../../core/errors/app_failure.dart';

enum AuthPhase {
  initializing,
  signedOut,
  authorizing,
  signedIn,
  refreshing,
  signingOut,
  requiresLogin,
}

enum AuthIssue { restore, authorize, refresh, persist, clear }

/// Safe presentation state with no credentials or authorization responses.
final class AuthState {
  const AuthState({
    required this.phase,
    this.accountScope = 'signed-out',
    this.accountEpoch = 0,
    this.userId,
    this.authorizationAvailable = false,
    this.issue,
    this.failure,
  });

  final AuthPhase phase;
  final String accountScope;
  final int accountEpoch;
  final String? userId;
  final bool authorizationAvailable;
  final AuthIssue? issue;
  final AppFailure? failure;

  bool get hasSession =>
      phase == AuthPhase.signedIn || phase == AuthPhase.refreshing;

  bool get isBusy =>
      phase == AuthPhase.initializing ||
      phase == AuthPhase.authorizing ||
      phase == AuthPhase.refreshing ||
      phase == AuthPhase.signingOut;

  @override
  String toString() => 'AuthState(${phase.name})';
}

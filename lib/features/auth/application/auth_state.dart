import '../../../core/errors/app_failure.dart';

enum AuthPhase {
  initializing,
  signedOut,
  authorizing,
  signedIn,
  refreshing,
  signingOut,
  switching,
  requiresLogin,
}

enum AuthIssue { restore, authorize, refresh, persist, clear, select, identity }

final class SavedAccount {
  const SavedAccount({required this.id, required this.requiresLogin});

  final String id;
  final bool requiresLogin;

  @override
  String toString() => 'SavedAccount';
}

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
    this.accounts = const [],
    this.selectedAccountId,
    this.canCancelAuthorization = false,
    this.managingAccounts = false,
    this.isGuest = false,
  });

  final AuthPhase phase;
  final String accountScope;
  final int accountEpoch;
  final String? userId;
  final bool authorizationAvailable;
  final AuthIssue? issue;
  final AppFailure? failure;
  final List<SavedAccount> accounts;
  final String? selectedAccountId;
  final bool canCancelAuthorization;
  final bool managingAccounts;
  final bool isGuest;

  bool get hasSession =>
      phase == AuthPhase.signedIn || phase == AuthPhase.refreshing;

  bool get isBusy =>
      managingAccounts ||
      phase == AuthPhase.initializing ||
      phase == AuthPhase.authorizing ||
      phase == AuthPhase.refreshing ||
      phase == AuthPhase.signingOut ||
      phase == AuthPhase.switching;

  @override
  String toString() => 'AuthState(${phase.name})';
}

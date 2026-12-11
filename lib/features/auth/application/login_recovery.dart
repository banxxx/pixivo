import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'auth_providers.dart';
import 'auth_session_manager.dart';
import 'auth_state.dart';

enum LoginRecoveryPhase {
  prompt,
  waiting,
  failed,
  completed,
  cancelled,
  obsolete,
}

/// An in-memory lease for one public source. It never stores a write or draft.
final class LoginRecoveryState {
  const LoginRecoveryState({
    required this.id,
    required this.location,
    required this.epoch,
    required this.phase,
  });
  final Object id;
  final String location;
  final int epoch;
  final LoginRecoveryPhase phase;
  bool get active => phase != LoginRecoveryPhase.obsolete;
}

final loginRecoveryProvider =
    NotifierProvider<LoginRecoveryController, LoginRecoveryState?>(
      LoginRecoveryController.new,
    );

class LoginRecoveryController extends Notifier<LoginRecoveryState?> {
  AuthSessionManager? _manager;
  String? _identity;

  @override
  LoginRecoveryState? build() {
    ref.listen(authSessionManagerProvider, (_, next) {
      if (!identical(_manager, next)) invalidate();
    });
    ref.listen(authStateProvider, (_, next) {
      if (state != null && next.accountEpoch != state!.epoch) invalidate();
    });
    return null;
  }

  Object? begin(String location) {
    if (state != null || !RegExp(r'^/novels/[^/]+$').hasMatch(location)) {
      return null;
    }
    final account = ref.read(authStateProvider);
    if (account.phase != AuthPhase.requiresLogin || account.isBusy) return null;
    _manager = ref.read(authSessionManagerProvider);
    _identity = account.selectedAccountId;
    final id = Object();
    state = LoginRecoveryState(
      id: id,
      location: location,
      epoch: account.accountEpoch,
      phase: LoginRecoveryPhase.prompt,
    );
    return id;
  }

  bool retains(String location, AuthState account) =>
      state?.active == true &&
      state?.location == location &&
      state?.epoch == account.accountEpoch &&
      identical(_manager, ref.read(authSessionManagerProvider));

  bool _owns(Object id) =>
      ref.mounted &&
      identical(state?.id, id) &&
      state!.active &&
      identical(_manager, ref.read(authSessionManagerProvider));

  void _phase(LoginRecoveryPhase phase, {int? epoch}) {
    final current = state!;
    state = LoginRecoveryState(
      id: current.id,
      location: current.location,
      epoch: epoch ?? current.epoch,
      phase: phase,
    );
  }

  Future<void> authorize(Object id) async {
    if (!_owns(id) || state!.phase == LoginRecoveryPhase.waiting) return;
    final manager = _manager;
    if (manager == null ||
        manager.state.isBusy ||
        !manager.state.authorizationAvailable) {
      return;
    }
    final issue = manager.state.issue;
    // Only these failures belong to this authorization. Other account repairs
    // must remain in their owning account UI.
    if (issue != null &&
        !{
          AuthIssue.authorize,
          AuthIssue.identity,
          AuthIssue.persist,
          AuthIssue.refresh,
        }.contains(issue)) {
      return;
    }
    final sameEpoch = issue == AuthIssue.persist;
    _phase(
      LoginRecoveryPhase.waiting,
      epoch: manager.state.accountEpoch + (sameEpoch ? 0 : 1),
    );
    if (sameEpoch) {
      await manager.retry();
    } else if (_identity != null) {
      await manager.reauthorize(_identity!);
    } else {
      await manager.signIn();
    }
    if (!_owns(id)) return;
    final result = manager.state;
    if (result.accountEpoch != state!.epoch) {
      invalidate();
    } else if (result.issue != null) {
      _phase(LoginRecoveryPhase.failed);
    } else if (result.hasSession) {
      _phase(LoginRecoveryPhase.completed);
    } else {
      _phase(LoginRecoveryPhase.cancelled);
    }
  }

  bool cancel(Object id) {
    if (!_owns(id)) return true;
    if (state!.phase != LoginRecoveryPhase.waiting) return true;
    if (_manager?.state.canCancelAuthorization != true) return false;
    _phase(LoginRecoveryPhase.cancelled, epoch: state!.epoch + 1);
    _manager!.cancelSignIn();
    return true;
  }

  void invalidate() {
    if (state == null || !state!.active) return;
    final cancel =
        state!.phase == LoginRecoveryPhase.waiting &&
        _manager?.state.accountEpoch == state!.epoch;
    _phase(LoginRecoveryPhase.obsolete);
    if (cancel) _manager?.cancelSignIn();
  }

  void finish(Object id) {
    if (!identical(state?.id, id)) return;
    if (state?.phase == LoginRecoveryPhase.waiting) invalidate();
    state = null;
    _manager = null;
    _identity = null;
  }
}

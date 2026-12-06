import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/cancellation_signal.dart';
import 'auth_session_manager.dart';
import 'auth_state.dart';

/// Local previews have no platform session store. Online composition injects it.
final authSessionManagerProvider = Provider<AuthSessionManager?>((ref) => null);

final authStateProvider = NotifierProvider<AuthController, AuthState>(
  AuthController.new,
);

final currentUserIdProvider = Provider<String?>((ref) {
  final account = ref.watch(authStateProvider);
  return account.hasSession ? account.userId : null;
});

class AuthController extends Notifier<AuthState> {
  @override
  AuthState build() {
    final manager = ref.watch(authSessionManagerProvider);
    if (manager == null) return const AuthState(phase: AuthPhase.signedOut);
    final subscription = manager.changes.listen((value) {
      if (ref.mounted) state = value;
    });
    ref.onDispose(() => unawaited(subscription.cancel()));
    scheduleMicrotask(() {
      if (ref.mounted &&
          identical(manager, ref.read(authSessionManagerProvider))) {
        unawaited(manager.initialize().onError<RequestCancelled>((_, _) {}));
      }
    });
    return manager.state;
  }

  Future<void> signIn() =>
      ref.read(authSessionManagerProvider)?.signIn() ?? Future.value();

  void cancelSignIn() => ref.read(authSessionManagerProvider)?.cancelSignIn();

  Future<void> signOut() =>
      ref.read(authSessionManagerProvider)?.signOut() ?? Future.value();

  Future<void> switchAccount(String id) =>
      ref.read(authSessionManagerProvider)?.switchAccount(id) ?? Future.value();

  Future<void> removeAccount(String id) =>
      ref.read(authSessionManagerProvider)?.removeAccount(id) ?? Future.value();

  Future<void> reauthorize(String id) =>
      ref.read(authSessionManagerProvider)?.reauthorize(id) ?? Future.value();

  Future<void> useGuest() async {
    final manager = ref.read(authSessionManagerProvider);
    if (manager != null) {
      await manager.useGuest();
    } else {
      // The local demo has no account store and never opens platform storage.
      state = AuthState(
        phase: AuthPhase.signedOut,
        accountEpoch: state.accountEpoch + 1,
        isGuest: true,
      );
    }
  }

  Future<void> clearAllAccounts() =>
      ref.read(authSessionManagerProvider)?.clearAllAccounts() ??
      Future.value();

  Future<void> retry() =>
      ref.read(authSessionManagerProvider)?.retry() ?? Future.value();
}

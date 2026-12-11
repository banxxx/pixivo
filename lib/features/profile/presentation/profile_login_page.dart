import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../auth/application/auth_providers.dart';
import '../../auth/application/auth_session_manager.dart';
import '../../auth/application/auth_state.dart';
import '../../auth/presentation/login_page.dart';

/// P1 presentation with ownership of the authorization opened from Z1.5.
/// Only the safe epoch and manager identity are retained; no session data.
class ProfileLoginPage extends ConsumerStatefulWidget {
  const ProfileLoginPage({super.key});

  @override
  ConsumerState<ProfileLoginPage> createState() => _ProfileLoginPageState();
}

class _ProfileLoginPageState extends ConsumerState<ProfileLoginPage> {
  AuthSessionManager? _owner;
  int? _epoch;
  GoRouter? _router;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final router = GoRouter.of(context);
    if (identical(router, _router)) return;
    _router?.routerDelegate.removeListener(_locationChanged);
    _router = router;
    router.routerDelegate.addListener(_locationChanged);
  }

  void _locationChanged() {
    if (_router?.state.uri.path != '/login') {
      scheduleMicrotask(_cancelOwned);
    }
  }

  void _cancelOwned() {
    final owner = _owner;
    if (owner?.state.accountEpoch == _epoch &&
        owner?.state.canCancelAuthorization == true) {
      owner!.cancelSignIn();
    }
  }

  void _authorize({bool retry = false}) {
    final owner = ref.read(authSessionManagerProvider);
    if (owner == null || owner.state.isBusy) return;
    _owner = owner;
    final state = owner.state;
    _epoch =
        state.accountEpoch +
        (retry && state.issue == AuthIssue.persist ? 0 : 1);
    if (retry) {
      unawaited(owner.retry());
    } else if (state.phase == AuthPhase.requiresLogin &&
        state.selectedAccountId != null) {
      unawaited(owner.reauthorize(state.selectedAccountId!));
    } else {
      unawaited(owner.signIn());
    }
  }

  @override
  void dispose() {
    _router?.routerDelegate.removeListener(_locationChanged);
    // A page can be disposed while the widget tree is rebuilding. Cancellation
    // publishes state, so defer it and check ownership again at execution time.
    scheduleMicrotask(_cancelOwned);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final account = ref.watch(authStateProvider);
    ref.listen(authSessionManagerProvider, (_, next) {
      if (!identical(next, _owner)) scheduleMicrotask(_cancelOwned);
    });
    return PopScope<void>(
      canPop: !account.isBusy || account.canCancelAuthorization,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) _cancelOwned();
      },
      child: LoginPage(
        continueLocation: '/profile',
        onSignIn: _authorize,
        onRetry: () => _authorize(retry: true),
        blockNavigation: account.isBusy && !account.canCancelAuthorization,
      ),
    );
  }
}

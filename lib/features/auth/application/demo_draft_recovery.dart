import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/demo_interactions.dart';
import '../../artworks/application/artwork_account_scope.dart';
import 'auth_providers.dart';

typedef DemoOwner = (ArtworkAccountScope, String);
final demoDraftOwnerProvider = Provider<DemoOwner?>((ref) {
  if (!ref.watch(demoInteractionsProvider)) return null;
  final user = ref.watch(currentUserIdProvider);
  if (user == null) return null;
  return (ref.watch(artworkAccountScopeProvider), user);
});

enum DraftDecision { sameAccount, otherAccount, expired, discard }

/// One editor, one target, one take. No route arguments, storage or writes.
final class DemoDraftLease<T extends Object> {
  DemoDraftLease(this.owner, this.target, T draft, void Function() onExpired)
    : _draft = draft {
    _timer = Timer(lifetime, () {
      clear();
      onExpired();
    });
  }
  static const lifetime = Duration(minutes: 5);
  final DemoOwner owner;
  final Object target;
  T? _draft;
  late final Timer _timer;
  final _deadline = DateTime.now().add(lifetime);

  T? take(
    DraftDecision decision,
    DemoOwner? current,
    Object source, {
    required bool allowed,
  }) {
    final snapshot = _draft;
    clear();
    return allowed &&
            decision == DraftDecision.sameAccount &&
            current == owner &&
            source == target &&
            DateTime.now().isBefore(_deadline)
        ? snapshot
        : null;
  }

  void clear() {
    _timer.cancel();
    _draft = null;
  }
}

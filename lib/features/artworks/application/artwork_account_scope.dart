import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Non-secret account identity used to invalidate application state.
final class ArtworkAccountScope {
  const ArtworkAccountScope({
    required this.accountScope,
    required this.accountEpoch,
  });

  final String accountScope;
  final int accountEpoch;

  @override
  bool operator ==(Object other) =>
      other is ArtworkAccountScope &&
      accountScope == other.accountScope &&
      accountEpoch == other.accountEpoch;

  @override
  int get hashCode => Object.hash(accountScope, accountEpoch);

  @override
  String toString() => 'ArtworkAccountScope';
}

/// Online composition overrides this with the auth module's reactive scope.
final artworkAccountScopeProvider = Provider<ArtworkAccountScope>(
  (ref) => const ArtworkAccountScope(accountScope: 'demo', accountEpoch: 0),
);

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../artworks/application/artwork_account_scope.dart';
import '../domain/history_repository.dart';
import 'history_controller.dart';

final historyActionScopeProvider = Provider<HistoryActionScope>(
  (ref) => HistoryActionScope(
    ref.watch(artworkAccountScopeProvider),
    ref.watch(historyRepositoryProvider),
  ),
);

/// Lifecycle identities only; never opens account records or local storage.
final class HistoryActionScope {
  const HistoryActionScope(this.account, this.repository);
  final ArtworkAccountScope account;
  final HistoryRepository? repository;
  @override
  bool operator ==(Object other) =>
      other is HistoryActionScope &&
      account == other.account &&
      identical(repository, other.repository);
  @override
  int get hashCode => Object.hash(account, identityHashCode(repository));
}

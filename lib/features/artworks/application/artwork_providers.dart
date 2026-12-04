import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/cancellation_signal.dart';
import '../domain/artwork.dart';
import '../domain/artwork_detail.dart';
import '../domain/artwork_repository.dart';
import 'artwork_account_scope.dart';

final artworkRepositoryProvider = Provider<ArtworkRepository>(
  (ref) => throw StateError('ArtworkRepository must be provided by the app.'),
);

// Request retries belong to the data layer; UI retries are explicit actions.
final artworkProvider = FutureProvider.autoDispose
    .family<ArtworkDetail, String>((ref, id) async {
      ref.watch(artworkAccountScopeProvider);
      final repository = ref.watch(artworkRepositoryProvider);
      final cancellation = CancellationSignal();
      ref.onDispose(cancellation.cancel);
      final detail = await repository.getDetail(id, cancellation: cancellation);
      cancellation.throwIfCancelled();
      return detail;
    }, retry: (_, _) => null);

/// Resolve saved IDs independently of which feed pages have been loaded.
final savedArtworksProvider = FutureProvider.autoDispose<List<Artwork>>((
  ref,
) async {
  ref.watch(artworkAccountScopeProvider);
  final ids = ref.watch(savedArtworkIdsProvider);
  final repository = ref.watch(artworkRepositoryProvider);
  final cancellation = CancellationSignal();
  ref.onDispose(cancellation.cancel);
  final details = await Future.wait([
    for (final id in ids) repository.getDetail(id, cancellation: cancellation),
  ]);
  cancellation.throwIfCancelled();
  return List.unmodifiable(details.map((detail) => detail.artwork));
}, retry: (_, _) => null);

final savedArtworkIdsProvider = NotifierProvider<SavedArtworkIds, Set<String>>(
  SavedArtworkIds.new,
);

/// Session-only until account storage is implemented.
class SavedArtworkIds extends Notifier<Set<String>> {
  @override
  Set<String> build() {
    ref.watch(artworkAccountScopeProvider);
    return const <String>{};
  }

  void toggle(String id) {
    final next = {...state};
    if (!next.add(id)) next.remove(id);
    state = Set.unmodifiable(next);
  }
}

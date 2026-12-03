import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/demo_artwork_repository.dart';
import '../domain/artwork.dart';

final artworkRepositoryProvider = Provider<ArtworkRepository>(
  (ref) => DemoArtworkRepository(),
);

final artworksProvider = FutureProvider<List<Artwork>>(
  (ref) => ref.watch(artworkRepositoryProvider).fetchFeed(),
);

final artworkProvider = FutureProvider.family<Artwork?, String>(
  (ref, id) => ref.watch(artworkRepositoryProvider).findById(id),
);

final savedArtworkIdsProvider =
    NotifierProvider<SavedArtworkIds, Set<String>>(SavedArtworkIds.new);

/// Session-only until account storage is implemented.
class SavedArtworkIds extends Notifier<Set<String>> {
  @override
  Set<String> build() => const <String>{};

  void toggle(String id) {
    final next = {...state};
    if (!next.add(id)) next.remove(id);
    state = Set.unmodifiable(next);
  }
}

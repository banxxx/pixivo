import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/demo_interactions.dart';
import '../data/demo_artworks.dart';
import '../../../core/network/cancellation_signal.dart';
import '../domain/artwork_detail.dart';
import '../domain/artwork_repository.dart';
import 'artwork_account_scope.dart';
import 'bookmark_controller.dart';

final artworkRepositoryProvider = Provider<ArtworkRepository>(
  (ref) => throw StateError('ArtworkRepository must be provided by the app.'),
);

final sampleArtworkInfoProvider = Provider.autoDispose
    .family<({String translated, int likes})?, String>((ref, id) {
      if (!ref.watch(demoInteractionsProvider)) {
        return null;
      }
      final pair = sampleCaptions[id];
      if (pair == null) {
        return null;
      }
      return (
        translated: pair.$2,
        likes: 12480 - sampleCaptions.keys.toList().indexOf(id) * 1391,
      );
    });
// Request retries belong to the data layer; UI retries are explicit actions.
final artworkProvider = FutureProvider.autoDispose
    .family<ArtworkDetail, String>((ref, id) async {
      final scope = ref.watch(artworkAccountScopeProvider);
      final repository = ref.watch(artworkRepositoryProvider);
      final controller = ref.read(bookmarkControllerProvider.notifier);
      final revision = controller.snapshotRevision;
      final cancellation = CancellationSignal();
      ref.onDispose(cancellation.cancel);
      final detail = await repository.getDetail(id, cancellation: cancellation);
      cancellation.throwIfCancelled();
      if (!ref.mounted || scope != ref.read(artworkAccountScopeProvider)) {
        throw const RequestCancelled();
      }
      if (detail.snapshotSavedAt == null) {
        controller.acceptSnapshot(detail.artwork, requestRevision: revision);
      }
      return detail;
    }, retry: (_, _) => null);

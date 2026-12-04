import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/cancellation_signal.dart';
import '../../artworks/application/artwork_account_scope.dart';
import '../domain/artist_detail.dart';
import '../domain/artist_repository.dart';
import 'artist_follow_controller.dart';

final artistRepositoryProvider = Provider<ArtistRepository>(
  (ref) => throw StateError('ArtistRepository must be provided by the app.'),
);

final artistDetailProvider = FutureProvider.autoDispose
    .family<ArtistDetail, String>((ref, id) async {
      final scope = ref.watch(artworkAccountScopeProvider);
      final repository = ref.watch(artistRepositoryProvider);
      final controller = ref.read(artistFollowControllerProvider.notifier);
      final revision = controller.snapshotRevision;
      final cancellation = CancellationSignal();
      ref.onDispose(cancellation.cancel);
      final detail = await repository.getDetail(id, cancellation: cancellation);
      cancellation.throwIfCancelled();
      if (scope != ref.read(artworkAccountScopeProvider)) {
        throw const RequestCancelled();
      }
      controller.acceptSnapshot(detail.artist, requestRevision: revision);
      return detail;
    }, retry: (_, _) => null);

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/errors/app_failure.dart';
import '../../../core/network/cancellation_signal.dart';
import '../../../core/pagination/page_list_controller.dart';
import '../../artworks/application/artwork_account_scope.dart';
import '../../artworks/domain/bookmark_visibility.dart';
import '../../auth/application/auth_providers.dart';
import '../domain/artist_preview.dart';
import '../domain/artist_query.dart';
import 'artist_follow_controller.dart';
import 'artist_list_state.dart';
import 'artist_providers.dart';

final artistListProvider = NotifierProvider.autoDispose
    .family<ArtistListController, ArtistListState, ArtistQuery>(
      ArtistListController.new,
    );

final class ArtistListController extends PageListController<ArtistPreview> {
  ArtistListController(this.query);

  final ArtistQuery query;

  @override
  ArtistListState build() {
    final repository = ref.watch(artistRepositoryProvider);
    final scope = ref.watch(artworkAccountScopeProvider);
    final currentUserId = ref.watch(currentUserIdProvider);
    return initialize(
      identity: (repository, scope, currentUserId),
      readIdentity: () => (
        ref.read(artistRepositoryProvider),
        ref.read(artworkAccountScopeProvider),
        ref.read(currentUserIdProvider),
      ),
      loadPage: ({cursor, cancellation}) async {
        if (query case FollowingArtistsQuery(:final userId, :final visibility)
            when visibility == BookmarkVisibility.private &&
                userId != currentUserId) {
          throw const AppFailure(AppFailureKind.permissionDenied);
        }
        final controller = ref.read(artistFollowControllerProvider.notifier);
        final revision = controller.snapshotRevision;
        final page = await repository.fetchArtists(
          query,
          cursor: cursor,
          cancellation: cancellation,
        );
        cancellation?.throwIfCancelled();
        if (!ref.mounted || scope != ref.read(artworkAccountScopeProvider)) {
          throw const RequestCancelled();
        }
        for (final item in page.items) {
          controller.acceptSnapshot(item.artist, requestRevision: revision);
        }
        return page;
      },
      itemId: (item) => item.artist.id!,
      includeItem: (item) => item.artist.id?.isNotEmpty == true,
    );
  }
}

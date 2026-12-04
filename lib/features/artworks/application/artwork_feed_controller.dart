import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/errors/app_failure.dart';
import '../../../core/network/cancellation_signal.dart';
import '../../../core/pagination/page_list_controller.dart';
import '../../auth/application/auth_providers.dart';
import '../domain/artwork.dart';
import '../domain/bookmark_visibility.dart';
import '../domain/feed_query.dart';
import 'artwork_account_scope.dart';
import 'artwork_feed_state.dart';
import 'artwork_providers.dart';
import 'bookmark_controller.dart';

final artworkFeedProvider = NotifierProvider.autoDispose
    .family<ArtworkFeedController, ArtworkFeedState, FeedQuery>(
      ArtworkFeedController.new,
    );

final class ArtworkFeedController extends PageListController<Artwork> {
  ArtworkFeedController(this.query);

  final FeedQuery query;

  @override
  ArtworkFeedState build() {
    final repository = ref.watch(artworkRepositoryProvider);
    final scope = ref.watch(artworkAccountScopeProvider);
    if (query is BookmarksFeedQuery) {
      ref.watch(currentUserIdProvider);
      ref.listen(bookmarkCollectionsRevisionProvider, (_, _) {
        scheduleMicrotask(() {
          if (ref.mounted) unawaited(refresh());
        });
      });
    }
    return initialize(
      identity: (repository, scope),
      readIdentity: () => (
        ref.read(artworkRepositoryProvider),
        ref.read(artworkAccountScopeProvider),
      ),
      loadPage: ({cursor, cancellation}) async {
        if (query
            case BookmarksFeedQuery(
              :final userId,
              visibility: BookmarkVisibility.private,
            )
            when userId != ref.read(currentUserIdProvider)) {
          throw const AppFailure(AppFailureKind.permissionDenied);
        }
        final controller = ref.read(bookmarkControllerProvider.notifier);
        final revision = controller.snapshotRevision;
        final page = await repository.fetchFeed(
          query,
          cursor: cursor,
          cancellation: cancellation,
        );
        cancellation?.throwIfCancelled();
        if (!ref.mounted || scope != ref.read(artworkAccountScopeProvider)) {
          throw const RequestCancelled();
        }
        if (page.snapshotSavedAt == null) {
          for (final item in page.items) {
            controller.acceptSnapshot(item, requestRevision: revision);
          }
        }
        return page;
      },
      itemId: (item) => item.id,
      includeItem: (item) => switch (query) {
        RelatedFeedQuery(:final artworkId) => item.id != artworkId,
        _ => true,
      },
    );
  }
}

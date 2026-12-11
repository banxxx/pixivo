import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/errors/app_failure.dart';
import '../../../core/network/cancellation_signal.dart';
import '../../../core/network/bounded_read.dart';
import '../../../core/pagination/page_list_controller.dart';
import '../../auth/application/auth_providers.dart';
import '../../content_control/application/content_control_providers.dart';
import '../../content_control/application/official_mute_provider.dart';
import '../domain/artwork.dart';
import '../domain/bookmark_visibility.dart';
import '../domain/feed_query.dart';
import 'artwork_account_scope.dart';
import 'artwork_feed_state.dart';
import 'artwork_providers.dart';
import 'bookmark_controller.dart';
import 'favorites_scope.dart';
import 'feed_rate_limits.dart';

final artworkFeedProvider = NotifierProvider.autoDispose
    .family<ArtworkFeedController, ArtworkFeedState, FeedQuery>(
      ArtworkFeedController.new,
    );

/// A tag name belongs to the captured account and repository. Provider rebuilds
/// must not issue its old query while a scope-invalidated page is unmounting.
final bookmarkTagFeedProvider = NotifierProvider.autoDispose
    .family<
      ArtworkFeedController,
      ArtworkFeedState,
      (FavoritesScope, FeedQuery)
    >((key) => ArtworkFeedController(key.$2, expectedFavoritesScope: key.$1));

final class ArtworkFeedController extends PageListController<Artwork> {
  ArtworkFeedController(this.query, {this.expectedFavoritesScope});

  final FeedQuery query;
  final FavoritesScope? expectedFavoritesScope;

  @override
  ArtworkFeedState build() {
    final repository = ref.watch(artworkRepositoryProvider);
    final scope = ref.watch(artworkAccountScopeProvider);
    final officialMutes = ref.watch(
      officialMuteProvider.select((state) => state.value),
    );
    final localFilters = ref.watch(
      contentControlsProvider.select(
        (state) => (state.value.hideAi, state.value.reduceSensitive),
      ),
    );
    final accountFilters = ref.watch(
      accountContentProvider.select(
        (state) => (state.value?.showAi, state.value?.restrictedMode),
      ),
    );
    if (query is BookmarksFeedQuery) {
      ref.watch(currentUserIdProvider);
      ref.listen(bookmarkCollectionsRevisionProvider, (_, _) {
        scheduleMicrotask(() {
          if (ref.mounted) unawaited(refresh());
        });
      });
    }
    return initialize(
      rateLimit: query is RecommendedFeedQuery
          ? ref
                .watch(feedRateLimitsProvider)
                .forEndpoint(repository, FeedRateLimitScope.artworkRecommended)
          : null,
      identity: (
        repository,
        scope,
        localFilters,
        accountFilters,
        officialMutes,
      ),
      readIdentity: () => (
        ref.read(artworkRepositoryProvider),
        ref.read(artworkAccountScopeProvider),
        ref.read(
          contentControlsProvider.select(
            (state) => (state.value.hideAi, state.value.reduceSensitive),
          ),
        ),
        ref.read(
          accountContentProvider.select(
            (state) => (state.value?.showAi, state.value?.restrictedMode),
          ),
        ),
        ref.read(officialMuteProvider.select((state) => state.value)),
      ),
      loadPage: ({cursor, cancellation}) async {
        if (expectedFavoritesScope != null &&
            expectedFavoritesScope != ref.read(favoritesScopeProvider)) {
          throw const RequestCancelled();
        }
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
        final page = query is RecommendedFeedQuery
            ? await boundedRead(
                (signal) => repository.fetchFeed(
                  query,
                  cursor: cursor,
                  cancellation: signal,
                ),
                cancellation: cancellation,
              )
            : await repository.fetchFeed(
                query,
                cursor: cursor,
                cancellation: cancellation,
              );
        cancellation?.throwIfCancelled();
        if (!ref.mounted ||
            scope != ref.read(artworkAccountScopeProvider) ||
            (expectedFavoritesScope != null &&
                expectedFavoritesScope != ref.read(favoritesScopeProvider))) {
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
      includeItem: (item) {
        if (query case RelatedFeedQuery(:final artworkId)
            when item.id == artworkId) {
          return false;
        }
        if ((officialMutes?.matches(item) ?? item.isMuted == true) &&
            query is! ArtistWorksFeedQuery) {
          return false;
        }
        if (localFilters.$1 && item.isAiGenerated) return false;
        if ((localFilters.$2 || accountFilters.$2 == true) &&
            item.isSensitive) {
          return false;
        }
        return true;
      },
    );
  }
}

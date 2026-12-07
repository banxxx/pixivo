import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/pagination/page_list_state.dart';
import '../../artworks/application/artwork_account_scope.dart';
import '../../auth/application/auth_providers.dart';
import '../../novels/application/novel_providers.dart';
import '../../artworks/application/artwork_providers.dart';
import 'artist_providers.dart';
import 'artist_link_actions_provider.dart';

enum ArtistSection { illustration, manga, novels, bookmarks, about }

enum FollowingSection { illustration, manga, novels }

final artistBrowseScopeProvider = Provider<Object>(
  (ref) => (
    ref.watch(artworkAccountScopeProvider),
    ref.watch(currentUserIdProvider),
    ref.watch(artistRepositoryProvider),
    ref.watch(artworkRepositoryProvider),
    ref.watch(novelRepositoryProvider),
  ),
);
final followingClockProvider = Provider<DateTime Function()>(
  (ref) => DateTime.now,
);
final artistInteractionScopeProvider = Provider<Object>(
  (ref) => (
    ref.watch(artworkAccountScopeProvider),
    ref.watch(currentUserIdProvider),
    ref.watch(artistRepositoryProvider),
    ref.watch(artistLinkActionsProvider),
  ),
);

PageListState<T> projectArtistItems<T>(
  PageListState<T> source,
  bool Function(T) include,
) {
  final items = source.items.where(include).toList();
  return PageListState<T>(
    items: items,
    nextCursor: source.nextCursor,
    hasLoaded: source.hasLoaded,
    isInitialLoading: source.isInitialLoading,
    isRefreshing: source.isRefreshing,
    isLoadingMore: source.isLoadingMore,
    initialError: source.initialError,
    refreshError: source.refreshError,
    loadMoreError: source.loadMoreError,
    requiresManualLoad:
        source.requiresManualLoad ||
        (items.isEmpty && source.nextCursor != null),
    cursorLoopDetected: source.cursorLoopDetected,
    snapshotSavedAt: source.snapshotSavedAt,
  );
}

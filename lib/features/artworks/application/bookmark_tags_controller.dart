import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/errors/app_failure.dart';
import '../../../core/pagination/page_list_controller.dart';
import '../../../core/pagination/page_list_state.dart';
import '../../auth/application/auth_providers.dart';
import '../domain/bookmark_tag.dart';
import '../domain/bookmark_tags_query.dart';
import '../domain/bookmark_visibility.dart';
import 'artwork_account_scope.dart';
import 'artwork_providers.dart';
import 'bookmark_controller.dart';

typedef BookmarkTagsState = PageListState<BookmarkTag>;

final bookmarkTagsProvider = NotifierProvider.autoDispose
    .family<BookmarkTagsController, BookmarkTagsState, BookmarkTagsQuery>(
      BookmarkTagsController.new,
    );

final class BookmarkTagsController extends PageListController<BookmarkTag> {
  BookmarkTagsController(this.query);

  final BookmarkTagsQuery query;

  @override
  BookmarkTagsState build() {
    final repository = ref.watch(artworkRepositoryProvider);
    final scope = ref.watch(artworkAccountScopeProvider);
    final userId = ref.watch(currentUserIdProvider);
    ref.listen(bookmarkCollectionsRevisionProvider, (_, _) {
      scheduleMicrotask(() {
        if (ref.mounted) unawaited(refresh());
      });
    });
    return initialize(
      identity: (repository, scope, userId),
      readIdentity: () => (
        ref.read(artworkRepositoryProvider),
        ref.read(artworkAccountScopeProvider),
        ref.read(currentUserIdProvider),
      ),
      loadPage: ({cursor, cancellation}) {
        if (query.visibility == BookmarkVisibility.private &&
            query.userId != userId) {
          throw const AppFailure(AppFailureKind.permissionDenied);
        }
        return repository.fetchBookmarkTags(
          query,
          cursor: cursor,
          cancellation: cancellation,
        );
      },
      itemId: (tag) => tag.name,
    );
  }
}

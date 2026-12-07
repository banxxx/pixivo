import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/pagination/page_list_controller.dart';
import '../../../core/pagination/page_list_state.dart';
import '../../artists/application/artist_providers.dart';
import '../../artists/domain/artist_preview.dart';
import '../../artists/domain/artist_query.dart';
import 'blocking_scope.dart';

typedef BlockingSearchKey = (String, Object);

/// An add-page search belongs to its original dependency scope. It must never
/// replay the old search word through a newly selected account/repository.
final blockingArtistSearchProvider = NotifierProvider.autoDispose
    .family<
      BlockingArtistSearch,
      PageListState<ArtistPreview>,
      BlockingSearchKey
    >(BlockingArtistSearch.new);

class BlockingArtistSearch extends PageListController<ArtistPreview> {
  BlockingArtistSearch(this.key);
  final BlockingSearchKey key;
  @override
  PageListState<ArtistPreview> build() {
    final scope = ref.watch(blockingScopeProvider);
    if (scope != key.$2) return PageListState();
    final repository = ref.read(artistRepositoryProvider);
    return initialize(
      identity: scope,
      readIdentity: () => ref.read(blockingScopeProvider),
      loadPage: ({cursor, cancellation}) => repository.fetchArtists(
        ArtistQuery.search(key.$1),
        cursor: cursor,
        cancellation: cancellation,
      ),
      itemId: (item) => item.artist.id!,
      includeItem: (item) => item.artist.id?.isNotEmpty == true,
    );
  }
}

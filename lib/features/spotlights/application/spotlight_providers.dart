import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/pagination/page_list_controller.dart';
import '../../../core/pagination/page_list_state.dart';
import '../../artworks/application/artwork_account_scope.dart';
import '../domain/spotlight.dart';
import '../data/spotlight_repository.dart';

final spotlightRepositoryProvider = Provider<SpotlightRepository>(
  (ref) => DemoSpotlightRepository(),
);
final spotlightFeedProvider = NotifierProvider.autoDispose
    .family<SpotlightFeed, PageListState<SpotlightArticle>, SpotlightCategory>(
      SpotlightFeed.new,
    );

class SpotlightFeed extends PageListController<SpotlightArticle> {
  SpotlightFeed(this.category);
  final SpotlightCategory category;
  @override
  PageListState<SpotlightArticle> build() {
    final repo = ref.watch(spotlightRepositoryProvider),
        scope = ref.watch(artworkAccountScopeProvider);
    return initialize(
      identity: (repo, scope),
      readIdentity: () => (
        ref.read(spotlightRepositoryProvider),
        ref.read(artworkAccountScopeProvider),
      ),
      loadPage: ({cursor, cancellation}) =>
          repo.fetch(category, cursor: cursor, cancellation: cancellation),
      itemId: (v) => v.id,
    );
  }
}

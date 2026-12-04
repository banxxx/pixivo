import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../shared/widgets/page_header.dart';
import '../../artworks/application/artwork_account_scope.dart';
import '../../artworks/application/artwork_feed_controller.dart';
import '../../artworks/domain/feed_query.dart';
import '../../artworks/presentation/widgets/artwork_feed_view.dart';

class HomePage extends ConsumerWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    const query = FeedQuery.recommended();
    final scope = ref.watch(artworkAccountScopeProvider);
    final feed = ref.watch(artworkFeedProvider(query));
    final controller = ref.read(artworkFeedProvider(query).notifier);
    return SafeArea(
      bottom: false,
      child: ArtworkFeedView(
        state: feed,
        onRefresh: controller.refresh,
        onLoadMore: controller.loadMore,
        scrollKey: const PageStorageKey('home-scroll'),
        scrollIdentity: (query, controller, scope),
        slivers: [
          SliverToBoxAdapter(
            child: PageHeader(
              title: '推荐',
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    tooltip: '我的收藏',
                    onPressed: () => context.push('/bookmarks'),
                    icon: const Icon(Icons.favorite_border_rounded),
                  ),
                  IconButton(
                    tooltip: '搜索作品',
                    onPressed: () => context.push('/search'),
                    icon: const Icon(Icons.search),
                  ),
                ],
              ),
            ),
          ),
          ArtworkFeedSliver(
            state: feed,
            onRefresh: controller.refresh,
            onLoadMore: controller.loadMore,
            emptyTitle: '暂时没有推荐作品',
          ),
          const SliverToBoxAdapter(child: SizedBox(height: 110)),
        ],
      ),
    );
  }
}

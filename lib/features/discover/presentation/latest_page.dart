import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../artworks/application/artwork_account_scope.dart';
import '../../artworks/application/artwork_feed_controller.dart';
import '../../artworks/domain/feed_query.dart';
import '../../artworks/presentation/widgets/artwork_feed_view.dart';

class LatestPage extends ConsumerStatefulWidget {
  const LatestPage({super.key});

  @override
  ConsumerState<LatestPage> createState() => _LatestPageState();
}

class _LatestPageState extends ConsumerState<LatestPage> {
  ArtworkContentType _contentType = ArtworkContentType.illustration;

  @override
  Widget build(BuildContext context) {
    final query = FeedQuery.latest(contentType: _contentType);
    final scope = ref.watch(artworkAccountScopeProvider);
    final feed = ref.watch(artworkFeedProvider(query));
    final controller = ref.read(artworkFeedProvider(query).notifier);
    return Scaffold(
      appBar: AppBar(
        title: const Text('新作广场'),
        leading: BackButton(
          onPressed: () {
            if (context.canPop()) {
              context.pop();
            } else {
              context.go('/discover');
            }
          },
        ),
      ),
      body: SafeArea(
        top: false,
        child: ArtworkFeedView(
          state: feed,
          onRefresh: controller.refresh,
          onLoadMore: controller.loadMore,
          scrollKey: const PageStorageKey('latest-scroll'),
          scrollIdentity: (query, controller, scope),
          slivers: [
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                child: Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  children: [
                    for (final type in ArtworkContentType.values)
                      ChoiceChip(
                        label: Text(
                          type == ArtworkContentType.illustration ? '插画' : '漫画',
                        ),
                        selected: _contentType == type,
                        onSelected: (_) => setState(() => _contentType = type),
                      ),
                  ],
                ),
              ),
            ),
            ArtworkFeedSliver(
              state: feed,
              onRefresh: controller.refresh,
              onLoadMore: controller.loadMore,
              emptyTitle: '暂时没有新作',
              emptyMessage: '稍后下拉刷新。',
            ),
            const SliverToBoxAdapter(child: SizedBox(height: 24)),
          ],
        ),
      ),
    );
  }
}

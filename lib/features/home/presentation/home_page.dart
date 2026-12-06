import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../../shared/widgets/page_header.dart';
import '../../artworks/application/artwork_account_scope.dart';
import '../../artworks/application/artwork_feed_controller.dart';
import '../application/home_category_feed.dart';
import '../../settings/domain/interaction_preferences.dart';
import '../../settings/presentation/interaction_page.dart' show startupLabel;
import '../../novels/presentation/novel_browse_page.dart' show NovelFeedList;
import '../../novels/domain/novel.dart';
import '../../artworks/presentation/widgets/artwork_feed_view.dart';

class HomePage extends ConsumerWidget {
  const HomePage({this.category = StartupDestination.recommended, super.key});
  final StartupDestination category;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final categories = SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: [
          for (final destination in [
            StartupDestination.recommended,
            StartupDestination.illustration,
            StartupDestination.manga,
            StartupDestination.animation,
            StartupDestination.novel,
          ])
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: ChoiceChip(
                key: ValueKey('home-category-${destination.name}'),
                label: Text(startupLabel(context.l10n, destination)),
                selected: category == destination,
                onSelected: (_) => context.go(destination.location),
              ),
            ),
        ],
      ),
    );
    if (category == StartupDestination.novel) {
      return SafeArea(
        bottom: false,
        child: Column(
          children: [
            PageHeader(title: context.l10n.navigationHome),
            categories,
            Expanded(
              child: NovelFeedList(
                query: NovelQuery(kind: NovelFeedKind.recommended),
              ),
            ),
          ],
        ),
      );
    }
    final query = homeFeedQuery(category);
    final scope = ref.watch(artworkAccountScopeProvider);
    final feed = ref.watch(homeCategoryFeedProvider(category));
    final controller = ref.read(artworkFeedProvider(query).notifier);
    return SafeArea(
      bottom: false,
      child: ArtworkFeedView(
        state: feed,
        onRefresh: controller.refresh,
        onLoadMore: controller.loadMore,
        scrollKey: PageStorageKey('home-scroll-${category.name}'),
        scrollIdentity: (query, controller, scope, category),
        slivers: [
          SliverToBoxAdapter(
            child: PageHeader(
              title: context.l10n.navigationHome,
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    tooltip: context.l10n.myBookmarks,
                    onPressed: () => context.push('/bookmarks'),
                    icon: const Icon(Icons.favorite_border_rounded),
                  ),
                  IconButton(
                    tooltip: context.l10n.discoverPageTooltip,
                    onPressed: () => context.push('/search'),
                    icon: const Icon(Icons.search),
                  ),
                ],
              ),
            ),
          ),
          SliverToBoxAdapter(child: categories),
          ArtworkFeedSliver(
            state: feed,
            onRefresh: controller.refresh,
            onLoadMore: controller.loadMore,
            emptyTitle: context.l10n.artworkDetailPageEmptyTitle,
          ),
          const SliverToBoxAdapter(child: SizedBox(height: 110)),
        ],
      ),
    );
  }
}

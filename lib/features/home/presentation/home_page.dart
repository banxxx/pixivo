import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../../shared/widgets/app_glyph.dart';
import '../../discover/application/discovery_providers.dart';
import '../../discover/presentation/trending_tags_page.dart';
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
    final header = _HomeHeader(category: category);
    if (category == StartupDestination.novel) {
      return SafeArea(
        bottom: false,
        child: Column(
          children: [
            header,
            const _TrendingStrip(),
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
        onRefresh: () async {
          await Future.wait([controller.refresh(), refreshTrendingTags(ref)]);
        },
        onLoadMore: controller.loadMore,
        scrollKey: PageStorageKey('home-scroll-${category.name}'),
        scrollIdentity: (query, controller, scope, category),
        slivers: [
          SliverToBoxAdapter(child: header),
          const SliverToBoxAdapter(child: _TrendingStrip()),
          const SliverToBoxAdapter(child: SizedBox(height: 8)),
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

class _HomeHeader extends StatelessWidget {
  const _HomeHeader({required this.category});
  final StartupDestination category;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final textScale = MediaQuery.textScalerOf(context).scale(18) / 18;
    return SizedBox(
      key: const ValueKey('home-header'),
      height: 48 * textScale.clamp(1, 2.5),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Row(
          children: [
            Expanded(
              child: SingleChildScrollView(
                key: const PageStorageKey('home-category-tabs'),
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    for (final destination in [
                      StartupDestination.recommended,
                      StartupDestination.illustration,
                      StartupDestination.animation,
                      StartupDestination.manga,
                      StartupDestination.novel,
                    ])
                      Padding(
                        padding: const EdgeInsets.only(right: 20),
                        child: Semantics(
                          button: true,
                          selected: category == destination,
                          child: InkWell(
                            key: ValueKey('home-category-${destination.name}'),
                            onTap: () => context.go(destination.location),
                            child: SizedBox(
                              height: 48 * textScale.clamp(1, 2.5),
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Text(
                                    startupLabel(context.l10n, destination),
                                    style: TextStyle(
                                      fontSize: category == destination
                                          ? 18
                                          : 13,
                                      height: category == destination
                                          ? 30 / 18
                                          : 20 / 13,
                                      fontWeight: category == destination
                                          ? FontWeight.w600
                                          : FontWeight.w400,
                                      color: category == destination
                                          ? colors.onSurface
                                          : colors.onSurfaceVariant,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Container(
                                    width: 18,
                                    height: 2,
                                    decoration: BoxDecoration(
                                      color: category == destination
                                          ? colors.primary
                                          : Colors.transparent,
                                      borderRadius: BorderRadius.circular(1),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            SizedBox(
              width: 40,
              child: IconButton(
                tooltip: context.l10n.discoverPageTooltip,
                onPressed: () => context.push('/search'),
                icon: const AppGlyphIcon(AppGlyph.search, size: 20),
              ),
            ),
            const SizedBox(width: 8),
            SizedBox(
              width: 40,
              child: IconButton(
                tooltip: context.l10n.browseRankingCalendar,
                onPressed: () => context.push('/rankings'),
                icon: const AppGlyphIcon(AppGlyph.calendar, size: 20),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TrendingStrip extends ConsumerWidget {
  const _TrendingStrip();
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tags = ref.watch(trendingTagsProvider);
    final colors = Theme.of(context).colorScheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: colors.outlineVariant)),
      ),
      child: SizedBox(
        key: const ValueKey('home-trending'),
        height:
            33 * (MediaQuery.textScalerOf(context).scale(10) / 10).clamp(1, 2),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            children: [
              InkWell(
                onTap: () => context.push('/trending-tags'),
                child: Row(
                  children: [
                    const AppGlyphIcon(
                      AppGlyph.flame,
                      size: 13,
                      color: Color(0xFFF59E0B),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      context.l10n.browseTrends,
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: SingleChildScrollView(
                  key: const PageStorageKey('home-trend-tags'),
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      if (tags.isLoading)
                        Text(
                          context.l10n.browseTagsLoading,
                          style: const TextStyle(fontSize: 10),
                        )
                      else if (tags.hasError)
                        TextButton(
                          onPressed: () => refreshTrendingTags(ref),
                          style: TextButton.styleFrom(padding: EdgeInsets.zero),
                          child: Text(
                            context.l10n.browseTagsRetry,
                            style: const TextStyle(fontSize: 10),
                          ),
                        )
                      else if (tags.value?.isEmpty ?? true)
                        Text(
                          context.l10n.discoverPageTitle2,
                          style: const TextStyle(fontSize: 10),
                        )
                      else
                        for (final tag in tags.value!.take(3))
                          Padding(
                            padding: const EdgeInsets.only(right: 12),
                            child: InkWell(
                              onTap: () =>
                                  context.push(trendingTagLocation(tag.name)),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 7,
                                ),
                                child: Text(
                                  '#${tag.name}',
                                  style: const TextStyle(fontSize: 10),
                                ),
                              ),
                            ),
                          ),
                    ],
                  ),
                ),
              ),
              SizedBox(
                width: 28,
                child: IconButton(
                  tooltip: context.l10n.discoverPageTitle,
                  padding: EdgeInsets.zero,
                  onPressed: () => context.push('/trending-tags'),
                  icon: AppGlyphIcon(
                    AppGlyph.chevronRight,
                    size: 13,
                    color: colors.onSurfaceVariant,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

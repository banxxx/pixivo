import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../../shared/widgets/app_glyph.dart';
import '../../artworks/application/artwork_account_scope.dart';
import '../../artworks/application/artwork_feed_controller.dart';
import '../../artworks/domain/feed_query.dart';
import '../../artworks/presentation/widgets/artwork_feed_view.dart';
import '../../spotlights/application/spotlight_providers.dart';
import '../../spotlights/domain/spotlight.dart';
import '../application/discovery_following_provider.dart';
import 'discovery_spotlight_banner.dart';

class DiscoverPage extends ConsumerStatefulWidget {
  const DiscoverPage({super.key});
  @override
  ConsumerState<DiscoverPage> createState() => _DiscoverPageState();
}

class _DiscoverPageState extends ConsumerState<DiscoverPage> {
  bool _restrictedOnly = false;
  @override
  Widget build(BuildContext context) {
    final scope = ref.watch(artworkAccountScopeProvider);
    ref.listen(artworkAccountScopeProvider, (_, _) {
      if (_restrictedOnly) setState(() => _restrictedOnly = false);
    });
    const query = FeedQuery.following();
    final state = ref.watch(discoveryFollowingProvider(_restrictedOnly));
    final controller = ref.read(artworkFeedProvider(query).notifier);
    final colors = Theme.of(context).colorScheme;
    return SafeArea(
      bottom: false,
      child: ArtworkFeedView(
        state: state,
        scrollKey: const PageStorageKey('discover-scroll'),
        scrollIdentity: ('discover', scope, controller, _restrictedOnly),
        onLoadMore: controller.loadMore,
        onRefresh: () async {
          await Future.wait([
            controller.refresh(),
            ref
                .read(spotlightFeedProvider(SpotlightCategory.all).notifier)
                .refresh(),
          ]);
        },
        slivers: [
          SliverToBoxAdapter(
            child: Padding(
              key: const ValueKey('discover-header'),
              padding: const EdgeInsets.fromLTRB(16, 20, 16, 12),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Semantics(
                          header: true,
                          child: Text(
                            context.l10n.navigationDiscover,
                            style: const TextStyle(
                              fontSize: 28,
                              height: 41 / 28,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          context.l10n.browseDiscoverSubtitle,
                          style: TextStyle(
                            fontSize: 12,
                            height: 17 / 12,
                            color: colors.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  SizedBox.square(
                    dimension: 40,
                    child: IconButton(
                      tooltip: context.l10n.discoverPageTooltip,
                      onPressed: () => context.push('/search'),
                      icon: const AppGlyphIcon(AppGlyph.search, size: 20),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SliverToBoxAdapter(child: DiscoverySpotlightBanner()),
          const SliverToBoxAdapter(child: _DiscoveryShortcuts()),
          SliverToBoxAdapter(
            child: Padding(
              key: const ValueKey('discover-following-header'),
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
              child: Row(
                children: [
                  Expanded(
                    child: InkWell(
                      key: const ValueKey('discover-following-all'),
                      onTap: () => context.push('/following'),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            context.l10n.browseFollowing,
                            style: const TextStyle(
                              fontSize: 18,
                              height: 26 / 18,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            context.l10n.browseFollowingLoaded(
                              state.items.length,
                            ),
                            style: TextStyle(
                              fontSize: 11,
                              height: 16 / 11,
                              color: colors.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  for (final restricted in [false, true])
                    Padding(
                      padding: const EdgeInsets.only(left: 12),
                      child: Semantics(
                        button: true,
                        selected: _restrictedOnly == restricted,
                        child: InkWell(
                          key: ValueKey('discover-filter-$restricted'),
                          onTap: () =>
                              setState(() => _restrictedOnly = restricted),
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(
                              minWidth: 32,
                              minHeight: 44,
                            ),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(
                                  restricted ? 'R18' : context.l10n.all,
                                  style: TextStyle(
                                    fontSize: 11,
                                    height: 16 / 11,
                                    fontWeight: _restrictedOnly == restricted
                                        ? FontWeight.w600
                                        : FontWeight.w400,
                                    color: _restrictedOnly == restricted
                                        ? colors.onSurface
                                        : colors.onSurfaceVariant,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Container(
                                  width: restricted ? 16 : 12,
                                  height: 2,
                                  color: _restrictedOnly == restricted
                                      ? colors.onSurface
                                      : Colors.transparent,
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
          ArtworkFeedSliver(
            state: state,
            onRefresh: controller.refresh,
            onLoadMore: controller.loadMore,
            fillRemaining: false,
            emptyTitle: _restrictedOnly
                ? context.l10n.browseRestrictedEmpty
                : context.l10n.browseFollowingEmpty,
            initialErrorTitle: context.l10n.browseFollowingFailed,
            retryLabel: context.l10n.browseFollowingRetry,
          ),
          const SliverToBoxAdapter(child: SizedBox(height: 110)),
        ],
      ),
    );
  }
}

class _DiscoveryShortcuts extends StatelessWidget {
  const _DiscoveryShortcuts();
  @override
  Widget build(BuildContext context) {
    final items = [
      (AppGlyph.trophy, context.l10n.browseRankings, '/rankings'),
      (AppGlyph.tag, context.l10n.discoverPageTitle, '/trending-tags'),
      (AppGlyph.users, context.l10n.recommendedArtists, '/artists/recommended'),
      (AppGlyph.sparkles, context.l10n.discoverPageLabel2, '/latest'),
    ];
    final colors = Theme.of(context).colorScheme;
    return Padding(
      key: const ValueKey('discover-shortcuts'),
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          for (final item in items)
            Flexible(
              child: SizedBox(
                width: 72,
                child: Semantics(
                  button: true,
                  label: item.$2,
                  excludeSemantics: true,
                  onTap: () => context.push(item.$3),
                  child: InkWell(
                    key: ValueKey('discover-entry-${item.$3}'),
                    onTap: () => context.push(item.$3),
                    child: Column(
                      children: [
                        Container(
                          width: 56,
                          height: 56,
                          decoration: BoxDecoration(
                            color: colors.primaryContainer,
                            shape: BoxShape.circle,
                          ),
                          child: Center(
                            child: AppGlyphIcon(
                              item.$1,
                              size: 24,
                              color: colors.primary,
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          item.$2,
                          textAlign: TextAlign.center,
                          style: const TextStyle(fontSize: 11, height: 16 / 11),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

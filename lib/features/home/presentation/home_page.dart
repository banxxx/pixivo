import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import 'home_loading.dart';

import '../../../core/errors/app_failure.dart';
import '../../../shared/widgets/connection_empty_state.dart';
import '../../../shared/widgets/app_action_feedback.dart';
import '../../../shared/widgets/rate_limit_state.dart';
import '../../../shared/widgets/app_glyph.dart';
import '../../../shared/widgets/browse_chrome.dart';
import '../../../shared/widgets/connection_recovery_notice.dart';
import '../../discover/application/discovery_providers.dart';
import '../../discover/presentation/trending_tags_page.dart';
import '../../artworks/application/artwork_account_scope.dart';
import '../../artworks/application/artwork_feed_controller.dart';
import '../application/home_category_feed.dart';
import '../application/home_connection_recovery.dart';
import '../../settings/application/app_preferences_provider.dart';
import '../../settings/domain/interaction_preferences.dart';
import '../../settings/presentation/interaction_page.dart' show startupLabel;
import '../../novels/presentation/novel_browse_page.dart' show NovelFeedList;
import '../../novels/application/novel_providers.dart';
import '../../novels/domain/novel.dart';
import '../../artworks/presentation/widgets/artwork_feed_view.dart';
import '../../artworks/presentation/widgets/artwork_grid.dart';

class HomePage extends ConsumerStatefulWidget {
  const HomePage({this.category = StartupDestination.recommended, super.key});
  final StartupDestination category;

  @override
  ConsumerState<HomePage> createState() => _HomePageState();
}

class _HomePageState extends ConsumerState<HomePage> {
  bool _refreshing = false, _offlineRetry = false, _serviceRetry = false;
  bool _serviceUpdated = false;
  Timer? _noticeTimer;
  int _operation = 0;
  StartupDestination get category => widget.category;

  @override
  void didUpdateWidget(covariant HomePage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.category != category) _reset();
  }

  void _reset() {
    _operation++;
    _refreshing = false;
    _offlineRetry = false;
    _serviceRetry = false;
    _serviceUpdated = false;
    _noticeTimer?.cancel();
  }

  @override
  void dispose() {
    _noticeTimer?.cancel();
    super.dispose();
  }

  bool _networkError(AppFailure? error) =>
      error?.kind == AppFailureKind.network ||
      error?.kind == AppFailureKind.timeout;

  Future<void> _refresh() async {
    if (category == StartupDestination.novel) return;
    final feed = ref.read(homeCategoryFeedProvider(category));
    if (_refreshing || feed.isInitialLoading || feed.isRefreshing) return;
    if (ref
        .read(
          artworkFeedProvider(ref.read(homeCategoryQueryProvider(category)))
              .notifier,
        )
        .rateLimitBlocked) {
      return;
    }
    final rateLimited =
        (feed.initialError ?? feed.refreshError ?? feed.loadMoreError)?.kind ==
        AppFailureKind.rateLimited;
    final identity = ref.read(homeRecoveryIdentityProvider(category));
    final sourceRoute = ModalRoute.of(context);
    final router = GoRouter.of(context);
    final sourceMatch = router.routerDelegate.currentConfiguration.last;
    final operation = ++_operation;
    final capturedCategory = category;
    final serviceRetry =
        feed.items.isEmpty &&
        (feed.initialError ?? feed.refreshError)?.kind ==
            AppFailureKind.serviceUnavailable;
    setState(() {
      _refreshing = true;
      _serviceRetry = serviceRetry;
      _serviceUpdated = false;
      _noticeTimer?.cancel();
      _offlineRetry =
          feed.items.isEmpty &&
          _networkError(feed.initialError ?? feed.refreshError);
    });
    ref.read(homeConnectionRecoveryProvider(category).notifier).dismiss();
    try {
      await Future.wait([
        ref
            .read(
              artworkFeedProvider(ref.read(homeCategoryQueryProvider(category)))
                  .notifier,
            )
            .refresh(),
        if (!_offlineRetry && !rateLimited && !serviceRetry)
          refreshTrendingTags(ref),
      ]);
      if (mounted &&
          sourceRoute?.isCurrent != false &&
          sourceMatch == router.routerDelegate.currentConfiguration.last &&
          operation == _operation &&
          capturedCategory == category &&
          identity == ref.read(homeRecoveryIdentityProvider(category)) &&
          serviceRetry) {
        final after = ref.read(homeCategoryFeedProvider(category));
        if (after.hasLoaded &&
            after.items.isNotEmpty &&
            after.initialError == null &&
            after.refreshError == null &&
            after.snapshotSavedAt == null) {
          setState(() => _serviceUpdated = true);
          _noticeTimer = Timer(const Duration(seconds: 4), () {
            if (mounted) setState(() => _serviceUpdated = false);
          });
        }
      }
    } finally {
      if (mounted &&
          operation == _operation &&
          capturedCategory == category &&
          identity == ref.read(homeRecoveryIdentityProvider(category))) {
        setState(() {
          _refreshing = false;
          _offlineRetry = false;
          _serviceRetry = false;
        });
      }
    }
  }

  Future<void> _refreshNovel() async {
    if (category != StartupDestination.novel) return;
    const query = NovelQuery(kind: NovelFeedKind.recommended);
    final feed = ref.read(novelFeedProvider(query));
    if (_refreshing || feed.isInitialLoading || feed.isRefreshing) return;
    final identity = ref.read(homeRecoveryIdentityProvider(category));
    final sourceRoute = ModalRoute.of(context);
    final router = GoRouter.of(context);
    final sourceMatch = router.routerDelegate.currentConfiguration.last;
    final operation = ++_operation;
    setState(() {
      _refreshing = true;
      _serviceUpdated = false;
      _noticeTimer?.cancel();
    });
    ref.read(homeConnectionRecoveryProvider(category).notifier).dismiss();
    try {
      await ref.read(novelFeedProvider(query).notifier).refresh();
    } finally {
      if (mounted &&
          sourceRoute?.isCurrent != false &&
          sourceMatch == router.routerDelegate.currentConfiguration.last &&
          operation == _operation &&
          category == StartupDestination.novel &&
          identity == ref.read(homeRecoveryIdentityProvider(category))) {
        setState(() => _refreshing = false);
      }
    }
  }

  Widget _connectionRecoveryNotice({
    required bool busy,
    required VoidCallback onTap,
  }) => AppPositionedFeedback(
    bottomObstruction: MediaQuery.paddingOf(context).bottom,
    child: ConnectionRecoveryNotice(
      buttonKey: const ValueKey('home-connection-refresh'),
      busy: busy,
      onTap: onTap,
    ),
  );

  @override
  Widget build(BuildContext context) {
    final header = _HomeHeader(category: category);
    ref.listen(homeRecoveryIdentityProvider(category), (_, _) {
      setState(_reset);
    });
    final recovery = ref.watch(homeConnectionRecoveryProvider(category));
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    // Leave the final pagination action reachable above floating feedback.
    final noticeSpace = recovery || _serviceUpdated
        ? 24 +
              (24 + MediaQuery.textScalerOf(context).scale(12) * 19 / 12 * 2)
                  .clamp(48.0, double.infinity)
        : 0.0;
    if (category == StartupDestination.novel) {
      const query = NovelQuery(kind: NovelFeedKind.recommended);
      final feed = ref.watch(novelFeedProvider(query));
      return SafeArea(
        bottom: false,
        child: Stack(
          children: [
            Column(
              children: [
                header,
                const _TrendingStrip(),
                Expanded(
                  child: NovelFeedList(
                    query: query,
                    bottomPadding: bottomInset + noticeSpace,
                  ),
                ),
              ],
            ),
            if (recovery && !_serviceUpdated)
              _connectionRecoveryNotice(
                busy: _refreshing || feed.isInitialLoading || feed.isRefreshing,
                onTap: _refreshNovel,
              ),
          ],
        ),
      );
    }
    final query = ref.watch(homeCategoryQueryProvider(category));
    final scope = ref.watch(artworkAccountScopeProvider);
    final feed = ref.watch(homeCategoryFeedProvider(category));
    final controller = ref.read(artworkFeedProvider(query).notifier);
    final offline =
        ref.watch(networkAccessProvider).value == NetworkAccess.offline;
    final emptyOffline =
        feed.items.isEmpty &&
        (_offlineRetry ||
            _networkError(feed.initialError ?? feed.refreshError));
    final failure = feed.initialError ?? feed.refreshError;
    final emptyRateLimited =
        feed.items.isEmpty && failure?.kind == AppFailureKind.rateLimited;
    final emptyService =
        feed.items.isEmpty &&
        (_serviceRetry || failure?.kind == AppFailureKind.serviceUnavailable);
    // AppShell extends content beneath its navigation; its 20 px top shadow is
    // not part of the actual navigation surface used by Y1's centered content.
    final bottom = (MediaQuery.paddingOf(context).bottom - 20).clamp(
      0.0,
      double.infinity,
    );
    return BrowseSurface.embedded(
      child: Stack(
        children: [
          ArtworkFeedView(
            state: feed,
            onRefresh: _refresh,
            onLoadMore: controller.loadMore,
            automaticLoadingEnabled: !offline && !recovery,
            scrollKey: PageStorageKey('home-scroll-${category.name}'),
            scrollIdentity: (query, controller, scope, category),
            slivers: [
              SliverToBoxAdapter(child: header),
              if (emptyOffline) ...[
                SliverToBoxAdapter(
                  child: Divider(
                    height: 1,
                    thickness: 1,
                    color: Theme.of(context).colorScheme.outlineVariant,
                  ),
                ),
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: Padding(
                    padding: EdgeInsets.only(bottom: bottom),
                    child: ConnectionEmptyState(
                      key: const ValueKey('home-offline'),
                      keyPrefix: 'home-offline',
                      icon: const AppGlyphIcon(AppGlyph.wifiOff, size: 28),
                      title: context.l10n.homeOfflineTitle,
                      titleLineHeight: 26 / 18,
                      message: context.l10n.homeOfflineBody,
                      primaryLabel: context.l10n.homeOfflineReload,
                      secondaryLabel: context.l10n.homeOfflineDownloads,
                      busy: _refreshing,
                      onPrimary: _refresh,
                      onSecondary: () =>
                          context.push('/downloads?offline=true'),
                    ),
                  ),
                ),
              ] else if (emptyService) ...[
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: Padding(
                    padding: EdgeInsets.only(bottom: bottom),
                    child: ConnectionEmptyState(
                      key: const ValueKey('home-service'),
                      keyPrefix: 'home-service',
                      icon: const AppGlyphIcon(AppGlyph.cloudOff, size: 28),
                      title: context.l10n.serviceHomeTitle,
                      titleLineHeight: 26 / 18,
                      message: context.l10n.serviceHomeBody,
                      primaryLabel: context.l10n.novelReload,
                      secondaryLabel: context.l10n.homeOfflineDownloads,
                      onPrimary: _refresh,
                      onSecondary: () =>
                          context.push('/downloads?offline=true'),
                      busy: _refreshing,
                    ),
                  ),
                ),
              ] else if (emptyRateLimited) ...[
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: Padding(
                    padding: EdgeInsets.only(bottom: bottom),
                    child: RateLimitEmptyState(
                      key: const ValueKey('home-rate-limit'),
                      keyPrefix: 'home-rate-limit',
                      failure: failure!,
                      onRetry: _refresh,
                    ),
                  ),
                ),
              ] else ...[
                const SliverToBoxAdapter(child: _TrendingStrip()),
                const SliverToBoxAdapter(child: SizedBox(height: 8)),
                ArtworkFeedSliver(
                  // Move the leading gap below the action without changing
                  // the grid position or the footer's total scroll extent.
                  loadMorePadding: recovery || _serviceUpdated
                      ? const EdgeInsets.fromLTRB(12, 0, 12, 24)
                      : const EdgeInsets.all(12),
                  artworkSliver: ArtworkGrid(
                    artworks: feed.items,
                    cardBuilder: (artwork) => ArtworkCard(
                      artwork: artwork,
                      presentation: ArtworkCardPresentation.home,
                    ),
                  ),
                  state: feed,
                  loadingWidget: const HomeArtworkSkeleton(
                    key: ValueKey('home-loading-skeleton'),
                  ),
                  onRefresh: _refresh,
                  onLoadMore: controller.loadMore,
                  emptyTitle: context.l10n.artworkDetailPageEmptyTitle,
                ),
                SliverToBoxAdapter(
                  child: SizedBox(
                    height: (bottomInset + noticeSpace).clamp(
                      110.0,
                      double.infinity,
                    ),
                  ),
                ),
              ],
            ],
          ),
          if (_serviceUpdated)
            AppPositionedFeedback(
              bottomObstruction: MediaQuery.paddingOf(context).bottom,
              child: Semantics(
                liveRegion: true,
                child: Material(
                  key: const ValueKey('home-service-updated'),
                  color: AppActionFeedback.surface(context),
                  borderRadius: BorderRadius.circular(12),
                  child: AppActionFeedback(
                    message: context.l10n.serviceHomeUpdated,
                  ),
                ),
              ),
            ),
          if (recovery && !_serviceUpdated)
            _connectionRecoveryNotice(
              busy: _refreshing || feed.isInitialLoading || feed.isRefreshing,
              onTap: _refresh,
            ),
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
        padding: const EdgeInsets.only(left: 16, right: 12),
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
                                          : 19 / 13,
                                      fontWeight: category == destination
                                          ? const FontWeight(500)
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
            SizedBox.square(
              dimension: 48,
              child: IconButton(
                tooltip: context.l10n.discoverPageTooltip,
                onPressed: () => context.push('/search'),
                icon: const AppGlyphIcon(AppGlyph.search, size: 20),
              ),
            ),
            SizedBox.square(
              dimension: 48,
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
    final items = tags.isReloading ? null : tags.value;
    final hasTags = items != null && items.isNotEmpty;
    final textSize = MediaQuery.textScalerOf(context).scale(10);
    final colors = Theme.of(context).colorScheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: colors.outlineVariant)),
      ),
      child: SizedBox(
        key: const ValueKey('home-trending'),
        height: 33 * (textSize / 10).clamp(1, 2),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 1),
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
                        height: 14 / 10,
                        fontWeight: const FontWeight(440),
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
                      if (tags.isLoading && !hasTags)
                        Text(
                          context.l10n.browseTagsLoading,
                          style: const TextStyle(fontSize: 10),
                        )
                      else if (tags.hasError && !tags.isLoading) ...[
                        TextButton(
                          onPressed: () => refreshTrendingTags(ref),
                          style: TextButton.styleFrom(padding: EdgeInsets.zero),
                          child: Text(
                            hasTags && textSize > 15
                                ? context.l10n.retryRefresh
                                : context.l10n.browseTagsRetry,
                            style: const TextStyle(fontSize: 10),
                          ),
                        ),
                        if (hasTags) const SizedBox(width: 8),
                      ] else if (!hasTags)
                        Text(
                          context.l10n.discoverPageTitle2,
                          style: const TextStyle(fontSize: 10),
                        ),
                      if (hasTags)
                        for (final tag in items.take(3))
                          Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: InkWell(
                              onTap: () =>
                                  context.push(trendingTagLocation(tag.name)),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 7,
                                ),
                                child: Text(
                                  '#${tag.name}',
                                  style: const TextStyle(
                                    fontSize: 10,
                                    height: 14 / 10,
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
                width: 28,
                child: IconButton(
                  tooltip: context.l10n.discoverPageTitle,
                  alignment: Alignment.centerRight,
                  padding: EdgeInsets.zero,
                  onPressed: () => context.push('/trending-tags'),
                  icon: AppGlyphIcon(
                    AppGlyph.chevronRight,
                    size: 13,
                    color: BrowseSurface.mutedIcon(context),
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

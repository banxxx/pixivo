import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../search/application/demo_search_order.dart';
import '../../search/presentation/search_style.dart';
import '../../search/presentation/search_failure.dart';
import '../../../shared/widgets/reading_recovery.dart';
import '../../../shared/widgets/page_header.dart';
import '../../discover/presentation/ranking_colors.dart';
import '../../../shared/widgets/app_glyph.dart';
import '../../../shared/widgets/app_loading.dart';
import '../application/novel_providers.dart';
import '../application/novel_ranking_providers.dart';
import '../../artworks/application/artwork_account_scope.dart';
import '../domain/novel.dart';
import 'novel_discovery_widgets.dart';
import 'novel_ranking_row.dart';
import 'novel_widgets.dart';
import 'novel_loading.dart';
import 'novel_connection_recovery_notice.dart';

class NovelBrowsePage extends ConsumerWidget {
  const NovelBrowsePage({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    const recommendation = NovelQuery();
    const week = NovelQuery(
      kind: NovelFeedKind.ranking,
      ranking: NovelRanking.week,
    );
    final state = ref.watch(novelFeedProvider(recommendation));
    final controller = ref.read(novelFeedProvider(recommendation).notifier);
    final weekly = ref.watch(novelRankingFeedProvider(week));
    final weeklyController = ref.read(novelRankingFeedProvider(week).notifier);
    final scope = ref.watch(novelRankingScopeProvider);
    final l = context.l10n;
    final large =
        MediaQuery.textScalerOf(context).scale(14) > 21 ||
        MediaQuery.sizeOf(context).width < 350;
    final visible = state.items
        .where((n) => ref.watch(novelGateProvider(n)) == null)
        .take(3)
        .toList();
    final hot = <({Novel novel, int order})>[
      for (var i = 0; i < weekly.items.length; i++)
        if (ref.watch(novelGateProvider(weekly.items[i])) == null)
          (novel: weekly.items[i], order: i + 1),
    ].take(5).toList();
    final updating = state.isInitialLoading || state.isRefreshing;
    final colors = rankingColors(context);
    final cardHeight = novelRecommendationHeight(context, large);
    final shortcutStyle = TextButton.styleFrom(
      padding: const EdgeInsets.symmetric(horizontal: 6),
      minimumSize: const Size(48, 48),
      foregroundColor: colors.primary,
      textStyle: Theme.of(context).textTheme.bodyMedium
          ?.copyWith(fontSize: 12, fontWeight: FontWeight.w400),
    );
    Widget recommendations() {
      if (updating) {
        return NovelRecommendationSkeleton(large: large, height: cardHeight);
      }
      if (state.initialError != null) {
        return NovelDiscoveryMessage(
          name: 'nd-recommend-error',
          title: l.novelDiscoveryFailed,
          detail: novelFailureLabel(state.initialError),
          action: l.novelDiscoveryRetry,
          onAction: controller.refresh,
          height: cardHeight,
        );
      }
      if (visible.isEmpty) {
        return NovelDiscoveryMessage(
          name: 'nd-recommend-empty',
          title: state.items.isEmpty
              ? l.novelDiscoveryEmpty
              : l.novelDiscoveryHidden,
          action: state.canLoadMore ? l.novelBrowsePageChild8 : l.retry,
          onAction: state.canLoadMore
              ? controller.loadMore
              : controller.refresh,
          height: cardHeight,
        );
      }
      return SizedBox(
        key: const ValueKey('nd-cards'),
        height: cardHeight,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          itemCount: visible.length,
          separatorBuilder: (_, _) => const SizedBox(width: 11),
          itemBuilder: (_, i) =>
              NovelRecommendationCard(novel: visible[i], large: large),
        ),
      );
    }

    // At regular size the actions fit beside the shortcuts and short tags.
    // Keep separate rows whenever the cards scroll or a tag needs more room.
    final width = MediaQuery.sizeOf(context).width;
    final regular =
        !large &&
        width >= 390 &&
        MediaQuery.textScalerOf(context).scale(12) <= 13;
    final trailingTag = visible.length < 3
        ? null
        : novelRecommendationTag(visible.last);
    final shareTagSpace = regular && (trailingTag?.length ?? 0) <= 2;
    return Theme(
      data: searchTheme(context),
      child: Scaffold(
        appBar: AppBar(
          backgroundColor: colors.surface,
          foregroundColor: colors.onSurface,
          toolbarHeight: 52,
          leadingWidth: 48,
          titleSpacing: 0,
          centerTitle: false,
          leading: IconButton(
            key: const ValueKey('nd-back'),
            tooltip: l.back,
            onPressed: () =>
                context.canPop() ? context.pop() : context.go('/discover'),
            icon: const AppGlyphIcon(AppGlyph.chevronLeft, size: 22),
          ),
          title: Text(
            l.novelDiscoveryTitle,
            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600),
          ),
          actions: [
            IconButton(
              key: const ValueKey('novel-search'),
              tooltip: l.novelBrowsePageTooltip2,
              onPressed: () => context.push('/search?type=novel'),
              icon: const AppGlyphIcon(AppGlyph.search, size: 22),
            ),
          ],
        ),
        bottomNavigationBar: Container(
          key: const ValueKey('nd-footer'),
          padding: EdgeInsets.only(
            bottom: MediaQuery.paddingOf(context).bottom,
          ),
          child: SizedBox(
            height: large ? 36 : 23,
            child: Center(
              child: Text(
                l.novelRankSourceOrder,
                style: TextStyle(fontSize: 9, color: colors.onSurfaceVariant),
              ),
            ),
          ),
        ),
        body: Stack(
          children: [
            RefreshIndicator(
              onRefresh: controller.refresh,
              child: ListView(
                key: PageStorageKey(('novel-discovery', scope)),
                padding: EdgeInsets.zero,
                physics: const AlwaysScrollableScrollPhysics(),
                children: [
                  NovelDiscoveryHeading(
                    compact: regular,
                    above: Padding(
                      padding: EdgeInsets.only(right: regular ? 132 : 0),
                      child: SingleChildScrollView(
                        key: const ValueKey('nd-shortcuts'),
                        scrollDirection: Axis.horizontal,
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                        child: Row(
                          children: [
                            TextButton(
                              key: const ValueKey('nd-rankings'),
                              style: shortcutStyle,
                              onPressed: () => context.push('/novels/rankings'),
                              child: Text(l.novelDiscoveryRanking),
                            ),
                            TextButton(
                              key: const ValueKey('nd-bookmarks'),
                              style: shortcutStyle,
                              onPressed: () =>
                                  context.push('/novels/bookmarks'),
                              child: Text(l.novelBookmarksPageTitle2),
                            ),
                            TextButton(
                              key: const ValueKey('nd-shelf'),
                              style: shortcutStyle,
                              onPressed: () =>
                                  context.push('/reading?type=novel'),
                              child: Text(l.novelDiscoveryShelf),
                            ),
                          ],
                        ),
                      ),
                    ),
                    title: l.novelDiscoveryForYou,
                    name: 'nd-recommend-heading',
                    action: updating
                        ? l.novelDiscoveryUpdating
                        : l.novelDiscoveryMore,
                    updating: updating,
                    onAction: () => context.push('/novels/recommended'),
                    extra: IconButton(
                      key: const ValueKey('nd-refresh'),
                      tooltip: l.novelDiscoveryRefresh,
                      color: colors.primary,
                      disabledColor: colors.rankingMuted,
                      onPressed: updating ? null : controller.refresh,
                      icon: const AppGlyphIcon(AppGlyph.refresh, size: 18),
                    ),
                  ),
                  if (state.refreshError != null && state.items.isNotEmpty)
                    NovelError(state.refreshError, controller.refresh),
                  NovelDiscoveryHeading(
                    compact: shareTagSpace,
                    above: recommendations(),
                    title: l.novelDiscoveryWeekly,
                    name: 'nd-week-heading',
                    action: l.novelDiscoveryWeekAction,
                    onAction: () => context.push('/novels/rankings?mode=week'),
                  ),
                  if (weekly.isInitialLoading)
                    const Padding(
                      padding: EdgeInsets.all(24),
                      child: Center(child: CircularProgressIndicator()),
                    )
                  else if (weekly.initialError != null)
                    NovelDiscoveryMessage(
                      name: 'nd-week-error',
                      title: l.novelDiscoveryWeekFailed,
                      detail: novelFailureLabel(weekly.initialError),
                      action: l.retry,
                      onAction: weeklyController.refresh,
                      height: 180,
                    )
                  else ...[
                    if (weekly.refreshError != null)
                      NovelError(weekly.refreshError, weeklyController.refresh),
                    if (hot.isEmpty)
                      NovelDiscoveryMessage(
                        name: 'nd-week-empty',
                        title: weekly.items.isEmpty
                            ? l.novelDiscoveryEmpty
                            : l.novelDiscoveryHidden,
                        action: l.novelDiscoveryWeekAction,
                        onAction: () =>
                            context.push('/novels/rankings?mode=week'),
                        height: 180,
                      ),
                    for (final entry in hot)
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: Column(
                          children: [
                            NovelRankingRow(
                              novel: entry.novel,
                              order: entry.order,
                              hero: false,
                              weeklyPreview: true,
                              large: large,
                            ),
                            Divider(
                              height: 1,
                              thickness: 1,
                              color: colors.outlineVariant,
                            ),
                          ],
                        ),
                      ),
                  ],
                ],
              ),
            ),
            NovelConnectionRecoveryNotice(
              query: recommendation,
              buttonKey: const ValueKey('novel-browse-connection-refresh'),
            ),
          ],
        ),
      ),
    );
  }
}

class NovelFeedList extends ConsumerWidget {
  const NovelFeedList({
    required this.query,
    this.header,
    this.bottomPadding = 0,
    this.moreLabelSize,
    this.emptyBuilder,
    this.itemBuilder,
    super.key,
  });
  final NovelQuery query;
  final Widget? header;
  final double bottomPadding;
  final double? moreLabelSize;
  final Widget Function(bool hasMore)? emptyBuilder;
  final Widget Function(BuildContext, Novel)? itemBuilder;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(novelFeedProvider(query));
    final search = query.kind == NovelFeedKind.search;
    final error =
        state.initialError ?? state.refreshError ?? state.loadMoreError;
    final size =
        moreLabelSize ?? (query.kind == NovelFeedKind.search ? 11.0 : null);
    final sampleOrder = query.kind == NovelFeedKind.search
        ? ref.watch(demoSearchOrderProvider(query))
        : null;
    final items = orderSamples(
      state.items,
      sampleOrder,
      (n) => n.bookmarkCount,
    );
    final controller = ref.read(novelFeedProvider(query).notifier);
    final scope = ref.watch(artworkAccountScopeProvider);
    Widget status(AppListStatus value, String key) => Padding(
      padding: EdgeInsets.symmetric(horizontal: itemBuilder == null ? 0 : 16),
      child: AppListStatusNotice(value, key: ValueKey(key)),
    );
    return RefreshIndicator(
      onRefresh: () {
        final current = ref.read(novelFeedProvider(query));
        if (search
            ? searchRetryBlocked(ref, error)
            : readingRetryBlocked(ref, error)) {
          return Future.value();
        }
        if (current.isInitialLoading || current.isRefreshing) {
          return Future.value();
        }
        return controller.refresh();
      },
      child: ListView.builder(
        key: PageStorageKey(('novels', query, scope, controller)),
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.symmetric(horizontal: itemBuilder == null ? 16 : 0)
            .copyWith(bottom: bottomPadding),
        itemCount: state.items.length + 2,
        itemBuilder: (context, index) {
          if (index == 0) {
            return Column(
              children: [
                ?header,
                if (state.isInitialLoading)
                  NovelListSkeleton(
                    key: const ValueKey('novel-list-skeleton'),
                    horizontalPadding: itemBuilder == null ? 0 : 16,
                  ),
                if (state.isRefreshing)
                  status(AppListStatus.refreshing, 'novel-list-refreshing'),
                if (state.initialError != null || state.refreshError != null)
                  search
                      ? SearchFailure(
                          error: error!,
                          title: novelFailureLabel(error),
                          onRetry: controller.refresh,
                          placement: state.items.isEmpty
                              ? MessagePlacement.page
                              : MessagePlacement.inline,
                        )
                      : ReadingRecovery(
                          error: error,
                          actionKey: const ValueKey('nf-retry'),
                          onRetry: controller.refresh,
                          retryLabel: context.l10n.retry,
                          placement: state.items.isEmpty
                              ? MessagePlacement.page
                              : MessagePlacement.inline,
                        ),
                if (state.hasLoaded &&
                    state.items.isEmpty &&
                    error == null &&
                    !state.isLoadingMore &&
                    !state.cursorLoopDetected &&
                    !state.isRefreshing &&
                    (emptyBuilder != null || state.nextCursor == null))
                  emptyBuilder?.call(state.nextCursor != null) ??
                      Padding(
                        padding: EdgeInsets.all(32),
                        child: Text(context.l10n.novelBrowsePageChild7),
                      ),
              ],
            );
          }
          if (index <= state.items.length) {
            return itemBuilder?.call(context, items[index - 1]) ??
                NovelRow(novel: items[index - 1]);
          }
          return Column(
            children: [
              if (state.isRefreshing && state.items.isNotEmpty)
                status(AppListStatus.retained, 'novel-list-retained'),
              if (state.isLoadingMore)
                status(AppListStatus.loadingMore, 'novel-list-appending')
              else if (state.loadMoreError != null &&
                  !state.isRefreshing &&
                  !state.cursorLoopDetected &&
                  state.refreshError == null)
                search
                    ? SearchFailure(
                        error: state.loadMoreError!,
                        title: novelFailureLabel(state.loadMoreError),
                        placement: MessagePlacement.footer,
                        retryKey: const ValueKey('nf-more'),
                        retryLabel: context.l10n.retryLoadMore,
                        onRetry: () => controller.loadMore(),
                      )
                    : ReadingRecovery(
                        error: state.loadMoreError,
                        placement: MessagePlacement.footer,
                        actionKey: const ValueKey('nf-more'),
                        retryLabel: context.l10n.retryLoadMore,
                        onRetry: controller.loadMore,
                      )
              else if (state.canLoadMore && state.refreshError == null)
                TextButton(
                  key: const ValueKey('nf-more'),
                  onPressed: controller.loadMore,
                  style: size != null && state.loadMoreError == null
                      ? TextButton.styleFrom(
                          minimumSize: const Size(48, 48),
                          foregroundColor: Theme.of(context)
                              .colorScheme
                              .onSurfaceVariant,
                          textStyle: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(
                                fontSize: size,
                                height: 13 / size,
                                fontWeight: FontWeight.w400,
                              ),
                        )
                      : null,
                  child: Text(
                    state.loadMoreError != null
                        ? context.l10n.retryLoadMore
                        : context.l10n.novelBrowsePageChild8,
                  ),
                ),
              if (state.cursorLoopDetected &&
                  !state.isRefreshing &&
                  state.refreshError == null)
                TextButton(
                  key: const ValueKey('nf-restart'),
                  onPressed: controller.refresh,
                  child: Text(context.l10n.commentsPageChild4),
                ),
              if (state.hasLoaded &&
                  state.items.isNotEmpty &&
                  state.nextCursor == null &&
                  state.snapshotSavedAt == null &&
                  !state.isRefreshing &&
                  !state.isLoadingMore &&
                  state.refreshError == null &&
                  state.loadMoreError == null &&
                  !state.cursorLoopDetected)
                status(AppListStatus.end, 'novel-list-end'),
            ],
          );
        },
      ),
    );
  }
}

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../../app/theme/app_theme.dart';
import '../../../shared/widgets/app_glyph.dart';
import '../../../shared/widgets/app_modal.dart';
import '../../../shared/widgets/app_switch.dart';
import '../../../shared/widgets/browse_chrome.dart';
import '../../../shared/widgets/page_header.dart';
import '../../artworks/application/artwork_account_scope.dart';
import '../../artworks/domain/feed_query.dart';
import '../../artworks/presentation/widgets/artwork_grid.dart';
import '../../artworks/presentation/widgets/artwork_login_message.dart';
import '../../artworks/presentation/widgets/artwork_snapshot_notice.dart';
import '../application/latest_browse_provider.dart';
import '../domain/latest_filters.dart';
import 'latest_artwork_card.dart';
import 'latest_filter_sheet.dart';

class LatestPage extends ConsumerStatefulWidget {
  const LatestPage({super.key});
  @override
  ConsumerState<LatestPage> createState() => _LatestPageState();
}

class _LatestPageState extends ConsumerState<LatestPage> {
  Future<void> _filters() async {
    final scope = ref.read(artworkAccountScopeProvider);
    final selected = await showAppBottomSheet<LatestFilters>(
      context: context,
      showDragHandle: false,
      barrierColor: Theme.of(context).brightness == Brightness.dark
          ? const Color(0x8F000000)
          : null,
      backgroundColor: Colors.transparent,
      builder: (_) =>
          LatestFilterSheet(initial: ref.read(latestFiltersProvider)),
    );
    if (mounted &&
        selected != null &&
        ref.read(artworkAccountScopeProvider) == scope) {
      ref.read(latestFiltersProvider.notifier).apply(selected);
    }
  }

  @override
  Widget build(BuildContext context) {
    final view = ref.watch(latestBrowseProvider), filters = view.filters;
    final actions = ref.watch(latestBrowseActionsProvider);
    final scope = ref.watch(artworkAccountScopeProvider);
    final l = context.l10n, colors = BrowseSurface.colorsOf(context);
    final noMatch =
        view.items.isEmpty &&
        (view.canLoadMore ||
            view.selected.any((entry) => entry.value.items.isNotEmpty) ||
            filters.kind != LatestKind.all ||
            filters.ai != LatestAi.all ||
            filters.period != LatestPeriod.all ||
            filters.multiplePagesOnly);
    String typeLabel(LatestKind type) => switch (type) {
      LatestKind.all => l.all,
      LatestKind.illustration => l.illustrations,
      LatestKind.manga => l.manga,
      LatestKind.ugoira => l.displayAnimation,
    };
    return BrowseSurface(
      body: SafeArea(
        child: Column(
          children: [
            BrowseBackHeader(
              key: const ValueKey('latest-header'),
              height: 48,
              title: l.discoverPageLabel2,
              homeWhenDirect: true,
              actions: [
                IconButton(
                  key: const ValueKey('latest-open-filter'),
                  tooltip: l.latestFilterTitle,
                  onPressed: _filters,
                  icon: const AppGlyphIcon(
                    AppGlyph.slidersHorizontal,
                    size: 22,
                  ),
                ),
                const SizedBox(width: 4),
              ],
            ),
            SizedBox(
              key: const ValueKey('latest-tabs'),
              width: double.infinity,
              height:
                  (MediaQuery.textScalerOf(context).scale(13) * 19 / 13 + 29)
                      .clamp(48.0, double.infinity),
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 5),
                child: Row(
                  children: [
                    for (final type in LatestKind.values)
                      Semantics(
                        selected: type == filters.kind,
                        inMutuallyExclusiveGroup: true,
                        child: InkWell(
                          key: ValueKey('latest-kind-${type.name}'),
                          onTap: () => ref
                              .read(latestFiltersProvider.notifier)
                              .apply(filters.copyWith(kind: type)),
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(
                              minWidth: 48,
                              minHeight: 48,
                            ),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 8,
                              ),
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Text(
                                    typeLabel(type),
                                    style: TextStyle(
                                      fontSize: 13,
                                      height: 19 / 13,
                                      fontWeight: type == filters.kind
                                          ? const FontWeight(480)
                                          : FontWeight.w400,
                                      color: type == filters.kind
                                          ? colors.onSurface
                                          : colors.onSurfaceVariant,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Container(
                                    width: 18,
                                    height: 2,
                                    color: type == filters.kind
                                        ? colors.primary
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
            Padding(
              key: const ValueKey('latest-filter-row'),
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  Icon(
                    Icons.schedule_outlined,
                    size: 12,
                    color: colors.onSurfaceVariant,
                  ),
                  const SizedBox(width: 5),
                  Expanded(
                    child: Text(
                      l.latestPublicationOrder,
                      style: TextStyle(
                        fontSize: 11,
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                  ),
                  AppGlyphIcon(
                    AppGlyph.sparklesOutline,
                    size: 14,
                    color: colors.onSurfaceVariant,
                  ),
                  const SizedBox(width: 7),
                  Text(
                    l.latestHideAi,
                    style: TextStyle(
                      fontSize: 11,
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                  Theme(
                    data: Theme.of(context).copyWith(
                      colorScheme: colors.copyWith(
                        primary: AppActionColors.of(context).fill,
                        onPrimary: AppActionColors.of(context).onFill,
                        surfaceContainerHighest: colors.outlineVariant,
                      ),
                    ),
                    child: AppSwitch(
                      inactiveBorder: colors.brightness == Brightness.dark
                          ? const Color(0xFF526175)
                          : colors.outlineVariant,
                      key: const ValueKey('latest-hide-ai'),
                      compact: true,
                      value: filters.ai == LatestAi.nonAi,
                      semanticLabel: l.latestHideAi,
                      onChanged: (v) => ref
                          .read(latestFiltersProvider.notifier)
                          .apply(
                            filters.copyWith(
                              ai: v ? LatestAi.nonAi : LatestAi.all,
                            ),
                          ),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: NotificationListener<ScrollNotification>(
                onNotification: (n) {
                  final forward =
                      (n is ScrollUpdateNotification &&
                          (n.scrollDelta ?? 0) > 0) ||
                      (n is OverscrollNotification && n.overscroll > 0);
                  if (n.depth == 0 &&
                      forward &&
                      n.metrics.extentAfter < 300 &&
                      view.canAutoLoadMore) {
                    unawaited(actions.loadMore(automatic: true));
                  }
                  return false;
                },
                child: RefreshIndicator(
                  onRefresh: actions.refresh,
                  child: CustomScrollView(
                    key: PageStorageKey(('latest-scroll', scope, filters.kind)),
                    physics: const AlwaysScrollableScrollPhysics(),
                    slivers: [
                      for (final entry in view.selected) ...[
                        if (entry.value.snapshotSavedAt case final savedAt?)
                          SliverToBoxAdapter(
                            child: ArtworkSnapshotNotice(
                              savedAt: savedAt,
                              onRefresh: () => actions.retry(entry.key),
                            ),
                          ),
                        if (entry.value.initialError != null ||
                            entry.value.refreshError != null ||
                            entry.value.loadMoreError != null ||
                            entry.value.cursorLoopDetected)
                          SliverToBoxAdapter(
                            child:
                                requiresArtworkLogin(
                                  entry.value.initialError ??
                                      entry.value.refreshError ??
                                      entry.value.loadMoreError,
                                )
                                ? const ArtworkLoginMessage(
                                    placement: MessagePlacement.inline,
                                  )
                                : Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 16,
                                    ),
                                    child: Row(
                                      children: [
                                        Expanded(
                                          child: Text(
                                            l.latestSourceFailed(
                                              entry.key ==
                                                      ArtworkContentType.manga
                                                  ? l.manga
                                                  : l.illustrations,
                                            ),
                                          ),
                                        ),
                                        TextButton(
                                          key: ValueKey(
                                            'latest-retry-${entry.key.name}',
                                          ),
                                          onPressed: () =>
                                              actions.retry(entry.key),
                                          child: Text(l.retry),
                                        ),
                                      ],
                                    ),
                                  ),
                          ),
                      ],
                      if (view.busy)
                        const SliverToBoxAdapter(
                          child: LinearProgressIndicator(),
                        ),
                      if (view.items.isNotEmpty)
                        ArtworkGrid(
                          artworks: view.items,
                          selectionEnabled: false,
                          // The statistics action includes the gap below each card.
                          mainAxisSpacing: 0,
                          cardBuilder: (a) =>
                              LatestArtworkCard(artwork: a, now: view.now),
                        )
                      else if (!view.busy && !view.hasProblem)
                        SliverToBoxAdapter(
                          child: PageMessage(
                            placement: MessagePlacement.section,
                            title: noMatch
                                ? l.searchLoadedEmpty
                                : l.latestPageEmptyTitle,
                            glyph: noMatch
                                ? AppGlyph.slidersHorizontal
                                : AppGlyph.sparklesFilled,
                          ),
                        ),
                      if (view.canLoadMore)
                        SliverToBoxAdapter(
                          child: Center(
                            child: TextButton(
                              key: const ValueKey('latest-load-more'),
                              onPressed: () => actions.loadMore(),
                              child: Text(
                                view.items.isEmpty
                                    ? l.continueLoading
                                    : l.loadMore,
                              ),
                            ),
                          ),
                        ),
                      SliverToBoxAdapter(
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                          child: Text(
                            l.latestLoadedNote,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 10,
                              height: 15 / 10,
                              color: colors.onSurfaceVariant,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

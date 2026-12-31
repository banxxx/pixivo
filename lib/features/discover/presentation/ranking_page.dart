import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../../core/config/demo_interactions.dart';
import '../../../core/config/demo_ranking.dart';
import '../../../shared/widgets/app_glyph.dart';
import '../../../shared/widgets/app_modal.dart';
import '../../../shared/widgets/page_header.dart';
import '../../artworks/application/artwork_account_scope.dart';
import '../../artworks/application/artwork_feed_controller.dart';
import '../../artworks/application/artwork_providers.dart';
import '../../artworks/domain/feed_query.dart';
import '../../novels/application/novel_ranking_providers.dart';
import '../../novels/domain/novel.dart';
import '../../artworks/presentation/widgets/artwork_feed_view.dart';
import '../application/ranking_date.dart';
import '../application/ranking_feed_projection.dart';
import '../domain/ranking_filters.dart';
import 'ranking_artwork_row.dart';
import 'ranking_colors.dart';
import 'ranking_controls.dart';
import 'ranking_date_sheet.dart';
import 'ranking_filter_sheet.dart';

class RankingPage extends ConsumerStatefulWidget {
  const RankingPage({this.now, super.key});
  final DateTime Function()? now;
  @override
  ConsumerState<RankingPage> createState() => _RankingPageState();
}

class _RankingPageState extends ConsumerState<RankingPage> {
  RankingFilters _filters = const RankingFilters();
  bool _ai = false;
  RankingMode get _mode => _ai ? RankingMode.dayAi : _filters.mode!;
  String? get _date => _filters.date;
  ArtworkAccountScope? _scope;

  String? _initialDate(DateTime today) {
    if (_date != null || !ref.read(demoInteractionsProvider)) return _date;
    return parseRankingDate(demoIssueDate)!.isAfter(today)
        ? null
        : demoIssueDate;
  }

  Future<void> _chooseDate() async {
    final scope = ref.read(artworkAccountScopeProvider);
    final clock =
        widget.now ?? ref.read<DateTime Function()>(rankingClockProvider);
    final today = rankingCalendarToday(clock());
    final initialDate = _initialDate(today);
    final period = _ai ? RankingMode.day : _filters.period;
    final selected = await showAppBottomSheet<String>(
      context: context,
      barrierColor: rankingBarrierColor(context),
      showDragHandle: false,
      backgroundColor: Colors.transparent,
      builder: (_) => RankingDateSheet(
        initialDate: initialDate,
        today: today,
        mode: period,
        allowLatest: _date != null,
      ),
    );
    if (mounted &&
        selected != null &&
        scope == ref.read(artworkAccountScopeProvider)) {
      setState(
        () => _filters = _filters.copyWith(
          date: selected,
          clearDate: selected.isEmpty,
        ),
      );
    }
  }

  Future<void> _chooseFilters() async {
    final scope = ref.read(artworkAccountScopeProvider);
    final repository = ref.read(artworkRepositoryProvider);
    final novelScope = ref.read(novelRankingScopeProvider);
    final clock =
        widget.now ?? ref.read<DateTime Function()>(rankingClockProvider);
    final today = rankingCalendarToday(clock());
    final initialDate = _initialDate(today);
    final selected = await showAppBottomSheet<RankingFilters>(
      context: context,
      barrierColor: rankingBarrierColor(context),
      showDragHandle: false,
      backgroundColor: Colors.transparent,
      builder: (_) => RankingFilterSheet(
        initial: _filters.copyWith(date: initialDate),
        today: today,
      ),
    );
    if (mounted &&
        selected != null &&
        selected.isSupported &&
        scope == ref.read(artworkAccountScopeProvider) &&
        repository == ref.read(artworkRepositoryProvider) &&
        novelScope == ref.read(novelRankingScopeProvider)) {
      if (selected.type == RankingType.novels) {
        await context.push<void>(
          Uri(
            path: '/novels/rankings',
            queryParameters: {
              'mode': novelRankingRouteValue(selected.novelRanking!),
              if (selected.date != null) 'date': selected.date!,
            },
          ).toString(),
        );
        return;
      }
      setState(() {
        _filters = selected;
        _ai = false;
      });
    }
  }

  void _selectTab(int index) => setState(() {
    _ai = index == 5;
    _filters = _filters.copyWith(
      type: RankingType.artworks,
      period: _ai
          ? RankingMode.day
          : index < 3
          ? RankingMode.values[index]
          : RankingMode.week,
      category: index == 3
          ? RankingCategory.newcomer
          : index == 4
          ? RankingCategory.original
          : RankingCategory.general,
    );
  });

  String _dateLabel(BuildContext context) {
    final demo = ref.watch(demoInteractionsProvider);
    final value = _date ?? (demo ? demoIssueDate : null);
    if (value == null) return context.l10n.rankingPageLabel;
    final date = parseRankingDate(value)!;
    final locale = context.l10n.localeName;
    if (_filters.period == RankingMode.month) {
      return DateFormat.yMMMM(locale).format(date);
    }
    // Only the bundled catalogue defines its periods in calendar weeks.
    if (_filters.period == RankingMode.week && demo) {
      return rankingWeekLabel(date, locale);
    }
    return DateFormat.yMMMMd(locale).format(date);
  }

  @override
  Widget build(BuildContext context) {
    final scope = ref.watch(artworkAccountScopeProvider);
    if (_scope != scope) {
      _scope = scope;
      _filters = const RankingFilters();
      _ai = false;
    }
    final query = FeedQuery.ranking(mode: _mode, date: _date);
    final source = ref.watch(artworkFeedProvider(query));
    final feed = rankingVisibleFeed(source, showAi: _filters.showAi);
    final filteredOut = source.items.isNotEmpty && feed.items.isEmpty;
    final controller = ref.read(artworkFeedProvider(query).notifier);
    final selectedTab = _ai ? 5 : _filters.tab;
    final l = context.l10n;
    final colors = rankingColors(context);
    final router = GoRouter.maybeOf(context);
    final canPop = router?.canPop() ?? Navigator.canPop(context);
    final labels = [
      l.dailyRanking,
      l.weeklyRanking,
      l.monthlyRanking,
      l.rankingNewcomer,
      l.rankingOriginal,
      l.latestOnlyAiTab,
    ];
    return Scaffold(
      backgroundColor: colors.surface,
      body: SafeArea(
        child: Column(
          children: [
            // The tab and date hit boxes meet in the gap above the date pill.
            // Keep the 52px header on top at the two navigation targets.
            Stack(
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: 43),
                  child: RankingTabs(
                    labels: labels,
                    selected: selectedTab,
                    colors: colors,
                    onSelect: _selectTab,
                  ),
                ),
                ConstrainedBox(
                  key: const ValueKey('ranking-header'),
                  constraints: const BoxConstraints(minHeight: 52),
                  child: Row(
                    children: [
                      SizedBox(
                        width: 48,
                        height: 52,
                        child: IconButton(
                          tooltip: canPop
                              ? MaterialLocalizations.of(context)
                                    .backButtonTooltip
                              : l.settingsSectionsChild,
                          onPressed: () => canPop
                              ? (router != null
                                    ? router.pop()
                                    : Navigator.pop(context))
                              : router?.go('/home'),
                          padding: const EdgeInsets.only(left: 16, right: 10),
                          icon: AppGlyphIcon(
                            canPop ? AppGlyph.chevronLeft : AppGlyph.home,
                            color: colors.onSurface,
                            size: 22,
                          ),
                        ),
                      ),
                      Expanded(
                        child: Semantics(
                          header: true,
                          child: Padding(
                            padding: const EdgeInsets.only(bottom: 2),
                            child: Text(
                              l.rankingPageTitle,
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: colors.onSurface,
                                fontSize: 17,
                                height: 25 / 17,
                                fontWeight: const FontWeight(460),
                              ),
                            ),
                          ),
                        ),
                      ),
                      SizedBox(
                        width: 48,
                        height: 52,
                        child: _ai
                            ? null
                            : IconButton(
                                key: const ValueKey('ranking-filter'),
                                tooltip: l.rankingFilterTitle,
                                onPressed: _chooseFilters,
                                padding: const EdgeInsets.only(
                                  left: 10,
                                  right: 16,
                                ),
                                icon: AppGlyphIcon(
                                  AppGlyph.slidersHorizontal,
                                  color: colors.onSurface,
                                  size: 22,
                                ),
                              ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            Expanded(
              child: ArtworkFeedView(
                state: feed,
                onRefresh: controller.refresh,
                onLoadMore: controller.loadMore,
                scrollKey: const PageStorageKey('ranking-scroll'),
                scrollIdentity: (query, controller, scope, _filters.showAi),
                slivers: [
                  SliverToBoxAdapter(
                    child: RankingDatePill(
                      label: _dateLabel(context),
                      colors: colors,
                      onTap: _chooseDate,
                      icon: switch (_filters.period) {
                        RankingMode.week => AppGlyph.calendarRange,
                        RankingMode.month => AppGlyph.calendarOutline,
                        _ => AppGlyph.calendar,
                      },
                    ),
                  ),
                  if (!_filters.showAi ||
                      _filters.type != RankingType.artworks ||
                      _filters.category != RankingCategory.general)
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              l.rankingFilterSummary(
                                _filters.type == RankingType.manga
                                    ? l.manga
                                    : l.rankingArtworks,
                                switch (_filters.category) {
                                  RankingCategory.general => l.rankingGeneral,
                                  RankingCategory.male => l.rankingMale,
                                  RankingCategory.female => l.rankingFemale,
                                  RankingCategory.original => l.rankingOriginal,
                                  RankingCategory.newcomer => l.rankingNewcomer,
                                },
                              ),
                              style: const TextStyle(fontSize: 11),
                            ),
                            if (!_filters.showAi)
                              Text(
                                l.rankingAiHidden,
                                style: const TextStyle(fontSize: 10),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ArtworkFeedSliver(
                    state: feed,
                    onRefresh: controller.refresh,
                    onLoadMore: controller.loadMore,
                    // A partial page keeps the feed's manual continuation.
                    emptyWidget: feed.nextCursor != null
                        ? null
                        : PageMessage(
                            glyph: filteredOut
                                ? AppGlyph.slidersHorizontal
                                : AppGlyph.trophyFilled,
                            title: filteredOut
                                ? l.searchLoadedEmpty
                                : l.rankingPageEmptyTitle,
                            message: filteredOut
                                ? null
                                : l.rankingPageEmptyMessage,
                            action: filteredOut && _ai
                                ? null
                                : TextButton(
                                    key: const ValueKey('ranking-empty-action'),
                                    onPressed: filteredOut
                                        ? _chooseFilters
                                        : _chooseDate,
                                    child: Text(
                                      filteredOut
                                          ? l.searchAdjustFilters
                                          : l.rankingPageTitle2,
                                    ),
                                  ),
                          ),
                    artworkSliver: SliverPadding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      sliver: SliverList.separated(
                        itemCount: feed.items.length,
                        itemBuilder: (context, index) => RankingArtworkRow(
                          key: ValueKey('ranking-row-${feed.items[index].id}'),
                          artwork: feed.items[index],
                          position:
                              source.items.indexWhere(
                                (a) => a.id == feed.items[index].id,
                              ) +
                              1,
                          colors: colors,
                        ),
                        separatorBuilder: (_, _) => Divider(
                          height: 1,
                          thickness: 1,
                          color: colors.outlineVariant,
                        ),
                      ),
                    ),
                  ),
                  SliverToBoxAdapter(
                    child: Tooltip(
                      triggerMode: TooltipTriggerMode.tap,
                      message: l.rankingOrderNote,
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Text(
                          ref.watch(demoInteractionsProvider)
                              ? l.sampleRanking
                              : l.rankingDataSource,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 10,
                            height: 14 / 10,
                            color: colors.onSurfaceVariant,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

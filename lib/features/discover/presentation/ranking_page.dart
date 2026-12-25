import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../../shared/theme/app_press.dart';
import '../../../core/config/demo_interactions.dart';
import '../../../core/config/demo_ranking.dart';
import '../../../shared/widgets/app_glyph.dart';
import '../../../shared/widgets/app_modal.dart';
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
    final selected = await showAppBottomSheet<String>(
      context: context,
      showDragHandle: false,
      backgroundColor: Colors.transparent,
      builder: (_) => RankingDateSheet(
        initialDate: initialDate,
        today: today,
        mode: _ai ? RankingMode.day : _filters.period,
      ),
    );
    if (mounted &&
        selected != null &&
        scope == ref.read(artworkAccountScopeProvider)) {
      setState(() => _filters = _filters.copyWith(date: selected));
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
    if (ref.watch(demoInteractionsProvider)) {
      return '${context.l10n.samplePeriod} · ${demoPeriod(_mode.name, _date)}';
    }
    if (_date == null) return context.l10n.rankingPageLabel;
    if (_ai || _filters.period != RankingMode.month) return _date!;
    return DateFormat.yMMMM(context.l10n.localeName)
        .format(parseRankingDate(_date!)!);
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
    final controller = ref.read(artworkFeedProvider(query).notifier);
    final selectedTab = _ai ? 5 : _filters.tab;
    final l = context.l10n, colors = Theme.of(context).colorScheme;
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
      body: SafeArea(
        child: Column(
          children: [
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
                          ? MaterialLocalizations.of(context).backButtonTooltip
                          : l.settingsSectionsChild,
                      onPressed: () => canPop
                          ? (router != null
                                ? router.pop()
                                : Navigator.pop(context))
                          : router?.go('/home'),
                      padding: const EdgeInsets.only(left: 16, right: 10),
                      icon: AppGlyphIcon(
                        canPop ? AppGlyph.chevronLeft : AppGlyph.home,
                        size: 22,
                      ),
                    ),
                  ),
                  Expanded(
                    child: Semantics(
                      header: true,
                      child: Text(
                        l.rankingPageTitle,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 17,
                          height: 25 / 17,
                          fontWeight: FontWeight.w600,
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
                            icon: const AppGlyphIcon(
                              AppGlyph.sliders,
                              size: 22,
                            ),
                          ),
                  ),
                ],
              ),
            ),
            SizedBox(
              key: const ValueKey('ranking-tabs'),
              width: double.infinity,
              height:
                  (MediaQuery.textScalerOf(context).scale(13) * 19 / 13 + 29)
                      .clamp(48.0, double.infinity),
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 10),
                child: Row(
                  children: [
                    for (var i = 0; i < labels.length; i++)
                      Semantics(
                        key: ValueKey('ranking-tab-state-$i'),
                        selected: i == selectedTab,
                        inMutuallyExclusiveGroup: true,
                        button: true,
                        child: InkWell(
                          key: ValueKey('ranking-mode-$i'),
                          onTap: () => _selectTab(i),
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
                                    labels[i],
                                    style: TextStyle(
                                      fontSize: 13,
                                      height: 19 / 13,
                                      fontWeight: i == selectedTab
                                          ? FontWeight.w600
                                          : FontWeight.w400,
                                      color: i == selectedTab
                                          ? colors.onSurface
                                          : colors.onSurfaceVariant,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Container(
                                    width: 18,
                                    height: 2,
                                    color: i == selectedTab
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
            Expanded(
              child: ArtworkFeedView(
                state: feed,
                onRefresh: controller.refresh,
                onLoadMore: controller.loadMore,
                scrollKey: const PageStorageKey('ranking-scroll'),
                scrollIdentity: (query, controller, scope, _filters.showAi),
                slivers: [
                  SliverToBoxAdapter(
                    child: Padding(
                      key: const ValueKey('ranking-date-row'),
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 0),
                      child: Wrap(
                        spacing: 8,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          TextButton(
                            key: const ValueKey('ranking-date'),
                            onPressed: _chooseDate,
                            style: TextButton.styleFrom(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                              ),
                              minimumSize: const Size(48, 48),
                              backgroundColor:
                                  colors.brightness == Brightness.light
                                  ? const Color(0xFFEDF0F5)
                                  : colors.surfaceContainerLow,
                              foregroundColor: colors.onSurface,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                            ).withoutPressOverlay(),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const AppGlyphIcon(AppGlyph.calendar, size: 14),
                                const SizedBox(width: 6),
                                Flexible(
                                  child: Text(
                                    _dateLabel(context),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 12,
                                      height: 17 / 12,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 6),
                                const AppGlyphIcon(
                                  AppGlyph.chevronDown,
                                  size: 14,
                                ),
                              ],
                            ),
                          ),
                          if (_date != null)
                            TextButton(
                              key: const ValueKey('ranking-latest'),
                              onPressed: () => setState(
                                () => _filters = _filters.copyWith(
                                  clearDate: true,
                                ),
                              ),
                              child: Text(l.rankingPageChild),
                            ),
                        ],
                      ),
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
                    emptyTitle: l.rankingPageEmptyTitle,
                    emptyMessage: l.rankingPageEmptyMessage,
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
                          mode: _mode,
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
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                      child: Text(
                        ref.watch(demoInteractionsProvider)
                            ? l.sampleRanking
                            : l.rankingOrderNote,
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
          ],
        ),
      ),
    );
  }
}

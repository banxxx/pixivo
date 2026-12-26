import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../../shared/widgets/app_glyph.dart';
import '../../discover/presentation/ranking_colors.dart';
import '../../discover/presentation/ranking_controls.dart';
import '../../../core/config/demo_interactions.dart';
import '../../../core/config/demo_ranking.dart';
import '../../../shared/widgets/app_modal.dart';
import '../../../shared/widgets/rate_limit_state.dart';
import '../../../shared/widgets/connection_empty_state.dart';
import '../../../core/errors/app_failure.dart';
import '../../discover/application/ranking_date.dart';
import '../application/novel_providers.dart';
import '../application/novel_ranking_providers.dart';
import '../domain/novel.dart';
import 'novel_ranking_date_sheet.dart';
import 'novel_ranking_row.dart';
import 'novel_widgets.dart';

class NovelRankingPage extends ConsumerStatefulWidget {
  const NovelRankingPage({
    this.initialRanking = NovelRanking.day,
    this.initialDate,
    super.key,
  });
  final NovelRanking initialRanking;
  final String? initialDate;
  @override
  ConsumerState<NovelRankingPage> createState() => _NovelRankingPageState();
}

class _NovelRankingPageState extends ConsumerState<NovelRankingPage> {
  late final _scope = ref.read(novelRankingScopeProvider);
  bool _seedUsable = true;
  @override
  Widget build(BuildContext context) {
    final scope = ref.watch(novelRankingScopeProvider);
    if (scope != _scope) _seedUsable = false;
    return _RankingView(
      key: ValueKey(scope),
      initialRanking: _seedUsable ? widget.initialRanking : NovelRanking.day,
      initialDate: _seedUsable ? widget.initialDate : null,
    );
  }
}

class _RankingView extends ConsumerStatefulWidget {
  const _RankingView({
    required this.initialRanking,
    required this.initialDate,
    super.key,
  });
  final NovelRanking initialRanking;
  final String? initialDate;
  @override
  ConsumerState<_RankingView> createState() => _RankingViewState();
}

class _RankingViewState extends ConsumerState<_RankingView> {
  late NovelRanking _ranking = widget.initialRanking;
  late String? _date = checkedNovelRankingDate(
    widget.initialDate,
    ref.read(rankingClockProvider)(),
  );
  final _scroll = ScrollController();
  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  void _back() {
    if (GoRouter.of(context).canPop()) {
      context.pop();
    } else {
      context.go('/novels');
    }
  }

  void _top() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _scroll.hasClients) _scroll.jumpTo(0);
    });
  }

  Future<void> _chooseDate() async {
    final scope = ref.read(novelRankingScopeProvider);
    final initialDate =
        _date ??
        (ref.read(demoInteractionsProvider)
            ? checkedNovelRankingDate(
                demoIssueDate,
                ref.read(rankingClockProvider)(),
              )
            : null);
    final result = await showAppBottomSheet<NovelRankingDateChoice>(
      context: context,
      showDragHandle: false,
      barrierColor: rankingBarrierColor(context),
      backgroundColor: Colors.transparent,
      builder: (_) => NovelRankingDateSheet(scope: scope, date: initialDate),
    );
    if (!mounted ||
        scope != ref.read(novelRankingScopeProvider) ||
        result == null) {
      return;
    }
    final value = result.date;
    if (value != null &&
        checkedNovelRankingDate(value, ref.read(rankingClockProvider)()) !=
            value) {
      return;
    }
    if (_date == value) return;
    setState(() => _date = value);
    _top();
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final query = NovelQuery(
      kind: NovelFeedKind.ranking,
      ranking: _ranking,
      date: _date,
    );
    final state = ref.watch(novelRankingFeedProvider(query));
    final controller = ref.read(novelRankingFeedProvider(query).notifier);
    final visible = <({Novel novel, int order})>[
      for (var i = 0; i < state.items.length; i++)
        if (ref.watch(novelGateProvider(state.items[i])) == null)
          (novel: state.items[i], order: i + 1),
    ];
    final large =
        MediaQuery.textScalerOf(context).scale(14) > 21 ||
        MediaQuery.sizeOf(context).width < 350;
    final sample = ref.watch(demoInteractionsProvider);
    final date = parseRankingDate(_date ?? (sample ? demoIssueDate : ''));
    final colors = rankingColors(context);
    final safeBottom = MediaQuery.paddingOf(context).bottom;
    final statusTheme = Theme.of(context).copyWith(
      colorScheme: colors.copyWith(
        primary: colors.rankingAction,
        onPrimary: colors.onRankingAction,
      ),
    );
    final actionable =
        state.canLoadMore || state.isLoadingMore || state.cursorLoopDetected;
    final refreshLimited =
        state.refreshError?.kind == AppFailureKind.rateLimited;
    final appendLimited =
        state.loadMoreError?.kind == AppFailureKind.rateLimited;
    final initialLimited =
        state.initialError?.kind == AppFailureKind.rateLimited;
    final limited = refreshLimited || appendLimited || initialLimited;
    final initialService =
        state.initialError?.kind == AppFailureKind.invalidData ||
        state.initialError?.kind == AppFailureKind.serviceUnavailable;
    final retry =
        state.loadMoreError != null && !state.cursorLoopDetected && !limited;
    final showAction = actionable && !limited;
    final compactRetry = retry && !large && safeBottom >= 25;
    final footerTextHeight = MediaQuery.textScalerOf(context).scale(13);
    final footerHeight = large
        ? 56.0
        : showAction && !compactRetry
        ? 48.0
        : 10 + footerTextHeight;
    Widget footer() {
      if (state.isLoadingMore) {
        return const Center(
          child: SizedBox.square(
            dimension: 20,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
        );
      }
      if (showAction) {
        return Align(
          alignment: Alignment.topCenter,
          child: TextButton(
            key: const ValueKey('nr-more'),
            onPressed: state.cursorLoopDetected
                ? controller.refresh
                : controller.loadMore,
            style: TextButton.styleFrom(
              padding: compactRetry
                  ? const EdgeInsets.only(top: 10)
                  : EdgeInsets.zero,
              alignment: compactRetry ? Alignment.topCenter : Alignment.center,
              minimumSize: const Size(140, 48),
              foregroundColor: colors.primary,
            ),
            child: Text(
              state.cursorLoopDetected
                  ? l.novelRankRestart
                  : retry
                  ? l.novelRankMoreFailed
                  : l.novelRankMore,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: large
                    ? 12
                    : retry
                    ? 9
                    : 11,
                height: 13 / 9,
                fontWeight: FontWeight.w400,
                color: retry
                    ? (colors.brightness == Brightness.dark
                          ? const Color(0xFFFF858C)
                          : const Color(0xFFFF4D4F))
                    : null,
              ),
            ),
          ),
        );
      }
      return Padding(
        padding: const EdgeInsets.only(top: 10),
        child: Text(
          sample ? l.sampleRanking : l.novelRankSourceOrder,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 9,
            height: 13 / 9,
            color: colors.onSurfaceVariant,
          ),
        ),
      );
    }

    final labels = [
      l.dailyRanking,
      l.weeklyRanking,
      l.monthlyRanking,
      l.novelRankRookie,
    ];
    return Scaffold(
      backgroundColor: colors.surface,
      bottomNavigationBar: initialService
          ? SizedBox(height: safeBottom)
          : SizedBox(
              key: const ValueKey('nr-footer'),
              height: footerHeight + safeBottom,
              child: Padding(
                padding: EdgeInsets.only(bottom: compactRetry ? 0 : safeBottom),
                child: footer(),
              ),
            ),
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            Stack(
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: 43),
                  child: RankingTabs(
                    labels: labels,
                    colors: colors,
                    selected: _ranking.index,
                    modeNames: [
                      for (final mode in NovelRanking.values) mode.name,
                    ],
                    onSelect: (index) {
                      final mode = NovelRanking.values[index];
                      if (mode == _ranking) return;
                      setState(() => _ranking = mode);
                      _top();
                    },
                  ),
                ),
                SizedBox(
                  height: 52,
                  child: Row(
                    children: [
                      SizedBox(
                        width: 56,
                        child: IconButton(
                          key: const ValueKey('nr-back'),
                          tooltip: l.back,
                          onPressed: _back,
                          padding: const EdgeInsets.only(right: 2),
                          icon: AppGlyphIcon(
                            AppGlyph.chevronLeft,
                            size: 22,
                            color: colors.onSurface,
                          ),
                        ),
                      ),
                      Expanded(
                        child: Semantics(
                          header: true,
                          child: Padding(
                            padding: const EdgeInsets.only(bottom: 2),
                            child: Text(
                              l.novelRankTitle,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 17,
                                height: 25 / 17,
                                fontWeight: const FontWeight(460),
                                color: colors.onSurface,
                              ),
                            ),
                          ),
                        ),
                      ),
                      SizedBox(
                        width: 56,
                        child: TextButton(
                          key: const ValueKey('nr-recommended'),
                          onPressed: () => context.go('/novels'),
                          style: TextButton.styleFrom(
                            padding: EdgeInsets.zero,
                            minimumSize: const Size(48, 48),
                            foregroundColor: colors.primary,
                          ),
                          child: Text(
                            l.novelRankRecommended,
                            style: const TextStyle(
                              fontSize: 12,
                              height: 17 / 12,
                              fontWeight: FontWeight.w400,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            RankingDatePill(
              novels: true,
              colors: colors,
              onTap: _chooseDate,
              label: date == null
                  ? l.novelRankLatest
                  : l.novelRankDateHeading(date.year, date.month, date.day),
            ),
            Expanded(
              child: LayoutBuilder(
                builder: (context, size) => RefreshIndicator(
                  onRefresh: controller.refresh,
                  child: ListView(
                    controller: _scroll,
                    key: ValueKey(('nr-list', query)),
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    children: [
                      if (state.isInitialLoading || state.isRefreshing)
                        const LinearProgressIndicator(),
                      if (refreshLimited) ...[
                        RateLimitNotice(
                          palette: colors,
                          failure: state.refreshError!,
                          append: false,
                          onRetry: controller.refresh,
                          keyPrefix: 'nr-rate-refresh',
                        ),
                        const SizedBox(height: 8),
                      ] else if (state.refreshError != null)
                        Column(
                          children: [
                            Text(novelFailureLabel(state.refreshError)),
                            TextButton(
                              key: const ValueKey('nr-refresh-retry'),
                              onPressed: controller.refresh,
                              child: Text(l.retry),
                            ),
                          ],
                        ),
                      if (initialService && visible.isEmpty)
                        SizedBox(
                          height: large ? null : size.maxHeight,
                          child: Padding(
                            padding: const EdgeInsets.only(top: 8),
                            child: Theme(
                              data: statusTheme,
                              child: ConnectionEmptyState(
                                keyPrefix: 'nr-service',
                                primaryKey: const ValueKey('nr-primary'),
                                horizontalPadding: 16,
                                titleLineHeight: 26 / 18,
                                icon: AppGlyphIcon(
                                  AppGlyph.circleAlert,
                                  size: 28,
                                  color: colors.onSurfaceVariant,
                                ),
                                title: l.serviceRankingTitle,
                                message: l.serviceRankingBody,
                                primaryLabel: l.novelReload,
                                onPrimary: () {
                                  final latest = ref.read(
                                    novelRankingFeedProvider(query),
                                  );
                                  if (!latest.isInitialLoading &&
                                      !latest.isRefreshing) {
                                    controller.refresh();
                                  }
                                },
                                showSecondary: false,
                                secondaryLabel: '',
                                onSecondary: null,
                              ),
                            ),
                          ),
                        )
                      else if (initialLimited && visible.isEmpty)
                        SizedBox(
                          height: large ? null : size.maxHeight,
                          child: RateLimitEmptyState(
                            failure: state.initialError!,
                            onRetry: controller.refresh,
                            keyPrefix: 'nr-rate-initial',
                            unknownBody: l.rateLimitUnknownRankingBody,
                          ),
                        )
                      else if (!state.isInitialLoading && visible.isEmpty)
                        SizedBox(
                          height: large ? null : size.maxHeight,
                          child: Theme(
                            data: statusTheme,
                            child: Tooltip(
                              message: state.initialError == null
                                  ? ''
                                  : novelFailureLabel(state.initialError),
                              child: ConnectionEmptyState(
                                keyPrefix: 'nr-status',
                                primaryKey: const ValueKey('nr-primary'),
                                horizontalPadding: 16,
                                titleLineHeight: 26 / 18,
                                icon: AppGlyphIcon(
                                  AppGlyph.trophyOutline,
                                  size: 28,
                                  color: colors.onSurfaceVariant,
                                ),
                                title: state.initialError != null
                                    ? l.novelRankFailed
                                    : state.items.isNotEmpty
                                    ? l.novelRankHidden
                                    : l.novelRankEmpty,
                                message: state.initialError != null
                                    ? l.novelRankRetained
                                    : state.items.isNotEmpty
                                    ? l.novelRankHiddenBody
                                    : l.novelRankEmptyBody,
                                primaryLabel: state.initialError != null
                                    ? l.novelReload
                                    : l.novelRankChooseOther,
                                onPrimary: state.initialError != null
                                    ? controller.refresh
                                    : _chooseDate,
                                showSecondary: false,
                                secondaryLabel: '',
                                onSecondary: null,
                              ),
                            ),
                          ),
                        ),
                      for (var i = 0; i < visible.length; i++) ...[
                        NovelRankingRow(
                          novel: visible[i].novel,
                          order: visible[i].order,
                          hero: i == 0 && (!sample || visible[i].order == 1),
                          large: large,
                        ),
                        if (i > 0 && i < visible.length - 1)
                          Divider(
                            height: 1,
                            color: colors.outlineVariant,
                            thickness: 1,
                          ),
                      ],
                      if (appendLimited) ...[
                        RateLimitNotice(
                          palette: colors,
                          failure: state.loadMoreError!,
                          append: true,
                          onRetry: controller.loadMore,
                          keyPrefix: 'nr-rate-append',
                        ),
                        const SizedBox(height: 7),
                      ],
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

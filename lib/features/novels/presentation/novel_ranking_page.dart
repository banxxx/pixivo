import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../../shared/theme/app_press.dart';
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
    final date = _date == null ? null : parseRankingDate(_date!);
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
    return Scaffold(
      appBar: AppBar(
        toolbarHeight: 52,
        centerTitle: true,
        leading: IconButton(
          key: const ValueKey('nr-back'),
          tooltip: l.back,
          onPressed: _back,
          icon: const Icon(Icons.chevron_left, size: 22),
        ),
        title: Text(
          l.novelRankTitle,
          style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600),
        ),
        actions: [
          TextButton(
            key: const ValueKey('nr-recommended'),
            onPressed: () => context.go('/novels'),
            child: Text(
              l.novelRankRecommended,
              style: const TextStyle(fontSize: 12),
            ),
          ),
        ],
      ),
      bottomNavigationBar: initialService
          ? SizedBox(height: MediaQuery.paddingOf(context).bottom)
          : Container(
              key: const ValueKey('nr-footer'),
              padding: EdgeInsets.only(
                bottom: MediaQuery.paddingOf(context).bottom,
              ),
              child: SizedBox(
                height: (actionable && !limited) || large ? 48 : 23,
                child: Center(
                  child: state.isLoadingMore
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : actionable && !limited
                      ? TextButton(
                          key: const ValueKey('nr-more'),
                          onPressed: state.cursorLoopDetected
                              ? controller.refresh
                              : controller.loadMore,
                          child: Text(
                            state.cursorLoopDetected
                                ? l.novelRankRestart
                                : state.loadMoreError != null
                                ? l.novelRankMoreFailed
                                : l.novelRankMore,
                            style: TextStyle(
                              fontSize: large ? 12 : 11,
                              color: state.loadMoreError != null
                                  ? const Color(0xFFFF4F5D)
                                  : null,
                            ),
                          ),
                        )
                      : Text(
                          sample ? l.sampleRanking : l.novelRankSourceOrder,
                          style: TextStyle(
                            fontSize: 9,
                            color: Theme.of(context)
                                .colorScheme
                                .onSurfaceVariant,
                          ),
                        ),
                ),
              ),
            ),
      body: Column(
        children: [
          SizedBox(
            key: const ValueKey('nr-tabs'),
            width: double.infinity,
            height: large ? 64 : 48,
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  for (final rank in NovelRanking.values)
                    TextButton(
                      key: ValueKey('nr-mode-${rank.name}'),
                      onPressed: () {
                        if (_ranking == rank) return;
                        setState(() => _ranking = rank);
                        _top();
                      },
                      style: TextButton.styleFrom(
                        minimumSize: Size(48, large ? 64 : 48),
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        foregroundColor: rank == _ranking
                            ? Theme.of(context).colorScheme.onSurface
                            : Theme.of(context).colorScheme.onSurfaceVariant,
                      ).withoutPressOverlay(),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            switch (rank) {
                              NovelRanking.day => l.dailyRanking,
                              NovelRanking.week => l.weeklyRanking,
                              NovelRanking.month => l.monthlyRanking,
                              NovelRanking.weekRookie => l.novelRankRookie,
                            },
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: rank == _ranking
                                  ? FontWeight.w600
                                  : FontWeight.w400,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Container(
                            height: 2,
                            width: 18,
                            color: rank == _ranking
                                ? const Color(0xFF2F6BFF)
                                : Colors.transparent,
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ),
          Container(
            key: const ValueKey('nr-date-wrap'),
            height: large ? 80 : 48,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            alignment: Alignment.centerLeft,
            child: TextButton(
              key: const ValueKey('nr-date'),
              onPressed: _chooseDate,
              style: TextButton.styleFrom(
                minimumSize: const Size(147, 33),
                padding: const EdgeInsets.symmetric(horizontal: 12),
                backgroundColor: Theme.of(context).brightness == Brightness.dark
                    ? Theme.of(context).colorScheme.surfaceContainerHigh
                    : const Color(0xFFEDF0F5),
                foregroundColor: Theme.of(context).colorScheme.onSurface,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ).withoutPressOverlay(),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.calendar_month_outlined, size: 14),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      sample
                          ? '${l.samplePeriod} · ${demoPeriod(_ranking.name, _date)}'
                          : date == null
                          ? l.novelRankLatest
                          : l.novelRankDateHeading(
                              date.year,
                              date.month,
                              date.day,
                            ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 12, height: 1.2),
                    ),
                  ),
                  const SizedBox(width: 6),
                  const Icon(Icons.keyboard_arrow_down, size: 14),
                ],
              ),
            ),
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
                        child: ConnectionEmptyState(
                          keyPrefix: 'nr-service',
                          primaryKey: const ValueKey('nr-primary'),
                          horizontalPadding: 16,
                          titleLineHeight: 26 / 18,
                          icon: const Icon(Icons.error_outline),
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
                        child: Center(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 20),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Container(
                                  width: 64,
                                  height: 64,
                                  decoration: const BoxDecoration(
                                    color: Color(0xFFEDF0F5),
                                    shape: BoxShape.circle,
                                  ),
                                  child: const Icon(
                                    Icons.emoji_events_outlined,
                                    color: Color(0xFF656D78),
                                    size: 28,
                                  ),
                                ),
                                const SizedBox(height: 12),
                                Text(
                                  state.initialError != null
                                      ? l.novelRankFailed
                                      : state.items.isNotEmpty
                                      ? l.novelRankHidden
                                      : l.novelRankEmpty,
                                  style: const TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w700,
                                  ),
                                  textAlign: TextAlign.center,
                                ),
                                const SizedBox(height: 12),
                                Text(
                                  state.initialError != null
                                      ? l.novelRankRetained
                                      : state.items.isNotEmpty
                                      ? l.novelRankHiddenBody
                                      : l.novelRankEmptyBody,
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontSize: 10,
                                    color: Theme.of(context)
                                        .colorScheme
                                        .onSurfaceVariant,
                                  ),
                                ),
                                if (state.initialError != null)
                                  Text(
                                    novelFailureLabel(state.initialError),
                                    style: const TextStyle(fontSize: 10),
                                  ),
                                const SizedBox(height: 12),
                                SizedBox(
                                  width: 220,
                                  child: FilledButton(
                                    key: const ValueKey('nr-primary'),
                                    onPressed: state.initialError != null
                                        ? controller.refresh
                                        : _chooseDate,
                                    style: FilledButton.styleFrom(
                                      minimumSize: const Size.fromHeight(48),
                                    ),
                                    child: Text(
                                      state.initialError != null
                                          ? l.novelReload
                                          : l.novelRankChooseOther,
                                    ),
                                  ),
                                ),
                              ],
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
                          color: Theme.of(context).colorScheme.outlineVariant,
                        ),
                    ],
                    if (appendLimited) ...[
                      const SizedBox(height: 8),
                      RateLimitNotice(
                        failure: state.loadMoreError!,
                        append: true,
                        onRetry: controller.loadMore,
                        keyPrefix: 'nr-rate-append',
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

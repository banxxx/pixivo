import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../../shared/theme/app_press.dart';
import '../../../core/config/app_data_mode.dart';
import '../../../core/config/demo_interactions.dart';
import '../../../core/errors/app_failure.dart';
import '../../../shared/widgets/app_glyph.dart';
import '../../../shared/widgets/app_action_feedback.dart';
import '../../../shared/widgets/app_modal.dart';
import '../../content_control/application/content_control_providers.dart';
import '../../content_control/application/official_mute_provider.dart';
import '../application/novel_action_scope.dart';
import '../application/novel_providers.dart';
import '../application/novel_reading_providers.dart';
import '../application/novel_series_detail_providers.dart';
import '../domain/novel.dart';
import '../domain/novel_reading.dart';
import 'novel_series_modals.dart';
import 'novel_series_widgets.dart';
import 'novel_widgets.dart';

class NovelSeriesPage extends ConsumerWidget {
  const NovelSeriesPage({required this.id, super.key});
  final String id;
  @override
  Widget build(BuildContext context, WidgetRef ref) => _Series(
    key: ValueKey((
      id,
      ref.watch(novelActionScopeProvider),
      ref.watch(novelReadingRepositoryProvider),
    )),
    id: id,
  );
}

class _Series extends ConsumerStatefulWidget {
  const _Series({required this.id, super.key});
  final String id;
  @override
  ConsumerState<_Series> createState() => _SeriesState();
}

class _SeriesState extends ConsumerState<_Series> {
  bool _reverse = false,
      _expanded = false,
      _opening = false,
      _confirming = false;
  String? _notice, _failedId;
  bool _failedFirst = false;
  bool _noticeSuccess = false;
  AppFailure? _openFailure;
  bool? _failedDesired;
  Timer? _noticeTimer;
  ProviderSubscription<AsyncValue<Novel>>? _subscription;
  late final _scope = ref.read(novelActionScopeProvider);
  NovelSeriesDetailState get current =>
      ref.read(novelSeriesDetailProvider(widget.id));
  NovelActionKey get actionKey => (kind: NovelActionKind.watch, id: widget.id);
  bool get valid =>
      mounted &&
      _scope == ref.read(novelActionScopeProvider) &&
      !ref.read(novelSeriesBlockedProvider(widget.id));
  @override
  void dispose() {
    _noticeTimer?.cancel();
    _subscription?.close();
    super.dispose();
  }

  void _back() {
    if (GoRouter.of(context).canPop()) {
      context.pop();
    } else {
      context.go('/novels');
    }
  }

  void _show(String value, {bool success = false}) {
    if (!valid) return;
    _noticeTimer?.cancel();
    setState(() {
      _notice = value;
      _noticeSuccess = success;
    });
    _noticeTimer = Timer(const Duration(seconds: 4), () {
      if (mounted) setState(() => _notice = null);
    });
  }

  Future<void> _refresh() async {
    await ref.read(novelSeriesDetailProvider(widget.id).notifier).refresh();
    if (valid && current.series != null && _scope.user != null) {
      await ref.read(novelActionProvider(actionKey).notifier).verify();
    }
  }

  Future<void> _open(
    String id, {
    bool first = false,
    bool retry = false,
  }) async {
    if (_opening || !valid) return;
    final known = current.chapters.where((n) => n.id == id).firstOrNull;
    if (known != null && ref.read(novelGateProvider(known)) != null) return;
    setState(() {
      _opening = true;
      _openFailure = null;
      _failedId = null;
    });
    final provider = novelDetailProvider(id);
    if (retry) ref.invalidate(provider);
    _subscription?.close();
    final subscription = _subscription = ref.listenManual(provider, (_, _) {});
    try {
      final novel = await ref
          .read(provider.future)
          .timeout(const Duration(seconds: 20));
      if (!valid) return;
      if (novel.id != id ||
          novel.seriesId != null && novel.seriesId != widget.id) {
        throw const AppFailure(AppFailureKind.invalidData);
      }
      if (ref.read(novelGateProvider(novel)) != null) {
        throw const AppFailure(AppFailureKind.permissionDenied);
      }
      setState(() => _opening = false);
      if (!mounted) return;
      await context.push(
        '/novels/${Uri.encodeComponent(id)}/read${first ? '?start=1' : ''}',
      );
    } catch (e) {
      if (valid) {
        setState(() {
          _failedId = id;
          _failedFirst = first;
          _openFailure = e is TimeoutException
              ? const AppFailure(AppFailureKind.timeout)
              : novelFailure(e);
        });
      }
    } finally {
      subscription.close();
      if (identical(_subscription, subscription)) _subscription = null;
      if (mounted) setState(() => _opening = false);
    }
  }

  Future<void> _watch({bool? retryDesired}) async {
    if (!valid || _confirming) return;
    final series = current.series;
    if (series == null) return;
    final provider = novelActionProvider(actionKey);
    final action = ref.read(provider.notifier), state = ref.read(provider);
    if (state.busy) return;
    if (_scope.user != null && state.uncertain) {
      await action.verify();
      return;
    }
    final value = state.value ?? series.watching;
    if (_scope.user != null && value == null) {
      await action.verify();
      return;
    }
    final desired = retryDesired ?? value != true;
    if (_scope.user == null || !desired && retryDesired == null) {
      setState(() => _confirming = true);
      final yes = await showAppDialog<bool>(
        context: context,
        useSafeArea: false,
        builder: (_) => NovelSeriesModalGuard(
          scope: _scope,
          series: series,
          child: NovelSeriesConfirmDialog(
            series: series,
            login: _scope.user == null,
          ),
        ),
      );
      if (!mounted) return;
      setState(() => _confirming = false);
      if (yes != true || !valid) return;
      if (_scope.user == null) {
        await context.push(
          Uri(
            path: '/login',
            queryParameters: {
              'next': '/novel-series/${Uri.encodeComponent(widget.id)}',
            },
          ).toString(),
        );
        return;
      }
    }
    if (!valid) return;
    _failedDesired = desired;
    if (ref.read(provider).value == null) {
      if (!await action.verify() || !mounted || !valid) return;
    }
    final ok = await action.set(desired);
    if (!mounted || !valid) return;
    if (ok) {
      _failedDesired = null;
      _show(
        desired
            ? context.l10n.novelSeriesWatchAdded
            : context.l10n.novelSeriesWatchRemoved,
        success: true,
      );
    }
  }

  Future<void> _menu() async {
    final series = current.series;
    final choice = await showAppBottomSheet<String>(
      context: context,
      builder: (_) => NovelSeriesModalGuard(
        scope: _scope,
        series: series,
        child: SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                key: const ValueKey('ns-menu-refresh'),
                title: Text(context.l10n.reload),
                onTap: () =>
                    Navigator.of(context, rootNavigator: true).pop('refresh'),
              ),
              if (series?.firstNovelId != null)
                ListTile(
                  key: const ValueKey('ns-menu-first'),
                  title: Text(context.l10n.novelSeriesFirstMenu),
                  onTap: () =>
                      Navigator.of(context, rootNavigator: true).pop('first'),
                ),
            ],
          ),
        ),
      ),
    );
    if (!valid) return;
    if (choice == 'refresh') await _refresh();
    if (choice == 'first' && series?.firstNovelId != null) {
      await _open(series!.firstNovelId!, first: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n, colors = Theme.of(context).colorScheme;
    final s = ref.watch(novelSeriesDetailProvider(widget.id));
    final blocked = ref.watch(novelSeriesBlockedProvider(widget.id));
    final reading = ref.watch(novelReadingProvider);
    final action = ref.watch(novelActionProvider(actionKey));
    final series = s.series;
    final large =
        MediaQuery.textScalerOf(context).scale(14) > 21 ||
        MediaQuery.sizeOf(context).width < 350;
    final available = [
      for (final n in s.chapters)
        if (ref.watch(novelGateProvider(n)) == null) n,
    ];
    final online = ref.watch(appDataModeProvider) == AppDataMode.online;
    final canSummarize =
        !blocked && (!online || ref.watch(officialMuteProvider).verified);
    final summary = canSummarize ? s.summary(available.length) : null;
    final complete = summary != null;
    final demo = ref.watch(demoInteractionsProvider);
    final latest = summary?.lastPost;
    final progress = reading.library?.forSeries(widget.id);
    final resume =
        progress != null && ref.watch(novelGateProvider(progress.novel)) == null
        ? progress
        : null;
    final usable = series != null && !blocked;
    return Scaffold(
      appBar: AppBar(
        key: const ValueKey('ns-header'),
        toolbarHeight: 52,
        titleSpacing: 0,
        leadingWidth: 48,
        leading: IconButton(
          key: const ValueKey('ns-back'),
          tooltip: l.back,
          onPressed: _back,
          icon: const AppGlyphIcon(AppGlyph.chevronLeft, size: 22),
        ),
        title: Text(
          l.novelSeriesHeading,
          style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600),
        ),
        actions: [
          if (usable)
            IconButton(
              key: const ValueKey('ns-menu'),
              tooltip: l.novelDetailMore,
              onPressed: _menu,
              icon: const Icon(Icons.more_horiz, size: 22),
            ),
        ],
      ),
      bottomNavigationBar: usable ? _bottom(series, resume, large, s) : null,
      body: Stack(
        children: [
          if (blocked)
            Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(l.novelSeriesBlocked),
                  TextButton(
                    key: const ValueKey('ns-blocked-retry'),
                    onPressed: s.loading
                        ? null
                        : () {
                            ref.invalidate(contentControlsProvider);
                            unawaited(_refresh());
                          },
                    child: Text(l.reload),
                  ),
                ],
              ),
            )
          else if (series == null && s.loading)
            const Center(child: CircularProgressIndicator())
          else if (series == null)
            NovelSeriesStatus(
              title: l.novelSeriesLoadFailed,
              message: l.novelSeriesLoadFailedHint,
              error: s.failure,
              onRetry: _refresh,
            )
          else
            RefreshIndicator(
              onRefresh: _refresh,
              child: ListView(
                key: const ValueKey('ns-scroll'),
                physics: const AlwaysScrollableScrollPhysics(),
                children: [
                  NovelSeriesHero(
                    series: series,
                    large: large,
                    cover: available.firstOrNull?.cover,
                  ),
                  NovelSeriesStats(
                    series: series,
                    large: large,
                    total: summary?.characters?.toString(),
                    updated: (demo ? latest : latest?.toLocal())
                        ?.toIso8601String()
                        .substring(0, 10),
                    chapterSources: online,
                  ),
                  Padding(
                    key: const ValueKey('ns-actions'),
                    padding: EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: complete ? 1 : 7,
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: FilledButton.icon(
                            key: const ValueKey('ns-watch'),
                            style: FilledButton.styleFrom(
                              shape: const StadiumBorder(),
                            ),
                            icon: Icon(
                              (action.value ?? series.watching) == true
                                  ? Icons.check
                                  : Icons.add,
                              size: 16,
                            ),
                            onPressed: action.busy || _confirming
                                ? null
                                : _watch,
                            label: Text(
                              action.busy
                                  ? l.novelSeriesWatchingBusy
                                  : action.uncertain ||
                                        (action.value ?? series.watching) ==
                                            null
                                  ? l.novelSeriesVerify
                                  : (action.value ?? series.watching) == true
                                  ? l.novelSeriesWatching
                                  : l.novelSeriesWatch,
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        IconButton(
                          key: const ValueKey('ns-share'),
                          tooltip: l.novelDetailShare,
                          onPressed: () => _show(l.novelSeriesShareUnavailable),
                          icon: const AppGlyphIcon(
                            AppGlyph.shareOutline,
                            size: 20,
                          ),
                        ),
                      ],
                    ),
                  ),
                  InkWell(
                    key: const ValueKey('ns-caption'),
                    onTap: () => setState(() => _expanded = !_expanded),
                    child: Padding(
                      padding: EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: complete ? 12 : 4,
                      ),
                      child: Text(
                        series.caption.isEmpty
                            ? l.novelSeriesCaptionEmpty
                            : series.caption,
                        maxLines: _expanded ? null : 2,
                        overflow: _expanded ? null : TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 11,
                          height: 16 / 11,
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ),
                  Container(
                    key: const ValueKey('ns-order'),
                    constraints: const BoxConstraints(minHeight: 48),
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            complete
                                ? '${l.novelSeriesFullDirectory} · ${l.novelSeriesCount(available.length.toString())}'
                                : l.novelSeriesLoadedDirectory(
                                    s.chapters.length.toString(),
                                  ),
                            style: const TextStyle(fontSize: 12),
                          ),
                        ),
                        TextButton(
                          key: const ValueKey('ns-reverse'),
                          onPressed: s.chapters.isEmpty
                              ? null
                              : () => setState(() => _reverse = !_reverse),
                          child: Text(
                            _reverse
                                ? l.novelSeriesAscending
                                : l.novelSeriesDescending,
                            style: const TextStyle(fontSize: 10),
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (!complete)
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Text(
                        l.novelSeriesOrderHint,
                        style: TextStyle(
                          fontSize: 9,
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                    ),
                  if (s.loading || s.appending || _opening)
                    const LinearProgressIndicator(),
                  if (reading.loadFailure != null)
                    TextButton(
                      key: const ValueKey('ns-library-retry'),
                      onPressed: () => ref.invalidate(novelReadingProvider),
                      child: Text(l.novelSeriesLibraryFailed),
                    ),
                  if (_openFailure != null)
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        children: [
                          Text(l.novelSeriesChapterFailed),
                          Text(novelFailureLabel(_openFailure)),
                          TextButton(
                            key: const ValueKey('ns-open-retry'),
                            onPressed: () => _open(
                              _failedId!,
                              first: _failedFirst,
                              retry: true,
                            ),
                            child: Text(l.retry),
                          ),
                        ],
                      ),
                    ),
                  if (s.failure != null)
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        children: [
                          Text(novelFailureLabel(s.failure)),
                          TextButton(
                            key: const ValueKey('ns-page-retry'),
                            onPressed: s.appendFailure
                                ? ref
                                      .read(
                                        novelSeriesDetailProvider(widget.id)
                                            .notifier,
                                      )
                                      .loadMore
                                : _refresh,
                            child: Text(l.retry),
                          ),
                        ],
                      ),
                    ),
                  if (s.chapters.isEmpty && !s.loading && s.failure == null)
                    SizedBox(
                      height: large ? 390 : 260,
                      child: NovelSeriesStatus(
                        empty: true,
                        title: l.novelSeriesEmpty,
                        message: s.next == null
                            ? l.novelSeriesEmptyHint
                            : l.novelSeriesLoadedEmpty,
                        onRetry: _refresh,
                      ),
                    ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Column(
                      children: [
                        for (final (i, n)
                            in (_reverse ? s.chapters.reversed : s.chapters)
                                .indexed)
                          NovelSeriesChapterRow(
                            novel: n,
                            index: _reverse ? s.chapters.length - i : i + 1,
                            large: large,
                            current:
                                resume?.novel.id == n.id &&
                                resume?.completed != true,
                            completed:
                                reading.library?.forNovel(n.id)?.completed ==
                                true,
                            onTap: _opening ? null : () => _open(n.id),
                          ),
                      ],
                    ),
                  ),
                  if (s.next != null)
                    TextButton(
                      key: const ValueKey('ns-load-more'),
                      onPressed: s.loading || s.appending
                          ? null
                          : ref
                                .read(
                                  novelSeriesDetailProvider(widget.id).notifier,
                                )
                                .loadMore,
                      child: Text(l.loadMore),
                    ),
                  if (s.loop)
                    TextButton(
                      key: const ValueKey('ns-loop-reload'),
                      onPressed: _refresh,
                      child: Text(l.reload),
                    ),
                  const SizedBox(height: 60),
                ],
              ),
            ),
          if (usable &&
              (_notice != null || action.failure != null || action.uncertain))
            AppPositionedFeedback(
              child: Semantics(
                liveRegion: true,
                child: Container(
                  key: const ValueKey('ns-notice'),
                  constraints: const BoxConstraints(minHeight: 48),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFF1F2430),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        action.uncertain || action.failure != null
                            ? Icons.error_outline
                            : _noticeSuccess
                            ? Icons.check_circle_outline
                            : Icons.info_outline,
                        size: 16,
                        color: Colors.white,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          action.uncertain
                              ? l.novelSeriesWatchUnknown
                              : action.failure != null
                              ? l.novelSeriesWatchFailed
                              : _notice!,
                          style: const TextStyle(
                            fontSize: 10,
                            color: Colors.white,
                          ),
                        ),
                      ),
                      if (action.uncertain || action.failure != null)
                        TextButton(
                          key: const ValueKey('ns-watch-retry'),
                          onPressed: action.busy
                              ? null
                              : () => _watch(retryDesired: _failedDesired),
                          child: Text(
                            action.uncertain ? l.novelSeriesVerify : l.retry,
                            style: const TextStyle(
                              fontSize: 10,
                              color: Color(0xFFA6BFFF),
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
    );
  }

  Widget _bottom(
    NovelSeries series,
    NovelProgress? resume,
    bool large,
    NovelSeriesDetailState s,
  ) {
    final l = context.l10n;
    final id = resume?.novel.id ?? series.firstNovelId;
    final empty =
        s.chapters.isEmpty && s.next == null && !s.loading && s.failure == null;
    return Container(
      key: const ValueKey('ns-bottom'),
      color: Theme.of(context).colorScheme.surface,
      padding: EdgeInsets.fromLTRB(
        16,
        2,
        16,
        MediaQuery.paddingOf(context).bottom,
      ),
      child: SizedBox(
        height: large ? 72 : 48,
        child: FilledButton.tonalIcon(
          key: const ValueKey('ns-read'),
          style: FilledButton.styleFrom(
            backgroundColor: Theme.of(context).colorScheme.surfaceContainerLow,
            foregroundColor: Theme.of(context).colorScheme.onSurface,
          ).withoutPressOverlay(),
          icon: Icon(
            empty ? Icons.arrow_back : Icons.menu_book_outlined,
            size: 18,
          ),
          onPressed: _opening
              ? null
              : id != null
              ? () => _open(id, first: resume == null)
              : empty
              ? () => context.go('/novels')
              : null,
          label: Text(
            _opening
                ? l.novelSeriesOpening
                : resume != null
                ? l.novelSeriesContinue
                : id != null
                ? l.novelSeriesFirst
                : empty
                ? l.novelSeriesReturnRecommendations
                : l.novelSeriesStartUnknown,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 12),
          ),
        ),
      ),
    );
  }
}

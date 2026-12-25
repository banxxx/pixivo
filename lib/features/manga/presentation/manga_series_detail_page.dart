import 'dart:async';
import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../../shared/theme/app_press.dart';
import '../../../core/errors/app_failure.dart';
import '../../../shared/widgets/app_glyph.dart';
import '../../../shared/widgets/app_action_feedback.dart';
import '../../../shared/widgets/app_modal.dart';
import '../../artworks/application/artwork_providers.dart';
import '../../artworks/domain/artwork.dart';
import '../../artworks/domain/artwork_detail.dart';
import '../../artworks/presentation/widgets/artwork_image.dart';
import '../../content_control/application/content_control_providers.dart';
import '../application/manga_providers.dart';
import '../application/manga_reading_providers.dart';
import '../application/manga_series_scope.dart';
import '../domain/manga_repository.dart';
import 'manga_labels.dart';
import 'manga_series_watch.dart';

class MangaSeriesPage extends ConsumerWidget {
  const MangaSeriesPage({required this.seriesId, super.key});
  final String seriesId;
  @override
  Widget build(BuildContext context, WidgetRef ref) => _SeriesDetail(
    key: ValueKey((
      seriesId,
      ref.watch(mangaSeriesScopeProvider),
      ref.watch(mangaReadingRepositoryProvider),
    )),
    id: seriesId,
  );
}

class _SeriesDetail extends ConsumerStatefulWidget {
  const _SeriesDetail({required this.id, super.key});
  final String id;
  @override
  ConsumerState<_SeriesDetail> createState() => _SeriesDetailState();
}

class _SeriesDetailState extends ConsumerState<_SeriesDetail> {
  final _scroll = ScrollController();
  bool _directory = false, _oldest = false, _opening = false;
  int _tab = 0;
  String? _notice, _failedId;
  bool _failedFromStart = false;
  AppFailure? _chapterFailure;
  Timer? _noticeTimer;
  ProviderSubscription<AsyncValue<ArtworkDetail>>? _chapterSubscription;
  late final _scope = ref.read(mangaSeriesScopeProvider);
  MangaSeriesState get current => ref.read(mangaSeriesProvider(widget.id));
  bool get valid =>
      mounted &&
      _scope == ref.read(mangaSeriesScopeProvider) &&
      (current.series == null ||
          ref.read(mangaSeriesGateProvider(current.series!)) == null);
  @override
  void initState() {
    super.initState();
    _scroll.addListener(_append);
  }

  @override
  void dispose() {
    _noticeTimer?.cancel();
    _chapterSubscription?.close();
    _scroll.dispose();
    super.dispose();
  }

  void _append() {
    if (!_directory ||
        !_scroll.hasClients ||
        _scroll.position.extentAfter > 100) {
      return;
    }
    final s = current;
    if (s.failure == null &&
        !s.cursorLoop &&
        !s.isLoading &&
        !s.isAppending &&
        s.nextCursor != null) {
      unawaited(ref.read(mangaSeriesProvider(widget.id).notifier).loadMore());
    }
  }

  Future<void> _refresh() async {
    await ref.read(mangaSeriesProvider(widget.id).notifier).refresh();
    if (valid && current.series != null && _scope.user != null) {
      await ref.read(mangaWatchProvider(widget.id).notifier).verify();
    }
  }

  void _resetScroll() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _scroll.hasClients) _scroll.jumpTo(0);
    });
  }

  void _showDirectory() {
    setState(() {
      _directory = true;
      _failedId = null;
      _failedFromStart = false;
      _chapterFailure = null;
    });
    _resetScroll();
  }

  void _back() {
    if (_failedId != null) {
      _showDirectory();
      return;
    }
    if (_directory) {
      setState(() => _directory = false);
      _resetScroll();
      return;
    }
    final router = GoRouter.of(context);
    if (router.canPop()) {
      context.pop();
    } else {
      context.go('/reading');
    }
  }

  void _showNotice(String message) {
    _noticeTimer?.cancel();
    setState(() => _notice = message);
    _noticeTimer = Timer(const Duration(seconds: 4), () {
      if (mounted) setState(() => _notice = null);
    });
  }

  bool _allowed(Artwork? artwork) =>
      artwork != null && ref.read(artworkContentGateProvider(artwork)) == null;

  Future<void> _open(
    String id, {
    bool first = false,
    bool retry = false,
  }) async {
    if (_opening || !valid) return;
    final known = current.chapters.where((c) => c.id == id).firstOrNull;
    if (!retry && known != null && !_allowed(known.artwork)) {
      setState(() {
        _failedId = id;
        _failedFromStart = first;
        _chapterFailure = const AppFailure(AppFailureKind.permissionDenied);
      });
      return;
    }
    final repository = ref.read(artworkRepositoryProvider);
    final provider = artworkProvider(id);
    if (retry) ref.invalidate(provider);
    setState(() => _opening = true);
    _chapterSubscription?.close();
    final subscription = _chapterSubscription = ref.listenManual(
      provider,
      (_, _) {},
    );
    try {
      final detail = await ref
          .read(provider.future)
          .timeout(const Duration(seconds: 20));
      if (!valid ||
          !identical(repository, ref.read(artworkRepositoryProvider))) {
        return;
      }
      if (detail.artwork.id != id || !_allowed(detail.artwork)) {
        throw const AppFailure(AppFailureKind.permissionDenied);
      }
      if (current.series == null ||
          ref.read(mangaSeriesGateProvider(current.series!)) != null) {
        return;
      }
      setState(() {
        _opening = false;
        _failedId = null;
        _chapterFailure = null;
      });
      if (mounted) {
        await context.push(
          '/artworks/${Uri.encodeComponent(id)}/read${first ? '?page=0' : ''}',
        );
      }
    } catch (e) {
      if (!valid ||
          !identical(repository, ref.read(artworkRepositoryProvider))) {
        return;
      }
      setState(() {
        _failedId = id;
        _failedFromStart = first;
        _chapterFailure = e is AppFailure
            ? e
            : AppFailure(
                e is TimeoutException
                    ? AppFailureKind.timeout
                    : AppFailureKind.unknown,
              );
      });
    } finally {
      subscription.close();
      if (identical(_chapterSubscription, subscription)) {
        _chapterSubscription = null;
      }
      if (mounted) setState(() => _opening = false);
    }
  }

  Future<void> _more(MangaSeries series) async {
    final choice = await showAppBottomSheet<String>(
      context: context,
      builder: (c) => MangaSeriesModalGuard(
        scope: _scope,
        series: series,
        child: SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                key: const ValueKey('series-menu-refresh'),
                title: Text(c.l10n.reload),
                onTap: () => Navigator.pop(c, 'refresh'),
              ),
              if (series.firstArtworkId != null)
                ListTile(
                  title: Text(c.l10n.mangaSeriesFirst),
                  onTap: () => Navigator.pop(c, 'first'),
                ),
              if (series.artist.id != null)
                ListTile(
                  title: Text(c.l10n.artistPageTooltip),
                  onTap: () => Navigator.pop(c, 'artist'),
                ),
            ],
          ),
        ),
      ),
    );
    if (!valid) return;
    if (choice == 'refresh') await _refresh();
    if (choice == 'first' && series.firstArtworkId != null) {
      await _open(series.firstArtworkId!, first: true);
    }
    if (choice == 'artist' && series.artist.id != null && mounted) {
      await context.push('/artists/${Uri.encodeComponent(series.artist.id!)}');
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final state = ref.watch(mangaSeriesProvider(widget.id));
    for (final chapter in state.chapters) {
      if (chapter.artwork != null) {
        ref.watch(artworkContentGateProvider(chapter.artwork!));
      }
    }
    final library = ref.watch(mangaReadingProvider);
    final series = state.series;
    final large =
        MediaQuery.textScalerOf(context).scale(14) > 21 ||
        MediaQuery.sizeOf(context).width < 350;
    final gate = series == null
        ? null
        : ref.watch(mangaSeriesGateProvider(series));
    final watch = _scope.user == null
        ? const MangaWatchState()
        : ref.watch(mangaWatchProvider(widget.id));
    final special = _directory || _failedId != null;
    final usable = series != null && gate == null;
    return PopScope(
      canPop: !special,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _back();
      },
      child: Scaffold(
        appBar: AppBar(
          toolbarHeight: 52,
          titleSpacing: 0,
          leadingWidth: 48,
          leading: IconButton(
            onPressed: _back,
            tooltip: l.back,
            icon: const Icon(Icons.chevron_left, size: 22),
          ),
          title: Text(
            l.mangaSeriesPageTitle,
            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600),
          ),
          actions: !usable || _failedId != null
              ? null
              : [
                  IconButton(
                    key: const ValueKey('series-top-share'),
                    tooltip: l.novelDetailShare,
                    onPressed: () => _showNotice(l.mangaSeriesShareUnavailable),
                    icon: const AppGlyphIcon(AppGlyph.shareOutline, size: 22),
                  ),
                  IconButton(
                    key: const ValueKey('series-more'),
                    tooltip: l.novelDetailMore,
                    onPressed: () => _more(series),
                    icon: const Icon(Icons.more_horiz, size: 22),
                  ),
                ],
        ),
        bottomNavigationBar: usable && _failedId == null
            ? _bottom(series, large)
            : null,
        body: Stack(
          children: [
            if (gate == ArtworkContentGate.restoring ||
                gate == null && series == null && state.isLoading)
              const Center(child: CircularProgressIndicator())
            else if (gate != null)
              Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(l.mangaSeriesHidden),
                      if (gate == ArtworkContentGate.restoreFailed)
                        TextButton(
                          onPressed: () =>
                              ref.invalidate(contentControlsProvider),
                          child: Text(l.reload),
                        ),
                    ],
                  ),
                ),
              )
            else if (_failedId != null && usable)
              _chapterError()
            else if (series == null)
              _seriesError(state)
            else
              RefreshIndicator(
                onRefresh: _refresh,
                child: ListView(
                  controller: _scroll,
                  key: ValueKey((_directory, _tab)),
                  physics: const AlwaysScrollableScrollPhysics(),
                  children: [
                    if (_directory)
                      _directoryHeader(series, large)
                    else ...[
                      _hero(series, state, large),
                      _stats(series, state, large),
                      _tabs(large),
                    ],
                    if (state.isLoading || state.isAppending || _opening)
                      const LinearProgressIndicator(),
                    if (library.failure != null)
                      TextButton(
                        key: const ValueKey('series-reading-retry'),
                        onPressed: () => ref.invalidate(mangaReadingProvider),
                        child: Text(l.mangaSeriesLibraryFailed),
                      ),
                    if (watch.needsVerification || watch.failure != null)
                      Semantics(
                        liveRegion: true,
                        child: Padding(
                          key: const ValueKey('series-watch-feedback'),
                          padding: const EdgeInsets.all(16),
                          child: Text(
                            watch.needsVerification
                                ? l.mangaSeriesPageChildren3
                                : l.mangaSeriesWatchFailed(
                                    mangaFailureLabel(watch.failure),
                                  ),
                          ),
                        ),
                      ),
                    if (!_directory && _tab == 1)
                      _synopsis(series)
                    else ...[
                      for (final chapter in _rows(state))
                        MangaSeriesChapterRow(
                          chapter: chapter,
                          showProgress: _tab != 2 || _directory,
                          onTap: _opening ? null : () => _open(chapter.id),
                        ),
                      if (state.chapters.isEmpty &&
                          !state.isLoading &&
                          state.failure == null)
                        Padding(
                          padding: const EdgeInsets.all(24),
                          child: Text(
                            l.mangaSeriesNoChapters,
                            textAlign: TextAlign.center,
                          ),
                        ),
                      if (!_directory && _tab == 2)
                        Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 8,
                          ),
                          child: Text(
                            _rows(state).isEmpty
                                ? l.mangaSeriesNoUpdates
                                : l.mangaSeriesLatestKnown,
                            textAlign: TextAlign.center,
                            style: const TextStyle(fontSize: 10),
                          ),
                        ),
                      if (!_directory)
                        TextButton(
                          key: const ValueKey('series-all'),
                          onPressed: _showDirectory,
                          child: Text(
                            l.mangaSeriesAllChapters,
                            style: const TextStyle(fontSize: 10),
                          ),
                        ),
                      if (_directory) ...[
                        Text(
                          l.mangaSeriesLoaded(state.chapters.length.toString()),
                          textAlign: TextAlign.center,
                          style: const TextStyle(fontSize: 10),
                        ),
                        Text(
                          l.mangaSeriesOnlyLoaded,
                          textAlign: TextAlign.center,
                          style: const TextStyle(fontSize: 10),
                        ),
                        if (state.nextCursor != null)
                          TextButton(
                            key: const ValueKey('series-load-more'),
                            onPressed: state.isLoading || state.isAppending
                                ? null
                                : ref
                                      .read(
                                        mangaSeriesProvider(widget.id).notifier,
                                      )
                                      .loadMore,
                            child: Text(l.mangaSeriesMore),
                          ),
                      ],
                    ],
                    if (state.failure != null)
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: Column(
                          children: [
                            Text(mangaFailureLabel(state.failure)),
                            TextButton(
                              key: const ValueKey('series-retry'),
                              onPressed: state.isLoading || state.isAppending
                                  ? null
                                  : state.failureFromAppend
                                  ? ref
                                        .read(
                                          mangaSeriesProvider(widget.id)
                                              .notifier,
                                        )
                                        .loadMore
                                  : _refresh,
                              child: Text(l.retry),
                            ),
                          ],
                        ),
                      ),
                    if (state.cursorLoop)
                      Padding(
                        padding: const EdgeInsets.all(16),
                        child: Text(l.mangaSeriesPageChildren),
                      ),
                    const SizedBox(height: 12),
                  ],
                ),
              ),
            if (_notice != null && usable && _failedId == null)
              AppPositionedFeedback(
                child: Semantics(
                  liveRegion: true,
                  child: Container(
                    key: const ValueKey('series-notice'),
                    constraints: const BoxConstraints(minHeight: 48),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFF1F2430),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      _notice!,
                      style: const TextStyle(fontSize: 12, color: Colors.white),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  List<MangaChapter> _rows(MangaSeriesState state) {
    if (_directory) {
      return _oldest ? state.chapters.reversed.toList() : state.chapters;
    }
    if (_tab != 2) return state.chapters.take(4).toList();
    final dated = state.chapters
        .where((c) => c.artwork?.createdAt != null && _allowed(c.artwork))
        .toList();
    dated.sort(
      (a, b) => b.artwork!.createdAt!.compareTo(a.artwork!.createdAt!),
    );
    return dated.take(4).toList();
  }

  Widget _hero(MangaSeries series, MangaSeriesState state, bool large) {
    final cover = state.chapters
        .map((c) => c.artwork)
        .where((a) => _allowed(a))
        .firstOrNull;
    final l = context.l10n;
    return SizedBox(
      key: const ValueKey('series-hero'),
      height: large ? 300 : 210,
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (cover != null)
            ArtworkImage(artwork: cover, usage: ArtworkImageUsage.detail)
          else
            ColoredBox(
              color: const Color(0xFF656D78),
              child: Center(
                child: Text(
                  l.mangaSeriesNoCover,
                  style: const TextStyle(color: Colors.white),
                ),
              ),
            ),
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Colors.transparent, Color(0xB3000000)],
              ),
            ),
          ),
          Align(
            alignment: Alignment.bottomCenter,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 6),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 6,
                    children: [
                      _badge(l.mangaSeriesSeriesBadge),
                      if (series.workCount != null)
                        _badge(l.mangaSeriesCount(series.workCount.toString())),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    series.title.isEmpty
                        ? l.mangaSeriesPageTitle
                        : series.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 22,
                      height: 1.45,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                  Row(
                    children: [
                      Expanded(
                        child: InkWell(
                          key: const ValueKey('series-author'),
                          onTap: series.artist.id == null
                              ? null
                              : () => context.push(
                                  '/artists/${Uri.encodeComponent(series.artist.id!)}',
                                ),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 8),
                            child: Text(
                              series.artist.name,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 10,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      MangaWatchButton(
                        seriesId: widget.id,
                        series: series,
                        compact: true,
                        onConfirmed: (watching) => _showNotice(
                          watching
                              ? l.mangaSeriesFollowingAdded
                              : l.mangaSeriesFollowingRemoved,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _badge(String text) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
    decoration: BoxDecoration(
      color: Colors.white.withValues(alpha: .2),
      borderRadius: BorderRadius.circular(12),
    ),
    child: Text(text, style: const TextStyle(fontSize: 9, color: Colors.white)),
  );
  Widget _stats(MangaSeries series, MangaSeriesState state, bool large) {
    final l = context.l10n, reading = ref.watch(mangaReadingProvider);
    final completed = reading.library?.entries
        .where((p) => p.completed && p.artwork.series?.id == widget.id)
        .map((p) => p.artwork.id)
        .toSet()
        .length;
    final dates =
        state.chapters
            .where((c) => _allowed(c.artwork))
            .map((c) => c.artwork!.createdAt)
            .whereType<DateTime>()
            .toList()
          ..sort();
    final values = [
      (
        series.workCount?.toString() ?? l.mangaSeriesUnknown,
        l.mangaSeriesChapterTab,
      ),
      (completed?.toString() ?? l.mangaSeriesUnknown, l.mangaSeriesReadCount),
      (l.mangaSeriesUnknown, l.mangaSeriesStatus),
      (
        dates.isEmpty ? l.mangaSeriesUnknown : _date(dates.last),
        l.mangaSeriesUpdated,
      ),
    ];
    return SizedBox(
      key: const ValueKey('series-stats'),
      height: large ? 112 : 56,
      child: Row(
        children: [
          for (final value in values)
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    value.$1,
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    style: TextStyle(
                      fontSize: value.$2 == l.mangaSeriesUpdated ? 10 : 14,
                    ),
                  ),
                  Text(
                    value.$2,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 9,
                      color: Color(0xFF656D78),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _tabs(bool large) {
    final l = context.l10n;
    final labels = [
      l.mangaSeriesChapterTab,
      l.mangaSeriesSynopsisTab,
      l.mangaSeriesUpdatesTab,
    ];
    return SizedBox(
      key: const ValueKey('series-tabs'),
      height: large ? 64 : 44,
      child: Row(
        children: [
          const SizedBox(width: 8),
          for (var i = 0; i < labels.length; i++)
            TextButton(
              key: ValueKey('series-tab-$i'),
              onPressed: () {
                setState(() => _tab = i);
                _resetScroll();
              },
              style: TextButton.styleFrom(
                foregroundColor: _tab == i
                    ? const Color(0xFF17181A)
                    : const Color(0xFF656D78),
                padding: const EdgeInsets.symmetric(horizontal: 8),
              ).withoutPressOverlay(),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(labels[i], style: const TextStyle(fontSize: 13)),
                  const SizedBox(height: 5),
                  Container(
                    width: 18,
                    height: 2,
                    color: _tab == i
                        ? const Color(0xFF2F6BFF)
                        : Colors.transparent,
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _directoryHeader(MangaSeries series, bool large) => Padding(
    key: const ValueKey('series-directory-header'),
    padding: const EdgeInsets.symmetric(horizontal: 16),
    child: SizedBox(
      height: large ? 96 : 48,
      child: Row(
        children: [
          Expanded(
            child: Text(
              series.title,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 12),
            ),
          ),
          TextButton(
            key: const ValueKey('series-sort'),
            onPressed: () {
              setState(() => _oldest = !_oldest);
              _resetScroll();
            },
            child: Text(
              _oldest
                  ? context.l10n.mangaChapterOldest
                  : context.l10n.mangaChapterNewest,
              style: const TextStyle(fontSize: 10),
            ),
          ),
        ],
      ),
    ),
  );
  Widget _synopsis(MangaSeries series) {
    final l = context.l10n;
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            l.mangaSeriesSynopsisHeading,
            style: const TextStyle(fontSize: 13),
          ),
          const SizedBox(height: 12),
          Text(
            series.caption.isEmpty ? l.mangaSeriesNoSynopsis : series.caption,
            style: const TextStyle(
              fontSize: 11,
              height: 1.8,
              color: Color(0xFF656D78),
            ),
          ),
          const SizedBox(height: 12),
          if (series.artist.id != null)
            TextButton(
              key: const ValueKey('series-synopsis-author'),
              onPressed: () => context.push(
                '/artists/${Uri.encodeComponent(series.artist.id!)}',
              ),
              child: Text(series.artist.name),
            ),
        ],
      ),
    );
  }

  Widget _bottom(MangaSeries series, bool large) {
    final l = context.l10n, reading = ref.watch(mangaReadingProvider);
    final progress = reading.library?.preferences.rememberPosition == true
        ? reading.library?.forSeries(widget.id)
        : null;
    final target = progress?.artwork.id ?? series.firstArtworkId;
    Widget action(String key, IconData icon, String label, VoidCallback tap) =>
        InkWell(
          key: ValueKey(key),
          onTap: tap,
          child: SizedBox(
            width: 48,
            height: 48,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, size: 19),
                const SizedBox(height: 2),
                Text(label, style: const TextStyle(fontSize: 9)),
              ],
            ),
          ),
        );
    final actions = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        action(
          'series-directory',
          Icons.format_list_bulleted,
          l.mangaSeriesDirectory,
          _showDirectory,
        ),
        action(
          'series-share',
          Icons.share_outlined,
          l.novelDetailShare,
          () => _showNotice(l.mangaSeriesShareUnavailable),
        ),
      ],
    );
    final read = FilledButton.icon(
      key: const ValueKey('series-read'),
      onPressed:
          target == null ||
              _opening ||
              reading.isLoading ||
              reading.failure != null
          ? null
          : () => _open(target, first: progress == null),
      style: FilledButton.styleFrom(minimumSize: const Size(153, 48)),
      icon: const Icon(Icons.menu_book_outlined, size: 14),
      label: Text(
        progress == null ? l.mangaSeriesStart : l.mangaSeriesContinue,
        style: const TextStyle(fontSize: 12),
      ),
    );
    return Container(
      key: const ValueKey('series-bottom'),
      color: Theme.of(context).colorScheme.surface,
      padding: EdgeInsets.fromLTRB(
        16,
        4,
        16,
        MediaQuery.paddingOf(context).bottom,
      ),
      child: large
          ? Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                actions,
                SizedBox(width: double.infinity, child: read),
              ],
            )
          : Row(children: [actions, const Spacer(), read]),
    );
  }

  Widget _seriesError(MangaSeriesState state) {
    final l = context.l10n;
    final unavailable = [
      AppFailureKind.permissionDenied,
      AppFailureKind.notFound,
    ].contains(state.failure?.kind);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(l.mangaSeriesLoadFailed, style: const TextStyle(fontSize: 18)),
            const SizedBox(height: 12),
            Text(mangaFailureLabel(state.failure)),
            TextButton(
              key: const ValueKey('series-initial-retry'),
              onPressed: unavailable ? () => context.go('/reading') : _refresh,
              child: Text(unavailable ? l.mangaSeriesDirectory : l.retry),
            ),
          ],
        ),
      ),
    );
  }

  Widget _chapterError() {
    final l = context.l10n;
    final canRetry = ![
      AppFailureKind.permissionDenied,
      AppFailureKind.notFound,
    ].contains(_chapterFailure?.kind);
    return SafeArea(
      top: false,
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                key: const ValueKey('series-unavailable-icon'),
                width: 64,
                height: 64,
                decoration: const BoxDecoration(
                  color: Color(0xFFF0F2F5),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.visibility_off_outlined,
                  size: 28,
                  color: Color(0xFF656D78),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                l.mangaSeriesUnavailableTitle,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                l.mangaSeriesUnavailableBody,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 10, height: 1.6),
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: 220,
                child: FilledButton(
                  key: const ValueKey('series-return-directory'),
                  onPressed: _showDirectory,
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(48),
                  ),
                  child: Text(l.mangaSeriesReturnDirectory),
                ),
              ),
              if (canRetry) ...[
                const SizedBox(height: 12),
                SizedBox(
                  width: 220,
                  child: TextButton(
                    key: const ValueKey('series-chapter-retry'),
                    onPressed: _opening
                        ? null
                        : () => _open(
                            _failedId!,
                            first: _failedFromStart,
                            retry: true,
                          ),
                    style: TextButton.styleFrom(
                      minimumSize: const Size.fromHeight(48),
                    ),
                    child: Text(_opening ? l.mangaSeriesOpenPending : l.reload),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

String _date(DateTime time) =>
    '${time.year}-${time.month.toString().padLeft(2, '0')}-${time.day.toString().padLeft(2, '0')}';

class MangaSeriesChapterRow extends ConsumerWidget {
  const MangaSeriesChapterRow({
    required this.chapter,
    required this.onTap,
    this.showProgress = true,
    super.key,
  });
  final MangaChapter chapter;
  final VoidCallback? onTap;
  final bool showProgress;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final artwork = chapter.artwork;
    final allowed =
        artwork != null &&
        ref.watch(artworkContentGateProvider(artwork)) == null;
    final progress = ref
        .watch(mangaReadingProvider)
        .library
        ?.forArtwork(chapter.id);
    final height =
        76.0 +
        math.max(0.0, MediaQuery.textScalerOf(context).scale(13) - 13) * 4;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: InkWell(
        key: ValueKey('manga-chapter-${chapter.id}'),
        onTap: onTap,
        child: SizedBox(
          height: height,
          child: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(5),
                child: SizedBox(
                  width: 54,
                  height: 54,
                  child: allowed
                      ? ArtworkImage(artwork: artwork)
                      : const ColoredBox(
                          color: Color(0xFFF0F2F5),
                          child: Icon(
                            Icons.hide_image_outlined,
                            color: Color(0xFF656D78),
                          ),
                        ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      allowed ? chapter.title : l.mangaSeriesPageSubtitle4,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 11,
                        color: allowed && progress != null && showProgress
                            ? const Color(0xFF2F6BFF)
                            : null,
                      ),
                    ),
                    const SizedBox(height: 4),
                    if (allowed)
                      Text(
                        [
                          if (artwork.createdAt != null)
                            _date(artwork.createdAt!),
                          if (artwork.pageCount != null)
                            '${artwork.pageCount}P',
                        ].join(' · '),
                        style: const TextStyle(
                          fontSize: 9,
                          color: Color(0xFF656D78),
                        ),
                      ),
                  ],
                ),
              ),
              if (allowed && progress != null && showProgress)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: Text(
                    progress.completed
                        ? l.mangaSeriesCompleted
                        : l.mangaSeriesReading,
                    style: const TextStyle(
                      fontSize: 8,
                      color: Color(0xFF2F6BFF),
                    ),
                  ),
                ),
              const Icon(
                Icons.chevron_right,
                size: 18,
                color: Color(0xFFB0B6BE),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

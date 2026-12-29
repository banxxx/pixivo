import 'dart:async';
import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../../shared/theme/app_press.dart';
import '../../artworks/domain/artwork_detail.dart';
import '../../content_control/application/content_control_providers.dart';
import '../application/manga_providers.dart';
import '../application/manga_reading_providers.dart';
import '../domain/manga_repository.dart';
import '../application/manga_reader_scope.dart';
import 'manga_chapter_icon.dart';
import 'manga_labels.dart';
import 'manga_reader_components.dart';

enum MangaChapterActionKind { chapter, directory, restart }

class MangaChapterAction {
  const MangaChapterAction(this.kind, {this.id, this.fromBeginning = false});
  final MangaChapterActionKind kind;
  final String? id;
  final bool fromBeginning;
}

typedef PrepareMangaChapter = Future<bool> Function(MangaChapter chapter);

mixin _ChapterSheetActions<T extends ConsumerStatefulWidget>
    on ConsumerState<T> {
  late final MangaReaderScope _scope;
  bool _closed = false;
  int _revision = 0, _positionRevision = 0;
  ArtworkDetail get actionDetail;
  bool Function()? get canInteract;
  @override
  void initState() {
    super.initState();
    _scope = ref.read(mangaReaderScopeProvider);
  }

  bool get _usable =>
      mounted &&
      !_closed &&
      (canInteract?.call() ?? true) &&
      ref.read(mangaReaderScopeProvider) == _scope &&
      ref.read(artworkContentGateProvider(actionDetail.artwork)) == null &&
      ModalRoute.of(context)?.isCurrent == true;
  VoidCallback _guard(int revision, VoidCallback action) => () {
    if (_usable && revision == _revision) action();
  };
  bool _chapterStillAvailable(MangaChapter chapter, {bool adjacent = false}) {
    if (!_usable) return false;
    final series = actionDetail.artwork.series;
    if (series == null) return false;
    final state = ref.read(mangaSeriesProvider(series.id));
    if (adjacent && (state.isLoading || state.failure != null)) return false;
    final index = state.chapters.indexWhere((v) => v.id == chapter.id);
    if (index < 0) return false;
    final current = state.chapters[index];
    if (!current.available ||
        ref.read(artworkContentGateProvider(current.artwork!)) != null) {
      return false;
    }
    if (!adjacent) return true;
    final source = state.chapters.indexWhere(
      (v) => v.id == actionDetail.artwork.id,
    );
    return source > 0 && index == source - 1;
  }

  void _respond([MangaChapterAction? action]) {
    if (!_usable) return;
    _closed = true;
    _revision++;
    _positionRevision++;
    Navigator.pop(context, action);
  }
}

class MangaChapterSheet extends ConsumerStatefulWidget {
  const MangaChapterSheet({
    required this.detail,
    required this.page,
    required this.prepare,
    this.canInteract,
    super.key,
  });
  final ArtworkDetail detail;
  final int page;
  final PrepareMangaChapter prepare;
  final bool Function()? canInteract;
  @override
  ConsumerState<MangaChapterSheet> createState() => _MangaChapterSheetState();
}

class _MangaChapterSheetState extends ConsumerState<MangaChapterSheet>
    with _ChapterSheetActions<MangaChapterSheet> {
  @override
  ArtworkDetail get actionDetail => widget.detail;
  @override
  bool Function()? get canInteract => widget.canInteract;
  final _scroll = ScrollController();
  bool _oldest = false, _busy = false, _failed = false, _located = false;
  bool _locating = false;
  String get _series => widget.detail.artwork.series!.id;
  double get _rowHeight =>
      64 + math.max(0, MediaQuery.textScalerOf(context).scale(14) - 14) * 4;
  @override
  void initState() {
    super.initState();
    _scroll.addListener(_appendNearEnd);
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  void _appendNearEnd() {
    if (!_usable ||
        _busy ||
        _locating ||
        !_scroll.hasClients ||
        _scroll.position.extentAfter > 80) {
      return;
    }
    final state = ref.read(mangaSeriesProvider(_series));
    if (state.failure == null &&
        !state.cursorLoop &&
        !state.isLoading &&
        !state.isAppending &&
        state.nextCursor != null) {
      unawaited(ref.read(mangaSeriesProvider(_series).notifier).loadMore());
    }
  }

  Future<void> _locate() async {
    if (!_usable || _busy) return;
    final positionRevision = _positionRevision;
    var state = ref.read(mangaSeriesProvider(_series));
    if (!state.chapters.any((c) => c.id == widget.detail.artwork.id) &&
        state.nextCursor != null &&
        !state.isLoading &&
        !state.isAppending) {
      await ref.read(mangaSeriesProvider(_series).notifier).loadMore();
      if (!_usable || positionRevision != _positionRevision) return;
      state = ref.read(mangaSeriesProvider(_series));
    }
    final rows = _oldest ? state.chapters.reversed.toList() : state.chapters;
    final index = rows.indexWhere((c) => c.id == widget.detail.artwork.id);
    if (!_usable ||
        positionRevision != _positionRevision ||
        index < 0 ||
        !_scroll.hasClients) {
      return;
    }
    _locating = true;
    try {
      _scroll.jumpTo(
        (index == 0 ? 0.0 : 8 + index * _rowHeight).clamp(
          0,
          _scroll.position.maxScrollExtent,
        ),
      );
    } finally {
      _locating = false;
    }
  }

  Future<void> _select(MangaChapter chapter) async {
    if (_busy || !_chapterStillAvailable(chapter)) return;
    _positionRevision++;
    if (chapter.id == widget.detail.artwork.id) {
      _respond();
      return;
    }
    setState(() {
      _busy = true;
      _failed = false;
    });
    var ready = false;
    try {
      ready = await widget.prepare(chapter);
    } catch (_) {}
    if (!mounted || _closed) return;
    if (ready && _chapterStillAvailable(chapter)) {
      _respond(
        MangaChapterAction(MangaChapterActionKind.chapter, id: chapter.id),
      );
    } else {
      setState(() {
        _busy = false;
        _failed = true;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = context.l10n;
    final revision = ++_revision;
    final state = ref.watch(mangaSeriesProvider(_series));
    final controller = ref.read(mangaSeriesProvider(_series).notifier);
    final library = ref.watch(mangaReadingProvider).library;
    final rows = _oldest ? state.chapters.reversed.toList() : state.chapters;
    final total = state.series?.workCount;
    final confirmedTotal = total != null && total >= rows.length
        ? '$total'
        : s.mangaUnknownTotal;
    if (!_located && rows.any((c) => c.id == widget.detail.artwork.id)) {
      _located = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) unawaited(_locate());
      });
    }
    return MangaSheet(
      key: const ValueKey('manga-chapter-sheet'),
      compactHeader: true,
      onClose: _respond,
      title: s.mangaChapterDirectory,
      subtitle: s.mangaChapterSummary(
        state.series?.title ?? widget.detail.artwork.series!.title,
        confirmedTotal,
      ),
      height: 662,
      maxWidth: 640,
      body: Column(
        children: [
          Padding(
            key: const ValueKey('manga-chapter-toolbar'),
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: Row(
              children: [
                Expanded(
                  child: TextButton(
                    key: const ValueKey('manga-chapter-sort'),
                    style: TextButton.styleFrom(
                      alignment: Alignment.centerLeft,
                      minimumSize: const Size(48, 48),
                      padding: EdgeInsets.zero,
                    ),
                    onPressed: rows.isEmpty || _busy
                        ? null
                        : _guard(revision, () {
                            _positionRevision++;
                            setState(() => _oldest = !_oldest);
                          }),
                    child: Text(
                      _oldest ? s.mangaChapterOldest : s.mangaChapterNewest,
                      key: const ValueKey('manga-chapter-sort-label'),
                      style: context
                          .mangaText(13, color: context.mangaSecondary)
                          .copyWith(height: 19 / 13),
                    ),
                  ),
                ),
                TextButton(
                  key: const ValueKey('manga-chapter-locate'),
                  style: TextButton.styleFrom(
                    alignment: Alignment.centerRight,
                    minimumSize: const Size(150, 48),
                    padding: EdgeInsets.zero,
                  ),
                  onPressed: _busy || state.isLoading || state.isAppending
                      ? null
                      : _guard(revision, _locate),
                  child: Text(
                    s.mangaLocateCurrent,
                    key: const ValueKey('manga-chapter-locate-label'),
                    style: context
                        .mangaText(13, color: context.mangaAccent)
                        .copyWith(height: 19 / 13),
                  ),
                ),
              ],
            ),
          ),
          if (_busy) const LinearProgressIndicator(),
          if (_failed)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Text(
                s.mangaChapterOpenFailed,
                key: const ValueKey('manga-chapter-open-failed'),
                style: context.mangaText(12, color: context.mangaError),
              ),
            ),
          Expanded(
            child: ListView.builder(
              key: const ValueKey('manga-chapter-list'),
              controller: _scroll,
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 34),
              itemCount: rows.length + 1,
              itemBuilder: (context, index) {
                if (index == rows.length) {
                  return Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Column(
                      children: [
                        SizedBox(
                          key: const ValueKey('manga-chapter-summary'),
                          height: math.max(
                            48,
                            MediaQuery.textScalerOf(context).scale(17) * 2,
                          ),
                          child: Center(
                            child: Text(
                              s.mangaChaptersLoaded(
                                '${rows.length}',
                                confirmedTotal,
                              ),
                              key: const ValueKey(
                                'manga-chapter-summary-label',
                              ),
                              style: context
                                  .mangaText(12, color: context.mangaSecondary)
                                  .copyWith(height: 17 / 12),
                              textAlign: TextAlign.center,
                            ),
                          ),
                        ),
                        if (state.isLoading || state.isAppending)
                          const Padding(
                            padding: EdgeInsets.all(12),
                            child: CircularProgressIndicator(),
                          ),
                        if (state.failure != null)
                          Text(
                            mangaFailureLabel(state.failure),
                            style: context.mangaText(13),
                            textAlign: TextAlign.center,
                          ),
                        if (state.cursorLoop)
                          Text(
                            s.mangaSeriesPageChildren,
                            style: context.mangaText(12),
                          ),
                        if (state.failure != null || state.nextCursor != null)
                          TextButton(
                            key: const ValueKey('manga-chapter-load'),
                            style: TextButton.styleFrom(
                              foregroundColor: context.mangaSecondary,
                              textStyle: context.mangaText(12),
                            ),
                            onPressed: state.isLoading || state.isAppending
                                ? null
                                : _guard(revision, () {
                                    if (state.series == null ||
                                        state.nextCursor == null) {
                                      unawaited(controller.refresh());
                                    } else {
                                      unawaited(controller.loadMore());
                                    }
                                  }),
                            child: Text(
                              state.failure == null
                                  ? s.mangaSeriesPageChild13
                                  : s.mangaSeriesPageChild12,
                            ),
                          ),
                        if (rows.isEmpty &&
                            !state.isLoading &&
                            state.failure == null)
                          Text(
                            s.mangaSeriesPageChild10,
                            style: context.mangaText(13),
                          ),
                      ],
                    ),
                  );
                }
                final chapter = rows[index], artwork = rows[index].artwork;
                final blocked =
                    artwork != null &&
                    ref.watch(artworkContentGateProvider(artwork)) != null;
                final available = chapter.available && !blocked;
                final current = chapter.id == widget.detail.artwork.id;
                final progress = library?.forArtwork(chapter.id);
                final pages = artwork?.pageCount;
                final pageLabel = pages == null
                    ? s.mangaSeriesPageSubtitle2
                    : s.mangaChapterPages('$pages');
                final status = current
                    ? s.mangaChapterProgress(
                        '${widget.page + 1}',
                        pages == null ? s.mangaUnknownTotal : '$pages',
                      )
                    : progress?.completed == true
                    ? s.mangaChapterRead
                    : progress == null
                    ? s.mangaChapterUnread
                    : s.mangaChapterProgress(
                        '${progress.pageIndex + 1}',
                        progress.pageCount?.toString() ?? s.mangaUnknownTotal,
                      );
                return SizedBox(
                  height: _rowHeight,
                  child: Semantics(
                    selected: current,
                    child: TextButton(
                      key: ValueKey('manga-chapter-${chapter.id}'),
                      style: TextButton.styleFrom(
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        backgroundColor: current
                            ? context.mangaActions.soft
                            : Colors.transparent,
                        foregroundColor: context.mangaInk,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ).withoutPressOverlay(),
                      onPressed: available && !_busy
                          ? _guard(revision, () => _select(chapter))
                          : null,
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(
                                  available
                                      ? chapter.title
                                      : s.mangaSeriesPageSubtitle4,
                                  key: ValueKey(
                                    'manga-chapter-title-${chapter.id}',
                                  ),
                                  style: context
                                      .mangaText(
                                        14,
                                        weight: current
                                            ? FontWeight.w600
                                            : FontWeight.w500,
                                        color: current
                                            ? context.mangaActions.onSoft
                                            : available
                                            ? context.mangaInk
                                            : context.mangaMuted,
                                      )
                                      .copyWith(height: 20 / 14),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  available
                                      ? '$pageLabel · $status'
                                      : s.mangaChapterUnavailable,
                                  key: ValueKey(
                                    'manga-chapter-progress-${chapter.id}',
                                  ),
                                  style: context
                                      .mangaText(
                                        12,
                                        color: context.mangaSecondary,
                                      )
                                      .copyWith(height: 17 / 12),
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 12),
                          MangaChapterIcon(
                            current
                                ? MangaChapterGlyph.current
                                : MangaChapterGlyph.next,
                            key: ValueKey('manga-chapter-icon-${chapter.id}'),
                            color: current
                                ? context.mangaActions.onSoft
                                : context.mangaMuted,
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class MangaCompletionSheet extends ConsumerStatefulWidget {
  const MangaCompletionSheet({
    required this.detail,
    required this.count,
    required this.totalKnown,
    required this.prepare,
    this.canInteract,
    super.key,
  });
  final ArtworkDetail detail;
  final int count;
  final bool totalKnown;
  final PrepareMangaChapter prepare;
  final bool Function()? canInteract;
  @override
  ConsumerState<MangaCompletionSheet> createState() =>
      _MangaCompletionSheetState();
}

class _MangaCompletionSheetState extends ConsumerState<MangaCompletionSheet>
    with _ChapterSheetActions<MangaCompletionSheet> {
  @override
  ArtworkDetail get actionDetail => widget.detail;
  @override
  bool Function()? get canInteract => widget.canInteract;
  bool _busy = false, _failed = false;
  Future<void> _next(MangaChapter chapter) async {
    if (_busy || !_chapterStillAvailable(chapter, adjacent: true)) return;
    setState(() {
      _busy = true;
      _failed = false;
    });
    var ready = false;
    try {
      ready = await widget.prepare(chapter);
    } catch (_) {}
    if (!mounted || _closed) return;
    if (ready && _chapterStillAvailable(chapter, adjacent: true)) {
      _respond(
        MangaChapterAction(
          MangaChapterActionKind.chapter,
          id: chapter.id,
          fromBeginning: true,
        ),
      );
    } else {
      setState(() {
        _busy = false;
        _failed = true;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = context.l10n, series = widget.detail.artwork.series;
    final revision = ++_revision;
    final state = series == null
        ? null
        : ref.watch(mangaSeriesProvider(series.id));
    final index =
        state?.chapters.indexWhere((c) => c.id == widget.detail.artwork.id) ??
        -1;
    final confirmed =
        state != null &&
        state.series != null &&
        !state.isLoading &&
        state.failure == null;
    final candidate = confirmed && index > 0 ? state.chapters[index - 1] : null;
    final blocked =
        candidate?.artwork != null &&
        ref.watch(artworkContentGateProvider(candidate!.artwork!)) != null;
    final next = candidate?.available == true && !blocked ? candidate : null;
    final latest = confirmed && index == 0;
    void result(MangaChapterActionKind kind) =>
        _respond(MangaChapterAction(kind));
    Widget button(
      String key,
      String label,
      VoidCallback? onPressed, {
      bool primary = false,
    }) => SizedBox(
      width: double.infinity,
      height: MediaQuery.textScalerOf(context).scale(14) > 14
          ? MediaQuery.textScalerOf(context).scale(14) * 2.8 + 12
          : 48,
      child: TextButton(
        key: ValueKey(key),
        style: mangaActionStyle(context, primary: primary).copyWith(
          textStyle: WidgetStatePropertyAll(
            context
                .mangaText(14, weight: FontWeight.w600)
                .copyWith(height: 20 / 14),
          ),
        ),
        onPressed: _busy || onPressed == null
            ? null
            : _guard(revision, onPressed),
        child: Text(
          label,
          key: ValueKey('$key-label'),
          maxLines: 2,
          textAlign: TextAlign.center,
        ),
      ),
    );
    final tall =
        next != null ||
        state?.failure != null ||
        candidate != null && next == null ||
        state != null && index < 0;
    return MangaSheet(
      key: const ValueKey('manga-completion-sheet'),
      compactHeader: true,
      onClose: _respond,
      title: widget.totalKnown
          ? s.mangaChapterComplete
          : s.mangaReaderPageChildren4,
      subtitle: widget.detail.artwork.title,
      height: (tall ? 362 : 313) + (_failed ? 48 : 0),
      maxWidth: 640,
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 18, 16, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ConstrainedBox(
              key: const ValueKey('manga-completion-info'),
              constraints: const BoxConstraints(minHeight: 32),
              child: Row(
                children: [
                  MangaChapterIcon(
                    MangaChapterGlyph.complete,
                    key: const ValueKey('manga-completion-icon'),
                    color: context.mangaAccent,
                  ),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      widget.totalKnown
                          ? s.mangaChapterCompleteInfo(
                              '${widget.count}',
                              latest
                                  ? s.mangaChapterLatest
                                  : s.mangaChapterComplete,
                            )
                          : s.mangaReaderPageChildren4,
                      key: const ValueKey('manga-completion-info-label'),
                      style: context.mangaText(14).copyWith(height: 20 / 14),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            if (next != null) ...[
              Text(
                s.mangaNextChapterLabel,
                key: const ValueKey('manga-next-chapter-label'),
                style: context
                    .mangaText(12, color: context.mangaSecondary)
                    .copyWith(height: 17 / 12),
              ),
              const SizedBox(height: 4),
              Text(
                next.title,
                key: const ValueKey('manga-next-chapter-title'),
                style: context
                    .mangaText(15, weight: FontWeight.w500)
                    .copyWith(height: 22 / 15),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 4),
              Text(
                next.artwork!.pageCount == null
                    ? s.mangaSeriesPageSubtitle2
                    : s.mangaChapterPages('${next.artwork!.pageCount}'),
                key: const ValueKey('manga-next-chapter-pages'),
                style: context
                    .mangaText(12, color: context.mangaSecondary)
                    .copyWith(height: 17 / 12),
              ),
            ] else if (latest || series == null)
              Text(
                series == null ? s.mangaStandalone : s.mangaChapterLatestHint,
                key: const ValueKey('manga-completion-hint'),
                style: context
                    .mangaText(13, color: context.mangaSecondary)
                    .copyWith(height: 19 / 13),
              )
            else if (candidate != null)
              Text(s.mangaChapterUnavailable, style: context.mangaText(13))
            else if (state?.isLoading == true || state?.isAppending == true)
              const Center(child: CircularProgressIndicator())
            else
              Text(s.mangaChapterUnconfirmed, style: context.mangaText(13)),
            if (state?.failure != null)
              Text(
                mangaFailureLabel(state!.failure),
                style: context.mangaText(13),
              ),
            if (state?.failure != null ||
                confirmed && index < 0 && state.nextCursor != null)
              TextButton(
                key: const ValueKey('manga-completion-load'),
                onPressed: _busy || state!.isLoading || state.isAppending
                    ? null
                    : _guard(revision, () {
                        final controller = ref.read(
                          mangaSeriesProvider(series!.id).notifier,
                        );
                        unawaited(
                          state.nextCursor == null
                              ? controller.refresh()
                              : controller.loadMore(),
                        );
                      }),
                child: Text(
                  state!.failure != null
                      ? s.mangaSeriesPageChild12
                      : s.mangaSeriesPageChild13,
                ),
              ),
            if (_busy) const LinearProgressIndicator(),
          ],
        ),
      ),
      footer: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (_failed)
            Semantics(
              liveRegion: true,
              child: Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text(
                  s.mangaChapterOpenFailed,
                  key: const ValueKey('manga-chapter-open-failed'),
                  style: context.mangaText(12, color: context.mangaError),
                ),
              ),
            ),
          if (next != null) ...[
            button(
              'manga-continue-next',
              s.mangaContinueNext,
              () => _next(next),
              primary: true,
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: button(
                    'manga-finish-directory',
                    s.mangaChapterDirectory,
                    () => result(MangaChapterActionKind.directory),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: button(
                    'manga-restart',
                    s.mangaRereadShort,
                    () => result(MangaChapterActionKind.restart),
                  ),
                ),
              ],
            ),
          ] else ...[
            if (series != null) ...[
              button(
                'manga-finish-directory',
                s.mangaReturnChapters,
                () => result(MangaChapterActionKind.directory),
                primary: true,
              ),
              const SizedBox(height: 12),
            ],
            button(
              'manga-restart',
              s.mangaReread,
              () => result(MangaChapterActionKind.restart),
              primary: series == null,
            ),
          ],
        ],
      ),
    );
  }
}

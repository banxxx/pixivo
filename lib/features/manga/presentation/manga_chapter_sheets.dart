import 'dart:async';
import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../artworks/domain/artwork_detail.dart';
import '../../content_control/application/content_control_providers.dart';
import '../application/manga_providers.dart';
import '../application/manga_reading_providers.dart';
import '../domain/manga_repository.dart';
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

class MangaChapterSheet extends ConsumerStatefulWidget {
  const MangaChapterSheet({
    required this.detail,
    required this.page,
    required this.prepare,
    super.key,
  });
  final ArtworkDetail detail;
  final int page;
  final PrepareMangaChapter prepare;
  @override
  ConsumerState<MangaChapterSheet> createState() => _MangaChapterSheetState();
}

class _MangaChapterSheetState extends ConsumerState<MangaChapterSheet> {
  final _scroll = ScrollController();
  bool _oldest = false, _busy = false, _failed = false, _located = false;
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
    if (!_scroll.hasClients || _scroll.position.extentAfter > 80) return;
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
    var state = ref.read(mangaSeriesProvider(_series));
    if (!state.chapters.any((c) => c.id == widget.detail.artwork.id) &&
        state.nextCursor != null &&
        !state.isLoading &&
        !state.isAppending) {
      await ref.read(mangaSeriesProvider(_series).notifier).loadMore();
      if (!mounted) return;
      state = ref.read(mangaSeriesProvider(_series));
    }
    final rows = _oldest ? state.chapters.reversed.toList() : state.chapters;
    final index = rows.indexWhere((c) => c.id == widget.detail.artwork.id);
    if (index < 0 || !_scroll.hasClients) return;
    _scroll.jumpTo(
      (index * _rowHeight).clamp(0, _scroll.position.maxScrollExtent),
    );
  }

  Future<void> _select(MangaChapter chapter) async {
    if (_busy) return;
    if (chapter.id == widget.detail.artwork.id) {
      Navigator.pop(context);
      return;
    }
    setState(() {
      _busy = true;
      _failed = false;
    });
    final ready = await widget.prepare(chapter);
    if (!mounted) return;
    if (ready) {
      Navigator.pop(
        context,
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
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                Expanded(
                  child: TextButton(
                    key: const ValueKey('manga-chapter-sort'),
                    style: TextButton.styleFrom(
                      alignment: Alignment.centerLeft,
                      padding: EdgeInsets.zero,
                    ),
                    onPressed: rows.isEmpty || _busy
                        ? null
                        : () {
                            setState(() => _oldest = !_oldest);
                          },
                    child: Text(
                      _oldest ? s.mangaChapterOldest : s.mangaChapterNewest,
                      style: mangaText(13),
                    ),
                  ),
                ),
                TextButton(
                  key: const ValueKey('manga-chapter-locate'),
                  onPressed: _busy || state.isLoading || state.isAppending
                      ? null
                      : _locate,
                  child: Text(
                    s.mangaLocateCurrent,
                    style: mangaText(13, color: const Color(0xff2f6bff)),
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
                style: mangaText(12, color: const Color(0xffff4d4f)),
              ),
            ),
          Expanded(
            child: ListView.builder(
              key: const ValueKey('manga-chapter-list'),
              controller: _scroll,
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 34),
              itemCount: rows.length + 1,
              itemBuilder: (context, index) {
                if (index == rows.length) {
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 20),
                    child: Column(
                      children: [
                        Text(
                          s.mangaChaptersLoaded(
                            '${rows.length}',
                            confirmedTotal,
                          ),
                          style: mangaText(12, color: const Color(0xff656d78)),
                        ),
                        if (state.isLoading || state.isAppending)
                          const Padding(
                            padding: EdgeInsets.all(12),
                            child: CircularProgressIndicator(),
                          ),
                        if (state.failure != null)
                          Text(
                            mangaFailureLabel(state.failure),
                            style: mangaText(13),
                            textAlign: TextAlign.center,
                          ),
                        if (state.cursorLoop)
                          Text(s.mangaSeriesPageChildren, style: mangaText(12)),
                        if (state.failure != null || state.nextCursor != null)
                          TextButton(
                            key: const ValueKey('manga-chapter-load'),
                            onPressed: state.isLoading || state.isAppending
                                ? null
                                : () =>
                                      state.series == null ||
                                          state.nextCursor == null
                                      ? controller.refresh()
                                      : controller.loadMore(),
                            child: Text(
                              state.failure == null
                                  ? s.mangaSeriesPageChild13
                                  : s.mangaSeriesPageChild12,
                            ),
                          ),
                        if (rows.isEmpty &&
                            !state.isLoading &&
                            state.failure == null)
                          Text(s.mangaSeriesPageChild10, style: mangaText(13)),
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
                            ? const Color(0xffeaf0ff)
                            : Colors.transparent,
                        foregroundColor: const Color(0xff17181a),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      onPressed: available && !_busy
                          ? () => _select(chapter)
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
                                  style: mangaText(
                                    14,
                                    color: current
                                        ? const Color(0xff2f6bff)
                                        : const Color(0xff17181a),
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  available
                                      ? '$pageLabel · $status'
                                      : s.mangaChapterUnavailable,
                                  style: mangaText(
                                    12,
                                    color: const Color(0xff656d78),
                                  ),
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ],
                            ),
                          ),
                          Icon(
                            current
                                ? Icons.menu_book_outlined
                                : Icons.chevron_right,
                            size: 20,
                            color: current
                                ? const Color(0xff2f6bff)
                                : const Color(0xff9aa2ad),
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
    super.key,
  });
  final ArtworkDetail detail;
  final int count;
  final bool totalKnown;
  final PrepareMangaChapter prepare;
  @override
  ConsumerState<MangaCompletionSheet> createState() =>
      _MangaCompletionSheetState();
}

class _MangaCompletionSheetState extends ConsumerState<MangaCompletionSheet> {
  bool _busy = false, _failed = false;
  Future<void> _next(MangaChapter chapter) async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _failed = false;
    });
    final ready = await widget.prepare(chapter);
    if (!mounted) return;
    if (ready) {
      Navigator.pop(
        context,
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
        Navigator.pop(context, MangaChapterAction(kind));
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
        style: mangaActionStyle(primary: primary)
            .copyWith(textStyle: WidgetStatePropertyAll(mangaText(14))),
        onPressed: _busy ? null : onPressed,
        child: Text(label, maxLines: 2, textAlign: TextAlign.center),
      ),
    );
    final tall =
        next != null ||
        state?.failure != null ||
        candidate != null && next == null ||
        state != null && index < 0;
    return MangaSheet(
      key: const ValueKey('manga-completion-sheet'),
      title: widget.totalKnown
          ? s.mangaChapterComplete
          : s.mangaReaderPageChildren4,
      subtitle: widget.detail.artwork.title,
      height: tall ? 362 : 313,
      maxWidth: 640,
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(
                  Icons.check_circle_outline,
                  size: 20,
                  color: Color(0xff2f6bff),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    widget.totalKnown
                        ? s.mangaChapterCompleteInfo(
                            '${widget.count}',
                            latest
                                ? s.mangaChapterLatest
                                : s.mangaChapterComplete,
                          )
                        : s.mangaReaderPageChildren4,
                    style: mangaText(14),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            if (next != null) ...[
              Text(
                s.mangaNextChapterLabel,
                style: mangaText(12, color: const Color(0xff656d78)),
              ),
              const SizedBox(height: 4),
              Text(
                next.title,
                style: mangaText(15),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 4),
              Text(
                next.artwork!.pageCount == null
                    ? s.mangaSeriesPageSubtitle2
                    : s.mangaChapterPages('${next.artwork!.pageCount}'),
                style: mangaText(12, color: const Color(0xff656d78)),
              ),
            ] else if (latest || series == null)
              Text(
                series == null ? s.mangaStandalone : s.mangaChapterLatestHint,
                style: mangaText(13, color: const Color(0xff656d78)),
              )
            else if (candidate != null)
              Text(s.mangaChapterUnavailable, style: mangaText(13))
            else if (state?.isLoading == true || state?.isAppending == true)
              const Center(child: CircularProgressIndicator())
            else
              Text(s.mangaChapterUnconfirmed, style: mangaText(13)),
            if (state?.failure != null)
              Text(mangaFailureLabel(state!.failure), style: mangaText(13)),
            if (state?.failure != null ||
                confirmed && index < 0 && state.nextCursor != null)
              TextButton(
                key: const ValueKey('manga-completion-load'),
                onPressed: _busy || state!.isLoading || state.isAppending
                    ? null
                    : () {
                        final controller = ref.read(
                          mangaSeriesProvider(series!.id).notifier,
                        );
                        unawaited(
                          state.nextCursor == null
                              ? controller.refresh()
                              : controller.loadMore(),
                        );
                      },
                child: Text(
                  state!.failure != null
                      ? s.mangaSeriesPageChild12
                      : s.mangaSeriesPageChild13,
                ),
              ),
            if (_busy) const LinearProgressIndicator(),
            if (_failed)
              Text(
                s.mangaChapterOpenFailed,
                key: const ValueKey('manga-chapter-open-failed'),
                style: mangaText(12, color: const Color(0xffff4d4f)),
              ),
          ],
        ),
      ),
      footer: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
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
                    s.mangaReread,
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

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../../app/theme/app_theme.dart';
import '../../../shared/theme/app_press.dart';
import '../../../shared/widgets/app_glyph.dart';
import '../../../shared/widgets/reading_recovery.dart';
import '../../../shared/widgets/page_header.dart';
import '../../../shared/widgets/app_modal.dart';
import '../../../shared/widgets/app_surface.dart';
import '../../artworks/application/artwork_providers.dart';
import '../../artworks/presentation/widgets/artwork_image.dart';
import '../application/novel_providers.dart';
import '../application/novel_reader_scope.dart';
import '../application/novel_reading_providers.dart';
import '../domain/novel.dart';
import '../domain/novel_reading.dart';
import 'novel_reader_controls.dart';
import 'novel_reader_failure.dart';
import 'novel_widgets.dart';

class NovelReaderPage extends ConsumerWidget {
  const NovelReaderPage({required this.id, this.fromStart = false, super.key});
  final String id;
  final bool fromStart;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scope = ref.watch(novelReaderScopeProvider);
    return ref
        .watch(novelDetailProvider(id))
        .when(
          loading: () => Scaffold(
            appBar: AppBar(title: Text(context.l10n.novelReaderPageTitle)),
            body: const Center(child: CircularProgressIndicator()),
          ),
          error: (error, _) => Scaffold(
            appBar: AppBar(title: Text(context.l10n.novelReaderPageTitle)),
            body: ReadingRecovery(
              error: error,
              title: context.l10n.novelDetailLoadFailed,
              onLogin: () =>
                  readingLogin(context, '/novels/${Uri.encodeComponent(id)}'),
              onRetry: () => ref.invalidate(novelDetailProvider(id)),
            ),
          ),
          data: (novel) => ref.watch(novelGateProvider(novel)) == null
              ? _DocumentLoader(
                  key: ValueKey((id, scope, fromStart)),
                  novel: novel,
                  fromStart: fromStart,
                )
              : Scaffold(
                  appBar: AppBar(
                    title: Text(context.l10n.novelReaderPageTitle),
                  ),
                  body: NovelGate(
                    novel: novel,
                    builder: (_) =>
                        _DocumentLoader(novel: novel, fromStart: fromStart),
                  ),
                ),
        );
  }
}

class _DocumentLoader extends ConsumerWidget {
  const _DocumentLoader({
    required this.novel,
    this.fromStart = false,
    super.key,
  });
  final Novel novel;
  final bool fromStart;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final reading = ref.watch(novelReadingProvider), s = context.l10n;
    if (reading.library == null) {
      return Scaffold(
        appBar: AppBar(title: Text(s.novelReaderPageTitle)),
        body: reading.isLoading
            ? const Center(child: CircularProgressIndicator())
            : PageMessage(
                title: s.shelfLocalFailed,
                action: TextButton(
                  key: const ValueKey('reader-local-retry'),
                  onPressed: () => ref.invalidate(novelReadingProvider),
                  child: Text(s.reload),
                ),
              ),
      );
    }
    final request = ref.watch(novelDocumentProvider(novel.id));
    return request.when(
      skipLoadingOnRefresh: false,
      loading: () => NovelReaderFailure(
        key: ObjectKey(request),
        novel: novel,
        request: request,
        theme: reading.library!.preferences.theme,
      ),
      error: (error, _) => NovelReaderFailure(
        key: ObjectKey(request),
        novel: novel,
        request: request,
        theme: reading.library!.preferences.theme,
      ),
      data: (document) => _Reader(
        key: ValueKey((
          document,
          ref.watch(novelReaderScopeProvider),
          fromStart,
        )),
        novel: novel,
        document: document,
        fromStart: fromStart,
      ),
    );
  }
}

/// Bounded presentation sections; anchors always refer to the original source.
List<List<int>> novelReadingSections(NovelDocument document) {
  final sections = <List<int>>[];
  var current = <int>[], length = 0;
  void flush() {
    if (current.isNotEmpty) {
      sections.add(current);
      current = [];
      length = 0;
    }
  }

  for (var i = 0; i < document.blocks.length; i++) {
    final block = document.blocks[i];
    if (block.kind == NovelBlockKind.pageBreak ||
        block.kind == NovelBlockKind.heading && length > 0 ||
        length + block.text.length > 1400) {
      flush();
    }
    current.add(i);
    length += block.text.length;
  }
  flush();
  return sections;
}

class _Reader extends ConsumerStatefulWidget {
  const _Reader({
    required this.novel,
    required this.document,
    this.fromStart = false,
    super.key,
  });
  final Novel novel;
  final NovelDocument document;
  final bool fromStart;
  @override
  ConsumerState<_Reader> createState() => _ReaderState();
}

class _ReaderState extends ConsumerState<_Reader> with WidgetsBindingObserver {
  late final List<List<int>> _sections;
  late final PageController _pages;
  late final NovelReaderScope _scope;
  late int _section, _anchor, _targetAnchor;
  int _controlsGeneration = 0;
  bool _bookmarkChecking = false;
  bool _controls = true,
      _completed = false,
      _changed = false,
      _latest = false,
      _completing = false,
      _leaving = false;
  (Size, TextScaler)? _layout;
  (double, NovelTheme, double)? _renderedPreferences;
  bool get _valid =>
      mounted &&
      ref.read(novelReaderScopeProvider) == _scope &&
      ref.read(novelGateProvider(widget.novel)) == null;
  bool get _current => _valid && ModalRoute.of(context)?.isCurrent == true;
  bool get _canAct => _current && !_leaving && !_completing;
  bool get _latestConfirmed {
    final id = widget.novel.seriesId;
    if (id == null || widget.document.next != null) return false;
    final series = ref.read(novelSeriesProvider(id)).asData?.value.series;
    return series?.id == id &&
        series?.masked == false &&
        series?.latestNovelId == widget.novel.id;
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _scope = ref.read(novelReaderScopeProvider);
    _sections = novelReadingSections(widget.document);
    final previous = ref
        .read(novelReadingProvider)
        .library
        ?.forNovel(widget.novel.id);
    _changed =
        previous != null && previous.fingerprint != widget.document.fingerprint;
    _anchor = widget.fromStart || previous == null || _changed
        ? 0
        : widget.document.blockAt(previous.offset);
    _targetAnchor = _anchor;
    _completed = !widget.fromStart && previous?.completed == true && !_changed;
    _section = _sections.indexWhere((s) => s.contains(_anchor));
    if (_section < 0) _section = 0;
    _pages = PageController(initialPage: _section);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_valid) unawaited(_save());
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final layout = (
      MediaQuery.sizeOf(context),
      MediaQuery.textScalerOf(context),
    );
    if (_layout != null && _layout != layout) _targetAnchor = _anchor;
    _layout = layout;
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _pages.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) unawaited(_save());
  }

  Future<bool> _save() {
    if (!_valid || widget.document.blocks.isEmpty) return Future.value(false);
    return ref
        .read(novelReadingProvider.notifier)
        .record(
          NovelProgress(
            novel: widget.novel,
            offset: widget.document.blocks[_anchor].offset,
            fingerprint: widget.document.fingerprint,
            updatedAt: DateTime.now().toUtc(),
            completed: _completed,
          ),
        );
  }

  void _jump(int block) {
    if (!_current || _latest || _leaving) return;
    final section = _sections.indexWhere((s) => s.contains(block));
    if (section < 0) return;
    if (block == _anchor && section == _section) return;
    setState(() {
      _anchor = block;
      _targetAnchor = block;
      _section = section;
      _completed = false;
      _latest = false;
    });
    if (_pages.hasClients) _pages.jumpToPage(section);
    unawaited(_save());
  }

  Future<T?> _sheet<T>(Widget child) => showAppBottomSheet<T>(
    context: context,
    showDragHandle: false,
    backgroundColor: Colors.transparent,
    barrierColor: Theme.of(context).brightness == Brightness.dark
        ? const Color(0x80000000)
        : const Color(0x5217181a),
    builder: (context) => NovelReaderScopeGuard(
      scope: _scope,
      novel: widget.novel,
      child: child is ReaderSettingsSheet
          ? child
          : Theme(
              data: novelReaderTheme(
                context,
                ref.read(novelReadingProvider).library?.preferences.theme ??
                    NovelTheme.paper,
              ),
              child: child,
            ),
    ),
  );
  Future<void> _toc({bool fromContent = false}) async {
    if (!_canAct || _latest || !_controls && !fromContent) return;
    final target = await _sheet<Object>(
      ReaderDirectorySheet(
        novel: widget.novel,
        document: widget.document,
        anchor: _anchor,
      ),
    );
    if (!_current) return;
    if (target is int) _jump(target);
    if (target is String) await _openNovel(target);
  }

  Future<void> _settings() async {
    if (!_canAct || _latest || !_controls) return;
    await _sheet<void>(
      ReaderSettingsSheet(
        title: widget.novel.title,
        preview:
            widget.document.blocks
                .where(
                  (b) =>
                      b.kind == NovelBlockKind.text && b.text.trim().isNotEmpty,
                )
                .firstOrNull
                ?.text
                .trim() ??
            '',
        onChanged: (value) {
          if (!_valid) return;
          setState(() => _targetAnchor = _anchor);
          unawaited(
            ref.read(novelReadingProvider.notifier).savePreferences(value),
          );
        },
      ),
    );
  }

  Future<void> _progress() async {
    if (!_canAct || _latest || !_controls) return;
    final block = await _sheet<int>(
      ReaderProgressSheet(
        novel: widget.novel,
        document: widget.document,
        anchor: _anchor,
      ),
    );
    if (_canAct && !_latest && block != null) _jump(block);
  }

  Future<void> _openNovel(String id) async {
    if (!_canAct || _latest) return;
    final position = (_anchor, _completed);
    setState(() => _leaving = true);
    final saved = await _save();
    if (!mounted || !_valid) return;
    if (saved &&
        _current &&
        position == (_anchor, _completed) &&
        !ref.read(novelReadingProvider).unsavedIds.contains(widget.novel.id)) {
      context.pushReplacement('/novels/${Uri.encodeComponent(id)}/read');
    } else {
      setState(() => _leaving = false);
    }
  }

  Future<void> _complete() async {
    if (!_canAct || _latest) return;
    if (_completed &&
        !ref.read(novelReadingProvider).unsavedIds.contains(widget.novel.id)) {
      if (_latestConfirmed) setState(() => _latest = true);
      return;
    }
    final position = (_section, _anchor);
    setState(() {
      _completed = true;
      _completing = true;
    });
    final saved = await _save();
    if (!_valid) return;
    setState(() => _completing = false);
    if (saved &&
        _current &&
        _completed &&
        position == (_section, _anchor) &&
        !ref.read(novelReadingProvider).unsavedIds.contains(widget.novel.id) &&
        _latestConfirmed) {
      setState(() => _latest = true);
    }
  }

  void _returnFromLatest() {
    if (!_canAct || !_latest) return;
    setState(() {
      _latest = false;
      _targetAnchor = _anchor;
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_current && !_latest && _pages.hasClients) {
        _pages.jumpToPage(_section);
      }
    });
  }

  Future<void> _openSeries() async {
    final id = widget.novel.seriesId;
    if (!_canAct || !_latest || id == null) return;
    setState(() => _leaving = true);
    final saved = await _save();
    if (!mounted || !_valid) return;
    if (saved &&
        _current &&
        _latest &&
        !ref.read(novelReadingProvider).unsavedIds.contains(widget.novel.id)) {
      context.push('/novel-series/${Uri.encodeComponent(id)}');
    }
    setState(() => _leaving = false);
  }

  Future<void> _watchLatest({bool verify = false}) async {
    final id = widget.novel.seriesId;
    if (!_canAct || !_latest || id == null) return;
    final provider = novelActionProvider((kind: NovelActionKind.watch, id: id));
    final state = ref.read(provider);
    if (state.busy) return;
    final action = ref.read(provider.notifier);
    if (verify) {
      if (state.uncertain) await action.verify();
    } else {
      final watched =
          state.value ??
          ref.read(novelSeriesProvider(id)).asData?.value.series.watching;
      if (!state.uncertain && watched != true) await action.set(true);
    }
  }

  Future<void> _back() async {
    if (!_canAct) return;
    if (_latest) {
      _returnFromLatest();
      return;
    }
    _leaving = true;
    await _save();
    if (!mounted) return;
    if (_current) {
      if (context.canPop()) {
        context.pop();
      } else {
        context.go('/novels/${widget.novel.id}');
      }
    } else if (_valid) {
      setState(() => _leaving = false);
    }
  }

  Future<void> _bookmark() async {
    if (!_canAct || _latest || !_controls || _bookmarkChecking) return;
    _bookmarkChecking = true;
    final generation = _controlsGeneration;
    final provider = novelActionProvider((
      kind: NovelActionKind.bookmark,
      id: widget.novel.id,
    ));
    final controller = ref.read(provider.notifier);
    try {
      if (!await controller.verify() ||
          !_canAct ||
          _latest ||
          !_controls ||
          generation != _controlsGeneration) {
        return;
      }
      await _sheet<void>(NovelBookmarkSheet(novel: widget.novel));
    } finally {
      _bookmarkChecking = false;
    }
  }

  void _toggle(int generation) {
    if (!_canAct || _latest || generation != _controlsGeneration) return;
    setState(() {
      _targetAnchor = _anchor;
      _controls = !_controls;
      _controlsGeneration++;
    });
  }

  double get _fraction => _completed
      ? 1
      : widget.document.length == 0
      ? 0
      : widget.document.blocks[_anchor].offset / widget.document.length;
  Widget _end(BuildContext context) {
    final s = context.l10n,
        reading = ref.watch(novelReadingProvider),
        next = widget.document.next;
    final seriesId = widget.novel.seriesId;
    final series = next == null && seriesId != null
        ? ref.watch(novelSeriesProvider(seriesId))
        : null;
    final latest = _latestConfirmed;
    final busy = _leaving || _completing;
    final failed = reading.progressFailures.containsKey(widget.novel.id);
    final saving = reading.unsavedIds.contains(widget.novel.id) && !failed;
    final buttonText = readerText(
      context,
      12,
      weight: FontWeight.w400,
    ).copyWith(height: 17 / 12);
    return Padding(
      key: const ValueKey('reader-end'),
      padding: const EdgeInsets.only(top: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            _completed ? s.readerCompleted : s.readerEnd,
            key: const ValueKey('reader-end-title'),
            style: readerText(
              context,
              18,
              weight: FontWeight.w700,
            ).copyWith(height: 26 / 18),
          ),
          const SizedBox(height: 16),
          if (next != null)
            AppSurface.frosted(
              key: const ValueKey('reader-next-card'),
              cornerRadius: 16,
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 140),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        next.title,
                        key: const ValueKey('reader-next-title'),
                        style: readerText(
                          context,
                          13,
                          weight: FontWeight.w400,
                        ).copyWith(height: 19 / 13),
                      ),
                      if (widget.novel.seriesTitle?.isNotEmpty == true) ...[
                        const SizedBox(height: 8),
                        Text(
                          widget.novel.seriesTitle!,
                          key: const ValueKey('reader-next-series'),
                          style: readerText(
                            context,
                            10,
                            secondary: true,
                          ).copyWith(height: 14 / 10),
                        ),
                      ],
                      const SizedBox(height: 8),
                      FilledButton(
                        key: const ValueKey('reader-next-novel'),
                        style: FilledButton.styleFrom(textStyle: buttonText),
                        onPressed: next.viewable && !busy
                            ? () => _openNovel(next.id)
                            : null,
                        child: Text(
                          next.viewable
                              ? s.readerNext
                              : s.novelReaderPageChild6,
                          key: const ValueKey('reader-next-text'),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            )
          else
            Text(
              s.readerNoNext,
              key: const ValueKey('reader-no-next'),
              style: readerText(context, 12, secondary: true),
            ),
          if (!_completed || latest) ...[
            const SizedBox(height: 16),
            FilledButton(
              key: const ValueKey('reader-complete'),
              style: FilledButton.styleFrom(textStyle: buttonText),
              onPressed: busy ? null : _complete,
              child: Text(
                _completing
                    ? s.readerSaving
                    : failed
                    ? s.readerProgressRetry
                    : _completed
                    ? s.readerLatest
                    : s.readerComplete,
              ),
            ),
          ],
          const SizedBox(height: 16),
          TextButton(
            key: const ValueKey('reader-end-directory'),
            style: TextButton.styleFrom(
              backgroundColor: Theme.of(context)
                  .colorScheme
                  .surfaceContainerLow,
              foregroundColor: Theme.of(context).colorScheme.onSurface,
              minimumSize: const Size(48, 48),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              textStyle: buttonText,
            ).withoutPressOverlay(),
            onPressed: busy ? null : () => _toc(fromContent: true),
            child: Text(
              s.readerDirectory,
              key: const ValueKey('reader-end-directory-text'),
            ),
          ),
          if (series?.hasError == true)
            TextButton(
              key: const ValueKey('reader-latest-check'),
              onPressed: busy
                  ? null
                  : () {
                      if (_canAct) {
                        ref.invalidate(novelSeriesProvider(seriesId!));
                      }
                    },
              child: Text(s.readerLatestCheck),
            ),
          if (series != null && !latest && !series.isLoading && series.hasValue)
            Text(
              s.readerUnknownLatest,
              style: readerText(context, 11, secondary: true),
            ),
          const SizedBox(height: 16),
          Semantics(
            liveRegion: true,
            child: Padding(
              key: const ValueKey('reader-end-save-notice'),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Row(
                children: [
                  AppGlyphIcon(
                    AppGlyph.infoOutline,
                    key: const ValueKey('reader-end-save-icon'),
                    size: 14,
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      failed
                          ? s.readerProgressUnsaved
                          : saving
                          ? s.readerSaving
                          : s.readerSaved,
                      key: const ValueKey('reader-end-save-text'),
                      style: readerText(
                        context,
                        10,
                        secondary: true,
                      ).copyWith(height: 15 / 10),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _latestBody(BuildContext context) {
    final s = context.l10n, id = widget.novel.seriesId!;
    final provider = novelActionProvider((kind: NovelActionKind.watch, id: id));
    final state = ref.watch(provider);
    final info = ref.watch(novelSeriesProvider(id)).asData?.value.series;
    final watched = state.value ?? info?.watching;
    final confirmed = _latestConfirmed;
    final buttonText = readerText(
      context,
      14,
      weight: FontWeight.w400,
    ).copyWith(height: 20 / 14);
    final reading = ref.watch(novelReadingProvider);
    return ReaderStatus(
      key: const ValueKey('reader-latest'),
      refined: true,
      title: confirmed ? s.readerLatest : s.readerUnknownLatest,
      message: confirmed
          ? s.readerLatestHint(widget.novel.title)
          : s.readerLatestCheck,
      icon: AppGlyph.book,
      note: s.readerWatchSeparate,
      actions: [
        FilledButton(
          key: const ValueKey('reader-watch'),
          style: FilledButton.styleFrom(textStyle: buttonText),
          onPressed:
              state.busy || state.uncertain || watched == true || _leaving
              ? null
              : () => _watchLatest(),
          child: Text(
            watched == true ? s.readerWatched : s.novelSeriesPageChild,
            key: const ValueKey('reader-watch-text'),
          ),
        ),
        if (state.failure != null)
          Text(
            novelFailureLabel(state.failure),
            key: const ValueKey('reader-watch-error'),
            style: readerText(context, 12, secondary: true),
            textAlign: TextAlign.center,
          ),
        if (state.uncertain)
          TextButton(
            key: const ValueKey('reader-watch-verify'),
            onPressed: state.busy || _leaving
                ? null
                : () => _watchLatest(verify: true),
            child: Text(s.novelSeriesPageChild3),
          ),
        TextButton(
          key: const ValueKey('reader-back-series'),
          style: TextButton.styleFrom(
            backgroundColor: Theme.of(context).colorScheme.surfaceContainerLow,
            foregroundColor: Theme.of(context).colorScheme.onSurface,
            minimumSize: const Size(48, 48),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            textStyle: buttonText,
          ).withoutPressOverlay(),
          onPressed: _leaving ? null : _openSeries,
          child: Text(
            s.readerBackSeries,
            key: const ValueKey('reader-back-series-text'),
          ),
        ),
        if (reading.unsavedIds.contains(widget.novel.id)) ...[
          Text(
            reading.progressFailures.containsKey(widget.novel.id)
                ? s.readerProgressUnsaved
                : s.readerSaving,
            key: const ValueKey('reader-latest-save-notice'),
            style: readerText(context, 10, secondary: true),
          ),
          TextButton(
            key: const ValueKey('reader-latest-save-retry'),
            onPressed: _leaving
                ? null
                : () {
                    if (_canAct && _latest) unawaited(_save());
                  },
            child: Text(s.readerProgressRetry),
          ),
        ],
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final controlsGeneration = _controlsGeneration;
    final reading = ref.watch(novelReadingProvider),
        p = reading.library?.preferences;
    if (p == null || widget.document.blocks.isEmpty) {
      return const SizedBox.shrink();
    }
    final preferences = (p.fontSize, p.theme, p.lineHeight);
    if (_renderedPreferences != null && _renderedPreferences != preferences) {
      _targetAnchor = _anchor;
    }
    _renderedPreferences = preferences;
    final bookmark = ref.watch(
      novelActionProvider((
        kind: NovelActionKind.bookmark,
        id: widget.novel.id,
      )),
    );
    return Theme(
      data: novelReaderTheme(context, p.theme, statusPage: _latest),
      child: Builder(
        builder: (context) {
          final s = context.l10n, c = Theme.of(context).colorScheme;
          return PopScope(
            canPop: !_latest && _controls,
            onPopInvokedWithResult: (didPop, result) {
              if (!didPop && _latest) _returnFromLatest();
              if (!didPop && !_latest && !_controls) {
                _toggle(controlsGeneration);
              }
              if (didPop && !_leaving) unawaited(_save());
            },
            child: Scaffold(
              appBar: _controls || _latest
                  ? AppBar(
                      key: const ValueKey('reader-header'),
                      toolbarHeight: 52,
                      titleSpacing: 0,
                      leadingWidth: _latest ? 48 : 52,
                      leading: IconButton(
                        key: const ValueKey('reader-back'),
                        tooltip: _latest ? s.readerReturn : s.back,
                        onPressed: _latest ? _returnFromLatest : _back,
                        icon: Padding(
                          padding: EdgeInsets.only(left: _latest ? 0 : 10),
                          child: AppGlyphIcon(
                            AppGlyph.chevronLeft,
                            size: 22,
                            color: c.onSurface,
                          ),
                        ),
                      ),
                      title: Text(
                        _latest ? s.ugoiraContentStatus : widget.novel.title,
                        key: const ValueKey('reader-header-title'),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: readerText(
                          context,
                          _latest ? 17 : 11,
                          secondary: !_latest,
                          weight: FontWeight.w400,
                        ).copyWith(height: _latest ? 25 / 17 : 16 / 11),
                      ),
                      actions: !_latest
                          ? [
                              IconButton(
                                key: const ValueKey('reader-toc'),
                                tooltip: s.novelReaderPageTooltip,
                                onPressed: _toc,
                                icon: Icon(
                                  Icons.format_list_bulleted_rounded,
                                  size: 18,
                                  color: c.onSurfaceVariant,
                                ),
                              ),
                              IconButton(
                                key: const ValueKey('reader-settings'),
                                tooltip: s.novelReaderPageChildren2,
                                onPressed: _settings,
                                icon: AppGlyphIcon(
                                  AppGlyph.type,
                                  size: 18,
                                  color: c.onSurfaceVariant,
                                ),
                              ),
                              IconButton(
                                key: const ValueKey('reader-bookmark'),
                                tooltip: s.novelDetailPageLabel,
                                onPressed: bookmark.busy ? null : _bookmark,
                                icon: AppGlyphIcon(
                                  (bookmark.value ??
                                              widget.novel.isBookmarked) ==
                                          true
                                      ? AppGlyph.heartFilled
                                      : AppGlyph.heartOutline,
                                  size: 18,
                                  color: c.onSurfaceVariant,
                                ),
                              ),
                            ]
                          : null,
                    )
                  : null,
              body: SafeArea(
                child: _latest
                    ? _latestBody(context)
                    : Column(
                        children: [
                          if (_changed && _controls)
                            Padding(
                              padding: const EdgeInsets.all(8),
                              child: Text(
                                s.novelReaderPageChild2,
                                style: readerText(context, 11),
                              ),
                            ),
                          if (reading.progressFailures.containsKey(
                            widget.novel.id,
                          ))
                            TextButton(
                              key: const ValueKey('reader-progress-retry'),
                              onPressed: () {
                                if (_canAct && !_latest) unawaited(_save());
                              },
                              child: Text(s.readerProgressRetry),
                            ),
                          if (reading.preferencesFailure != null)
                            TextButton(
                              key: const ValueKey('reader-preferences-retry'),
                              onPressed: () {
                                if (_canAct && !_latest) {
                                  ref
                                      .read(novelReadingProvider.notifier)
                                      .retryPreferences();
                                }
                              },
                              child: Text(s.readerPreferencesRetry),
                            ),
                          if (bookmark.failure != null)
                            Text(
                              novelFailureLabel(bookmark.failure),
                              style: readerText(context, 11),
                            ),
                          Expanded(
                            child: Stack(
                              children: [
                                PageView.builder(
                                  key: const ValueKey('reader-pages'),
                                  controller: _pages,
                                  itemCount: _sections.length,
                                  onPageChanged: (value) {
                                    if (_section == value ||
                                        !_current ||
                                        _latest ||
                                        _leaving) {
                                      return;
                                    }
                                    setState(() {
                                      _section = value;
                                      _anchor = _sections[value].first;
                                      _targetAnchor = _anchor;
                                      _completed = false;
                                    });
                                    unawaited(_save());
                                  },
                                  itemBuilder: (context, index) =>
                                      _ReadingSection(
                                        key: ValueKey((
                                          index,
                                          p.fontSize,
                                          p.theme,
                                          p.lineHeight,
                                          _controls,
                                          _layout,
                                        )),
                                        document: widget.document,
                                        indices: _sections[index],
                                        initialAnchor:
                                            _sections[index].contains(
                                              _targetAnchor,
                                            )
                                            ? _targetAnchor
                                            : _sections[index].first,
                                        fontSize: p.fontSize,
                                        lineHeight: p.lineHeight,
                                        ink: c.onSurface,
                                        title: widget.novel.title,
                                        meta: [
                                          if (widget.novel.seriesTitle != null)
                                            widget.novel.seriesTitle!,
                                          if (widget
                                              .novel
                                              .author
                                              .name
                                              .isNotEmpty)
                                            widget.novel.author.name,
                                          if (widget.novel.textLength != null)
                                            s.novelDetailPageChildren2(
                                              '${widget.novel.textLength}',
                                            ),
                                        ].join(' · '),
                                        trailing: index == _sections.length - 1
                                            ? _end(context)
                                            : null,
                                        onAnchor: (block) {
                                          if (index == _section &&
                                              block != _anchor &&
                                              _current) {
                                            setState(() => _anchor = block);
                                            unawaited(_save());
                                          }
                                        },
                                        onJump: _jump,
                                        onToggle: () =>
                                            _toggle(controlsGeneration),
                                      ),
                                ),
                                if (!_controls)
                                  Positioned(
                                    top: 0,
                                    right: 0,
                                    child: Semantics(
                                      button: true,
                                      label: s.readerShowControls,
                                      child: InkWell(
                                        key: const ValueKey(
                                          'reader-show-controls',
                                        ),
                                        onTap: () =>
                                            _toggle(controlsGeneration),
                                        child: const SizedBox(
                                          width: 48,
                                          height: 48,
                                        ),
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                          if (_controls)
                            Column(
                              key: const ValueKey('reader-bottom'),
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                LinearProgressIndicator(
                                  key: const ValueKey('reader-track'),
                                  value: _fraction.clamp(0, 1),
                                  minHeight: 2,
                                  color: AppActionColors.of(context).fill,
                                  backgroundColor: c.surfaceContainerHighest,
                                  trackGap: 0,
                                  stopIndicatorRadius: 0,
                                ),
                                Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 3,
                                  ),
                                  child: Row(
                                    children: [
                                      _tool(
                                        context,
                                        'reader-bottom-toc',
                                        AppGlyph.listCheck,
                                        s.readerDirectory,
                                        _toc,
                                        alignment: const AlignmentDirectional(
                                          -.6,
                                          0,
                                        ),
                                      ),
                                      _tool(
                                        context,
                                        'reader-previous',
                                        AppGlyph.chevronLeft,
                                        _section > 0
                                            ? s.readerPreviousPart
                                            : s.novelReaderPageChild4,
                                        _section > 0
                                            ? () => _jump(
                                                _sections[_section - 1].first,
                                              )
                                            : widget
                                                      .document
                                                      .previous
                                                      ?.viewable ==
                                                  true
                                            ? () => _openNovel(
                                                widget.document.previous!.id,
                                              )
                                            : null,
                                        tooltip: s.novelReaderPageTooltip2,
                                      ),
                                      Expanded(
                                        child: TextButton(
                                          key: const ValueKey(
                                            'reader-progress',
                                          ),
                                          onPressed: _progress,
                                          style: TextButton.styleFrom(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 2,
                                              vertical: 8,
                                            ),
                                          ),
                                          child: Column(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              Text(
                                                '${_section + 1} / ${_sections.length}',
                                                key: const ValueKey(
                                                  'reader-page-label',
                                                ),
                                                maxLines: 1,
                                                softWrap: false,
                                                overflow: TextOverflow.ellipsis,
                                                style:
                                                    readerText(
                                                      context,
                                                      11,
                                                      secondary: true,
                                                    ).copyWith(
                                                      fontFamily: 'Inter',
                                                      fontWeight:
                                                          FontWeight.w500,
                                                      height: 13 / 11,
                                                    ),
                                              ),
                                              const SizedBox(height: 1),
                                              Text(
                                                '${(_fraction * 100).round()}%',
                                                key: const ValueKey(
                                                  'reader-percent-label',
                                                ),
                                                maxLines: 1,
                                                softWrap: false,
                                                overflow: TextOverflow.ellipsis,
                                                style:
                                                    readerText(
                                                      context,
                                                      9,
                                                      secondary: true,
                                                    ).copyWith(
                                                      fontFamily: 'Inter',
                                                      height: 11 / 9,
                                                    ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                      _tool(
                                        context,
                                        'reader-next',
                                        AppGlyph.chevronRight,
                                        _section + 1 < _sections.length
                                            ? s.readerNextPart
                                            : s.novelReaderPageChild5,
                                        _section + 1 < _sections.length
                                            ? () => _jump(
                                                _sections[_section + 1].first,
                                              )
                                            : widget.document.next?.viewable ==
                                                  true
                                            ? () => _openNovel(
                                                widget.document.next!.id,
                                              )
                                            : null,
                                        tooltip: s.novelReaderPageTooltip3,
                                      ),
                                      _tool(
                                        context,
                                        'reader-bottom-settings',
                                        AppGlyph.type,
                                        s.readerSettings,
                                        _settings,
                                        alignment: const AlignmentDirectional(
                                          .6,
                                          0,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                        ],
                      ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _tool(
    BuildContext c,
    String key,
    AppGlyph icon,
    String label,
    VoidCallback? action, {
    String? tooltip,
    AlignmentGeometry alignment = Alignment.center,
  }) => Expanded(
    child: Tooltip(
      message: tooltip ?? label,
      child: TextButton(
        key: ValueKey(key),
        onPressed: action,
        style: TextButton.styleFrom(
          alignment: alignment,
          padding: const EdgeInsets.symmetric(horizontal: 2),
          minimumSize: const Size(48, 48),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon == AppGlyph.listCheck)
              Icon(
                Icons.format_list_bulleted_rounded,
                size: 18,
                color: Theme.of(c).colorScheme.onSurfaceVariant,
              )
            else
              AppGlyphIcon(
                icon,
                size: 18,
                color: action == null
                    ? Theme.of(c).disabledColor
                    : Theme.of(c).colorScheme.onSurfaceVariant,
              ),
            const SizedBox(height: 2),
            Text(
              label,
              style: readerText(c, 9, secondary: true).copyWith(
                height: 13 / 9,
                color: action == null ? Theme.of(c).disabledColor : null,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    ),
  );
}

class _ReadingSection extends StatefulWidget {
  const _ReadingSection({
    required this.document,
    required this.indices,
    required this.initialAnchor,
    required this.fontSize,
    required this.lineHeight,
    required this.title,
    required this.meta,
    this.trailing,
    required this.ink,
    required this.onAnchor,
    required this.onJump,
    required this.onToggle,
    super.key,
  });
  final NovelDocument document;
  final List<int> indices;
  final int initialAnchor;
  final double fontSize, lineHeight;
  final String title, meta;
  final Widget? trailing;
  final Color ink;
  final ValueChanged<int> onAnchor, onJump;
  final VoidCallback onToggle;
  @override
  State<_ReadingSection> createState() => _ReadingSectionState();
}

class _ReadingSectionState extends State<_ReadingSection> {
  final _scroll = ScrollController();
  final _viewport = GlobalKey();
  late final Map<int, GlobalKey> _keys;
  @override
  void initState() {
    super.initState();
    _keys = {for (final i in widget.indices) i: GlobalKey()};
    _scroll.addListener(_visible);
    WidgetsBinding.instance.addPostFrameCallback((_) => _restore());
  }

  @override
  void didUpdateWidget(covariant _ReadingSection old) {
    super.didUpdateWidget(old);
    if (old.initialAnchor != widget.initialAnchor) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _restore());
    }
  }

  bool _restoring = false;
  void _restore() {
    if (!mounted) return;
    final target = _keys[widget.initialAnchor]?.currentContext;
    final render = target?.findRenderObject();
    if (render != null && _scroll.hasClients) {
      _restoring = true;
      if (widget.initialAnchor == widget.indices.first) {
        _scroll.jumpTo(0);
      } else {
        _scroll.position.ensureVisible(render, duration: Duration.zero);
      }
      _restoring = false;
    }
  }

  void _visible() {
    if (_restoring) return;
    final viewport = _viewport.currentContext?.findRenderObject();
    if (viewport is! RenderBox || !viewport.hasSize) return;
    final top = viewport.localToGlobal(Offset.zero).dy;
    for (final entry in _keys.entries) {
      final box = entry.value.currentContext?.findRenderObject();
      if (box is RenderBox &&
          box.hasSize &&
          box.localToGlobal(Offset(0, box.size.height)).dy > top + 8) {
        widget.onAnchor(entry.key);
        break;
      }
    }
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _open(Uri uri) async {
    final approved = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(context.l10n.novelReaderPageTitle5),
        content: Text(uri.host),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(context.l10n.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(context.l10n.downloadsPageChild10),
          ),
        ],
      ),
    );
    if (approved != true || !mounted) return;
    var opened = false;
    try {
      opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {
      /* Render a retryable UI failure. */
    }
    if (mounted && !opened) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.l10n.novelReaderPageContent)),
      );
    }
  }

  @override
  Widget build(BuildContext context) => GestureDetector(
    key: ValueKey('reader-toggle-${widget.indices.first}'),
    behavior: HitTestBehavior.translucent,
    onTap: widget.onToggle,
    child: Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 760),
        child: SingleChildScrollView(
          key: _viewport,
          controller: _scroll,
          padding: const EdgeInsets.fromLTRB(24, 20, 24, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final index in widget.indices)
                Padding(
                  key: _keys[index],
                  padding: EdgeInsets.only(
                    bottom:
                        widget.document.blocks[index].text.trim().isEmpty ||
                            index == widget.indices.last &&
                                widget.trailing != null
                        ? 0
                        : 14,
                  ),
                  child: index == 0
                      ? Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(
                              context.l10n.readerSourceLabel(1),
                              key: const ValueKey('reader-source-label'),
                              style: readerText(context, 10).copyWith(
                                color: Theme.of(context).colorScheme.primary,
                              ),
                            ),
                            const SizedBox(height: 14),
                            Text(
                              widget.document.blocks[index].kind ==
                                          NovelBlockKind.heading &&
                                      widget
                                          .document
                                          .blocks[index]
                                          .text
                                          .isNotEmpty
                                  ? widget.document.blocks[index].text
                                  : widget.title,
                              key: const ValueKey('reader-title'),
                              style: readerText(
                                context,
                                24,
                                weight: FontWeight.w700,
                              ).copyWith(height: 35 / 24),
                            ),
                            const SizedBox(height: 14),
                            if (widget.meta.isNotEmpty)
                              Text(
                                widget.meta,
                                key: const ValueKey('reader-meta'),
                                style: readerText(
                                  context,
                                  9,
                                  secondary: true,
                                ).copyWith(height: 13 / 9),
                              ),
                            const SizedBox(height: 14),
                            Align(
                              alignment: Alignment.centerLeft,
                              child: Container(
                                key: const ValueKey('reader-title-divider'),
                                width: 36,
                                height: 2,
                                color: AppActionColors.of(context).fill,
                              ),
                            ),
                            if (widget.document.blocks[index].kind !=
                                NovelBlockKind.heading) ...[
                              const SizedBox(height: 14),
                              _block(widget.document.blocks[index]),
                            ],
                          ],
                        )
                      : index > 0 &&
                            widget.document.blocks[index - 1].kind ==
                                NovelBlockKind.heading &&
                            widget.document.blocks[index].kind ==
                                NovelBlockKind.text &&
                            const [
                              '\n',
                              '\r\n',
                            ].contains(widget.document.blocks[index].text)
                      ? const SizedBox.shrink()
                      : _block(widget.document.blocks[index]),
                ),
              if (widget.document.length == 0)
                Text(context.l10n.novelReaderPageChildren5),
              ?widget.trailing,
            ],
          ),
        ),
      ),
    ),
  );
  Widget _block(NovelBlock block) => switch (block.kind) {
    NovelBlockKind.text =>
      block.text.trim().isEmpty
          ? const SizedBox(height: 4)
          : Text(
              block.text.trimRight(),
              key: ValueKey('reader-source-${block.offset}'),
              style: readerText(
                context,
                widget.fontSize,
              ).copyWith(height: widget.lineHeight, color: widget.ink),
            ),
    NovelBlockKind.heading => Text(
      block.text.isEmpty ? context.l10n.novelReaderPageTitle3 : block.text,
      style: TextStyle(
        fontSize: widget.fontSize + 5,
        fontWeight: FontWeight.w600,
        height: 1.6,
        color: widget.ink,
      ),
    ),
    NovelBlockKind.ruby => Text(
      block.text,
      style: TextStyle(
        fontSize: widget.fontSize,
        height: widget.lineHeight,
        color: widget.ink,
      ),
    ),
    NovelBlockKind.pageBreak => const Divider(),
    NovelBlockKind.link => TextButton(
      onPressed: () => _open(block.uri!),
      child: Text(block.text),
    ),
    NovelBlockKind.artwork => _NovelIllustration(block: block),
    NovelBlockKind.missingImage => Text(
      block.text,
      style: TextStyle(color: widget.ink),
    ),
    NovelBlockKind.jump => TextButton(
      onPressed: () => _jumpPage(block.targetPage),
      child: Text(block.text),
    ),
  };
  void _jumpPage(int? page) {
    final starts = [
      0,
      for (var i = 0; i < widget.document.blocks.length; i++)
        if (widget.document.blocks[i].kind == NovelBlockKind.pageBreak) i,
    ];
    if (page == null || page < 1 || page > starts.length) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.l10n.novelReaderPageContent2)),
      );
      return;
    }
    widget.onJump(starts[page - 1]);
  }
}

class _NovelIllustration extends ConsumerWidget {
  const _NovelIllustration({required this.block});
  final NovelBlock block;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final id = block.targetId!;
    final provider = artworkProvider(id);
    return ref
        .watch(provider)
        .when(
          loading: () => const SizedBox(
            height: 200,
            child: Center(child: CircularProgressIndicator()),
          ),
          error: (error, _) => Column(
            children: [
              Text(context.l10n.novelReaderPageChildren6),
              TextButton(
                onPressed: () => ref.invalidate(provider),
                child: Text(context.l10n.novelReaderPageChild9),
              ),
            ],
          ),
          data: (detail) {
            final index = (block.targetPage ?? 1) - 1;
            final page = detail.pages
                .where((page) => page.index == index)
                .firstOrNull;
            if (page == null) return Text(context.l10n.novelReaderPageData);
            return Column(
              children: [
                SizedBox(
                  height: 260,
                  child: ArtworkImage(
                    artwork: detail.artwork,
                    page: page,
                    usage: ArtworkImageUsage.detail,
                    fit: BoxFit.contain,
                  ),
                ),
                TextButton(
                  onPressed: () => context.push('/artworks/$id'),
                  child: Text(context.l10n.novelReaderPageChild10),
                ),
              ],
            );
          },
        );
  }
}

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../../shared/widgets/app_glyph.dart';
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
            body: NovelError(
              error,
              () => ref.invalidate(novelDetailProvider(id)),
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
            : NovelError(
                reading.failure,
                () => ref.invalidate(novelReadingProvider),
              ),
      );
    }
    return ref
        .watch(novelDocumentProvider(novel.id))
        .when(
          loading: () => Scaffold(
            appBar: AppBar(title: Text(novel.title)),
            body: const Center(child: CircularProgressIndicator()),
          ),
          error: (error, _) => Theme(
            data: novelReaderTheme(context, reading.library!.preferences.theme),
            child: Scaffold(
              appBar: AppBar(
                toolbarHeight: 52,
                title: Text(novel.title),
                leading: IconButton(
                  key: const ValueKey('reader-error-back'),
                  tooltip: s.back,
                  onPressed: () =>
                      context.pushReplacement('/novels/${novel.id}'),
                  icon: Icon(
                    Icons.chevron_left,
                    color:
                        reading.library!.preferences.theme == NovelTheme.night
                        ? const Color(0xffe7e9ed)
                        : const Color(0xff17181a),
                  ),
                ),
              ),
              body: SafeArea(
                child: ReaderStatus(
                  key: const ValueKey('reader-body-error'),
                  title: s.readerBodyFailed,
                  message: s.readerBodyFailureHint(novel.title),
                  icon: AppGlyph.fileText,
                  note: novelFailureLabel(error),
                  actions: [
                    FilledButton(
                      key: const ValueKey('reader-body-retry'),
                      onPressed: () =>
                          ref.invalidate(novelDocumentProvider(novel.id)),
                      child: Text(s.readerReload),
                    ),
                    TextButton(
                      onPressed: () =>
                          context.pushReplacement('/novels/${novel.id}'),
                      child: Text(s.readerBackDetail),
                    ),
                  ],
                ),
              ),
            ),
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
  bool _controls = true,
      _completed = false,
      _changed = false,
      _latest = false,
      _leaving = false;
  (Size, TextScaler)? _layout;
  bool get _valid =>
      mounted &&
      ref.read(novelReaderScopeProvider) == _scope &&
      ref.read(novelGateProvider(widget.novel)) == null;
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
    if (!_valid) return;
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
    barrierColor: const Color(0x5217181a),
    builder: (context) => NovelReaderScopeGuard(
      scope: _scope,
      novel: widget.novel,
      child: Theme(
        data: novelReaderTheme(
          context,
          ref.read(novelReadingProvider).library?.preferences.theme ??
              NovelTheme.paper,
        ),
        child: child,
      ),
    ),
  );
  Future<void> _toc() async {
    final target = await _sheet<Object>(
      ReaderDirectorySheet(
        novel: widget.novel,
        document: widget.document,
        anchor: _anchor,
      ),
    );
    if (!_valid) return;
    if (target is int) _jump(target);
    if (target is String) await _openNovel(target);
  }

  Future<void> _settings() async {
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
    final block = await _sheet<int>(
      ReaderProgressSheet(document: widget.document, anchor: _anchor),
    );
    if (_valid && block != null) _jump(block);
  }

  Future<void> _openNovel(String id) async {
    if (!_valid || _leaving) return;
    _leaving = true;
    await _save();
    if (mounted && _valid) {
      context.pushReplacement('/novels/${Uri.encodeComponent(id)}/read');
    }
  }

  Future<void> _back() async {
    if (!_valid || _leaving) return;
    _leaving = true;
    await _save();
    if (mounted && _valid) {
      if (context.canPop()) {
        context.pop();
      } else {
        context.go('/novels/${widget.novel.id}');
      }
    }
  }

  Future<void> _bookmark() async {
    if (!_valid) return;
    final provider = novelActionProvider((
      kind: NovelActionKind.bookmark,
      id: widget.novel.id,
    ));
    final controller = ref.read(provider.notifier);
    if (!await controller.verify() || !_valid) return;
    await _sheet<void>(NovelBookmarkSheet(novel: widget.novel));
  }

  void _toggle() {
    if (_valid) {
      setState(() {
        _targetAnchor = _anchor;
        _controls = !_controls;
      });
    }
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
    final latest =
        next == null &&
        series?.asData?.value.series.latestNovelId == widget.novel.id;
    return Padding(
      key: const ValueKey('reader-end'),
      padding: const EdgeInsets.only(top: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            _completed ? s.readerCompleted : s.readerEnd,
            style: readerText(context, 18, weight: FontWeight.w600),
          ),
          const SizedBox(height: 16),
          if (next != null)
            AppSurface.frosted(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      next.title,
                      style: readerText(context, 13, weight: FontWeight.w600),
                    ),
                    const SizedBox(height: 16),
                    FilledButton(
                      key: const ValueKey('reader-next-novel'),
                      onPressed: next.viewable
                          ? () => _openNovel(next.id)
                          : null,
                      child: Text(
                        next.viewable ? s.readerNext : s.novelReaderPageChild6,
                      ),
                    ),
                  ],
                ),
              ),
            )
          else
            Text(
              s.readerNoNext,
              style: readerText(context, 12, secondary: true),
            ),
          const SizedBox(height: 12),
          if (!_completed || latest)
            FilledButton(
              key: const ValueKey('reader-complete'),
              onPressed: () async {
                if (!_valid) return;
                setState(() => _completed = true);
                await _save();
                if (_valid && latest) setState(() => _latest = true);
              },
              child: Text(_completed ? s.readerLatest : s.readerComplete),
            ),
          TextButton(onPressed: _toc, child: Text(s.readerDirectory)),
          if (series?.hasError == true)
            TextButton(
              onPressed: () => ref.invalidate(novelSeriesProvider(seriesId!)),
              child: Text(s.readerLatestCheck),
            ),
          if (series != null && !latest && !series.isLoading && series.hasValue)
            Text(
              s.readerUnknownLatest,
              style: readerText(context, 11, secondary: true),
            ),
          Text(
            reading.progressFailures.containsKey(widget.novel.id)
                ? s.readerProgressUnsaved
                : reading.unsavedIds.contains(widget.novel.id)
                ? s.readerSaving
                : s.readerSaved,
            style: readerText(context, 10, secondary: true),
          ),
        ],
      ),
    );
  }

  Widget _latestBody(BuildContext context) {
    final s = context.l10n, id = widget.novel.seriesId!;
    final provider = novelActionProvider((kind: NovelActionKind.watch, id: id));
    final state = ref.watch(provider), action = ref.read(provider.notifier);
    final info = ref.watch(novelSeriesProvider(id)).asData?.value.series;
    final watched = state.value ?? info?.watching;
    return ReaderStatus(
      key: const ValueKey('reader-latest'),
      title: s.readerLatest,
      message: s.readerLatestHint(widget.novel.title),
      icon: AppGlyph.book,
      note: s.readerWatchSeparate,
      actions: [
        FilledButton(
          key: const ValueKey('reader-watch'),
          onPressed: state.busy || state.uncertain || watched == true
              ? null
              : () async {
                  if (_valid) await action.set(true);
                },
          child: Text(
            watched == true ? s.readerWatched : s.novelSeriesPageChild,
          ),
        ),
        if (state.failure != null) Text(novelFailureLabel(state.failure)),
        if (state.uncertain)
          TextButton(
            key: const ValueKey('reader-watch-verify'),
            onPressed: state.busy ? null : action.verify,
            child: Text(s.novelSeriesPageChild3),
          ),
        TextButton(
          onPressed: () => context.push('/novel-series/$id'),
          child: Text(s.readerBackSeries),
        ),
        TextButton(
          onPressed: () => setState(() => _latest = false),
          child: Text(s.readerReturn),
        ),
        if (ref
            .watch(novelReadingProvider)
            .unsavedIds
            .contains(widget.novel.id))
          TextButton(onPressed: _save, child: Text(s.readerProgressRetry)),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final reading = ref.watch(novelReadingProvider),
        p = reading.library?.preferences;
    if (p == null || widget.document.blocks.isEmpty) {
      return const SizedBox.shrink();
    }
    final bookmark = ref.watch(
      novelActionProvider((
        kind: NovelActionKind.bookmark,
        id: widget.novel.id,
      )),
    );
    return Theme(
      data: novelReaderTheme(context, p.theme),
      child: Builder(
        builder: (context) {
          final s = context.l10n, c = Theme.of(context).colorScheme;
          return PopScope(
            onPopInvokedWithResult: (didPop, result) {
              if (didPop && !_leaving) unawaited(_save());
            },
            child: Scaffold(
              appBar: _controls || _latest
                  ? AppBar(
                      key: const ValueKey('reader-header'),
                      toolbarHeight: 52,
                      titleSpacing: 0,
                      leadingWidth: 48,
                      leading: IconButton(
                        tooltip: s.back,
                        onPressed: _back,
                        icon: AppGlyphIcon(
                          AppGlyph.chevronLeft,
                          size: 22,
                          color: c.onSurface,
                        ),
                      ),
                      title: Text(
                        widget.novel.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: readerText(
                          context,
                          11,
                          secondary: true,
                          weight: FontWeight.w500,
                        ),
                      ),
                      actions: !_latest
                          ? [
                              IconButton(
                                key: const ValueKey('reader-toc'),
                                tooltip: s.novelReaderPageTooltip,
                                onPressed: _toc,
                                icon: AppGlyphIcon(
                                  AppGlyph.listCheck,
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
                                icon: Icon(
                                  (bookmark.value ??
                                              widget.novel.isBookmarked) ==
                                          true
                                      ? Icons.favorite
                                      : Icons.favorite_border,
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
                              onPressed: _save,
                              child: Text(s.readerProgressRetry),
                            ),
                          if (reading.preferencesFailure != null)
                            TextButton(
                              key: const ValueKey('reader-preferences-retry'),
                              onPressed: ref
                                  .read(novelReadingProvider.notifier)
                                  .retryPreferences,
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
                                    if (_section == value || !_valid) return;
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
                                              _valid) {
                                            setState(() => _anchor = block);
                                            unawaited(_save());
                                          }
                                        },
                                        onJump: _jump,
                                        onToggle: _toggle,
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
                                        onTap: _toggle,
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
                                  color: c.primary,
                                  backgroundColor: p.theme == NovelTheme.night
                                      ? const Color(0xff202329)
                                      : const Color(0xffedf0f5),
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
                                          child: Column(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              Text(
                                                '${_section + 1} / ${_sections.length}',
                                                style: readerText(
                                                  context,
                                                  11,
                                                  secondary: true,
                                                ),
                                              ),
                                              Text(
                                                '${(_fraction * 100).round()}%',
                                                style: readerText(
                                                  context,
                                                  9,
                                                  secondary: true,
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
  }) => Expanded(
    child: Tooltip(
      message: tooltip ?? label,
      child: TextButton(
        key: ValueKey(key),
        onPressed: action,
        style: TextButton.styleFrom(
          padding: const EdgeInsets.symmetric(horizontal: 2),
          minimumSize: const Size(48, 48),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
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
              style: readerText(c, 9, secondary: true),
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
  Widget build(BuildContext context) => Align(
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
                  bottom: widget.document.blocks[index].text.trim().isEmpty
                      ? 0
                      : 14,
                ),
                child: index == 0
                    ? Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            context.l10n.readerSourceLabel(1),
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
                            ),
                          ),
                          const SizedBox(height: 14),
                          if (widget.meta.isNotEmpty)
                            Text(
                              widget.meta,
                              style: readerText(context, 9, secondary: true),
                            ),
                          const SizedBox(height: 14),
                          Align(
                            alignment: Alignment.centerLeft,
                            child: Container(
                              width: 36,
                              height: 2,
                              color: Theme.of(context).colorScheme.primary,
                            ),
                          ),
                          if (widget.document.blocks[index].kind !=
                              NovelBlockKind.heading) ...[
                            const SizedBox(height: 14),
                            _block(widget.document.blocks[index]),
                          ],
                        ],
                      )
                    : _block(widget.document.blocks[index]),
              ),
            if (widget.document.length == 0)
              Text(context.l10n.novelReaderPageChildren5),
            ?widget.trailing,
          ],
        ),
      ),
    ),
  );
  Widget _block(NovelBlock block) => switch (block.kind) {
    NovelBlockKind.text => GestureDetector(
      onTap: widget.onToggle,
      child: block.text.trim().isEmpty
          ? const SizedBox(height: 4)
          : Text(
              block.text.trimRight(),
              style: TextStyle(
                fontSize: widget.fontSize,
                height: widget.lineHeight,
                color: widget.ink,
              ),
            ),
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

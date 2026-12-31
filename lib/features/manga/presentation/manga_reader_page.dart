import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:photo_view/photo_view_gallery.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../../shared/theme/app_press.dart';
import '../../../app/theme/app_theme.dart';
import '../application/manga_reader_scope.dart';
import 'manga_reader_components.dart';
import 'manga_control_icon.dart';
import '../../artworks/presentation/widgets/artwork_bookmark_control.dart';
import '../../artworks/application/artwork_providers.dart';
import '../../artworks/domain/artwork_detail.dart';
import '../../artworks/domain/image_size.dart';
import '../domain/manga_repository.dart';
import 'manga_chapter_sheets.dart';
import '../../content_control/application/content_control_providers.dart';
import '../../content_control/presentation/artwork_content_guard.dart';
import '../application/manga_reading_providers.dart';
import '../domain/manga_reading.dart';
import '../../../shared/widgets/app_glyph.dart';
import '../../../shared/widgets/page_header.dart';
import '../../../shared/widgets/reading_recovery.dart';

import '../../translation/presentation/translation_settings_page.dart';
import '../application/manga_translation_controller.dart';
import '../domain/manga_translation.dart';
import 'manga_translation_sheets.dart';
import '../application/manga_typesetting_controller.dart';
import '../domain/manga_typesetting.dart';
import 'manga_text_layout.dart';
import 'manga_text_sheets.dart';
import '../../../shared/widgets/app_modal.dart';
import '../../../shared/widgets/reader_progress_track.dart';

final mangaSystemUiProvider = Provider<Future<void> Function(bool)>(
  (ref) =>
      (immersive) => SystemChrome.setEnabledSystemUIMode(
        immersive ? SystemUiMode.immersiveSticky : SystemUiMode.edgeToEdge,
      ),
);

class MangaReaderPage extends ConsumerWidget {
  const MangaReaderPage({required this.artworkId, this.initialPage, super.key});
  final String artworkId;
  final int? initialPage;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scope = ref.watch(mangaReaderScopeProvider);
    final typesetter = ref.watch(mangaTypesetterProvider);
    final detail = ref.watch(artworkProvider(artworkId));
    return detail.when(
      loading: () => _status(context, const CircularProgressIndicator()),
      error: (error, _) => _status(
        context,
        ReadingRecovery(
          error: error,
          title: context.l10n.artworkLoadFailed,
          onRetry: () {
            if (context.mounted &&
                ModalRoute.of(context)?.isCurrent == true &&
                identical(ref.read(artworkProvider(artworkId)), detail)) {
              ref.invalidate(artworkProvider(artworkId));
            }
          },
        ),
      ),
      data: (detail) {
        if (ref.watch(artworkContentGateProvider(detail.artwork)) != null) {
          return _status(
            context,
            ArtworkContentGuard(
              artwork: detail.artwork,
              child: const SizedBox.shrink(),
            ),
          );
        }
        final reading = ref.watch(mangaReadingProvider);
        if (reading.isLoading) {
          return _status(context, const CircularProgressIndicator());
        }
        if (reading.library == null) {
          return _status(
            context,
            PageMessage(
              title: context.l10n.mangaSeriesLibraryFailed,
              glyph: AppGlyph.book,
              action: TextButton(
                onPressed: () {
                  if (context.mounted &&
                      ModalRoute.of(context)?.isCurrent == true &&
                      identical(ref.read(mangaReadingProvider), reading)) {
                    ref.invalidate(mangaReadingProvider);
                  }
                },
                child: Text(context.l10n.reload),
              ),
            ),
          );
        }
        MangaPages pages;
        try {
          pages = MangaPages(detail);
        } catch (_) {
          return _status(
            context,
            PageMessage(title: context.l10n.mangaReaderPageData),
          );
        }
        final start =
            initialPage ??
            pages.restoreIndex(
              reading.library!.preferences.rememberPosition
                  ? reading.library!.forArtwork(artworkId)?.pageIndex ?? 0
                  : 0,
            );
        if (!pages.contains(start)) {
          return _status(
            context,
            PageMessage(title: context.l10n.mangaReaderPageData2),
          );
        }
        return _MangaReader(
          key: ValueKey((artworkId, scope, detail, initialPage, typesetter)),
          typesetter: typesetter,
          scope: scope,
          detail: detail,
          pages: pages,
          initialPage: start,
          initialPreferences:
              reading.library?.preferences ?? const MangaReadingPreferences(),
        );
      },
    );
  }

  Widget _status(BuildContext context, Widget child) => Theme(
    data: AppTheme.dark.copyWith(
      scaffoldBackgroundColor: const Color(0xff0b0c0e),
      extensions: [
        ...AppTheme.dark.extensions.values.where((e) => e is! AppActionColors),
        AppActionColors.of(context),
      ],
    ),
    child: Scaffold(
      appBar: AppBar(
        backgroundColor: const Color(0xff0b0c0e),
        foregroundColor: Colors.white,
        leadingWidth: 48,
        titleSpacing: 0,
        title: Text(context.l10n.mangaReaderPageTitle),
        leading: IconButton(
          tooltip: context.l10n.back,
          onPressed: () => _leave(context, artworkId),
          icon: const AppGlyphIcon(
            AppGlyph.chevronLeft,
            size: 22,
            color: Colors.white,
          ),
        ),
      ),
      body: SafeArea(top: false, child: Center(child: child)),
    ),
  );
}

class _MangaReader extends ConsumerStatefulWidget {
  const _MangaReader({
    required this.scope,
    required this.detail,
    required this.pages,
    required this.initialPage,
    required this.initialPreferences,
    required this.typesetter,
    super.key,
  });
  final MangaReaderScope scope;
  final ArtworkDetail detail;
  final MangaPages pages;
  final int initialPage;
  final MangaReadingPreferences initialPreferences;
  final MangaTypesetter typesetter;
  @override
  ConsumerState<_MangaReader> createState() => _MangaReaderState();
}

class _MangaReaderState extends ConsumerState<_MangaReader>
    with WidgetsBindingObserver {
  late int _page;
  late MangaReadingPreferences _preferences;
  bool _controls = false;
  bool _sheetOpen = false;
  int _interactionRevision = 0;
  ProviderSubscription<AsyncValue<ArtworkDetail>>? _chapterRequest;
  double _scrollFraction = 0;
  final _readyPages = <int>{};
  final _translationDraft = MangaTranslationDraft();
  late final MangaTranslationController _translation;
  late final MangaTypesettingController _typography;
  final _imageSizes = <int, Size>{};
  Object? _imageGeometry;
  MangaTranslationRequest? _displayRequest;
  bool _showTranslated = false;
  String? _layoutMessage;
  String? _selectedRegion;
  int? _selectedRegionPage;
  late final Future<void> Function(bool) _systemUi;
  bool get _valid =>
      mounted &&
      identical(ref.read(mangaTypesetterProvider), widget.typesetter) &&
      ref.read(mangaReaderScopeProvider) == widget.scope &&
      ref.read(artworkContentGateProvider(widget.detail.artwork)) == null;
  bool get _foreground =>
      _valid && !_sheetOpen && ModalRoute.of(context)?.isCurrent == true;
  bool _canInteract(int revision) =>
      _foreground && revision == _interactionRevision;
  void _chrome() {
    if (!_valid || ModalRoute.of(context)?.isCurrent != true) return;
    unawaited(_systemUi(!_controls && !_sheetOpen).catchError((Object _) {}));
  }

  void _toggle() {
    if (_foreground) {
      setState(() {
        _controls = !_controls;
        _interactionRevision++;
      });
      _chrome();
    }
  }

  int _layoutVersion = 0;
  Size? _viewportSize;
  bool _completed = false;
  bool _settingsBusy = false;
  Timer? _saveTimer;

  @override
  void didChangeMetrics() {
    _interactionRevision++;
  }

  @override
  void initState() {
    super.initState();
    _systemUi = ref.read(mangaSystemUiProvider);
    _page = widget.initialPage;
    _preferences = widget.initialPreferences;
    _translation = MangaTranslationController(
      engine: ref.read(mangaTranslationEngineProvider),
      timeout: ref.read(mangaTranslationPageTimeoutProvider),
      isCurrent: () => _valid,
    )..addListener(_translationChanged);
    _typography = MangaTypesettingController(
      isCurrent: (target) =>
          _valid &&
          identical(_translation.resultFor(target.result.page), target.result),
    )..addListener(_layoutChanged);
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _save();
        _chrome();
      }
    });
  }

  @override
  void dispose() {
    _typography.removeListener(_layoutChanged);
    _typography.dispose();
    _translation.removeListener(_translationChanged);
    _translation.dispose();
    WidgetsBinding.instance.removeObserver(this);
    _chapterRequest?.close();
    _saveTimer?.cancel();
    unawaited(_systemUi(false).catchError((Object _) {}));
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) {
      _translation.cancel();
      _save();
    } else {
      _chrome();
    }
  }

  void _save() {
    unawaited(_saveAndWait());
  }

  Future<bool> _saveAndWait() {
    _saveTimer?.cancel();
    if (!_valid || !_preferences.rememberPosition) {
      return Future.value(_valid);
    }
    return ref
        .read(mangaReadingProvider.notifier)
        .record(
          MangaReadingProgress(
            artwork: widget.detail.artwork,
            pageIndex: _page,
            pageCount: widget.pages.totalKnown ? widget.pages.length : null,
            completed: _completed,
            updatedAt: DateTime.now().toUtc(),
          ),
          isCurrent: () => _valid,
        );
  }

  void _changed(int page) {
    if (!_foreground || !widget.pages.contains(page) || _page == page) return;
    setState(() {
      _page = page;
      _completed = false;
      if (_preferences.mode != MangaReadingMode.continuous) _scrollFraction = 0;
      _interactionRevision++;
    });
    _saveTimer?.cancel();
    _saveTimer = Timer(const Duration(milliseconds: 250), _save);
  }

  void _jump(int page) {
    if (!_foreground || !widget.pages.contains(page) || page == _page) return;
    setState(() {
      _page = page;
      _completed = false;
      _scrollFraction = 0;
      _layoutVersion++;
      _interactionRevision++;
    });
    _save();
  }

  Future<bool> _setPreferences(MangaReadingPreferences preferences) async {
    if (_settingsBusy || !_valid) return false;
    setState(() => _settingsBusy = true);
    final saved = await ref
        .read(mangaReadingProvider.notifier)
        .savePreferences(preferences, isCurrent: () => _valid);
    if (!_valid) return false;
    setState(() {
      _settingsBusy = false;
      if (saved) {
        final layoutChanged =
            _preferences.mode != preferences.mode ||
            _preferences.doublePage != preferences.doublePage ||
            _preferences.imageFit != preferences.imageFit;
        _preferences = preferences;
        if (layoutChanged) _layoutVersion++;
        if (!preferences.rememberPosition) _saveTimer?.cancel();
      }
    });
    return saved;
  }

  Future<T?> _sheet<T>(WidgetBuilder builder) async {
    if (!_foreground) return null;
    setState(() {
      _sheetOpen = true;
      _interactionRevision++;
    });
    unawaited(_systemUi(false).catchError((Object _) {}));
    final result = await showAppBottomSheet<T>(
      context: context,
      showDragHandle: false,
      barrierColor: context.mangaDark ? const Color(0x8f05070b) : null,
      backgroundColor: Colors.transparent,
      builder: (context) => MangaReaderScopeGuard(
        scope: widget.scope,
        detail: widget.detail,
        child: Consumer(
          builder: (context, sheetRef, _) {
            if (!identical(
              sheetRef.watch(mangaTypesetterProvider),
              widget.typesetter,
            )) {
              final route = ModalRoute.of(context), nav = Navigator.of(context);
              WidgetsBinding.instance.addPostFrameCallback((_) {
                if (context.mounted && route?.isActive == true) {
                  nav.removeRoute(route!);
                }
              });
              return const SizedBox.shrink();
            }
            return builder(context);
          },
        ),
      ),
    );
    if (!_valid) return null;
    setState(() {
      _sheetOpen = false;
      _interactionRevision++;
    });
    _chrome();
    return _foreground ? result : null;
  }

  Future<void> _settings() async {
    await _sheet<void>(
      (context) => MangaSettingsSheet(
        initial: _preferences,
        wide: MediaQuery.sizeOf(context).width >= 600,
        onSave: _setPreferences,
        canInteract: () => _valid,
      ),
    );
  }

  Future<bool> _prepareChapter(MangaChapter chapter) async {
    if (!_valid ||
        !chapter.available ||
        ref.read(artworkContentGateProvider(chapter.artwork!)) != null) {
      return false;
    }
    try {
      _chapterRequest?.close();
      _chapterRequest = ref.listenManual(
        artworkProvider(chapter.id),
        (_, _) {},
      );
      if (ref.read(artworkProvider(chapter.id)).hasError) {
        ref.invalidate(artworkProvider(chapter.id));
      }
      final detail = await ref.read(artworkProvider(chapter.id).future);
      if (!_valid ||
          ref.read(artworkContentGateProvider(detail.artwork)) != null) {
        return false;
      }
      final pages = MangaPages(detail);
      if (pages.pages.isEmpty) return false;
      return await _saveAndWait() && _valid;
    } catch (_) {
      _chapterRequest?.close();
      _chapterRequest = null;
      return false;
    }
  }

  Future<void> _chapterAction(MangaChapterAction? action) async {
    if (!_valid || action == null) {
      _chapterRequest?.close();
      _chapterRequest = null;
      return;
    }
    switch (action.kind) {
      case MangaChapterActionKind.directory:
        await _chapters();
      case MangaChapterActionKind.restart:
        _jump(0);
      case MangaChapterActionKind.chapter:
        context.pushReplacement(
          '/artworks/${Uri.encodeComponent(action.id!)}/read${action.fromBeginning ? '?page=0' : ''}',
        );
    }
  }

  Future<void> _chapters() async {
    if (widget.detail.artwork.series == null) return;
    final action = await _sheet<MangaChapterAction>(
      (_) => MangaChapterSheet(
        detail: widget.detail,
        page: _page,
        prepare: _prepareChapter,
        canInteract: () => _valid,
      ),
    );
    await _chapterAction(action);
  }

  void _translationChanged() {
    if (_valid) {
      setState(() {
        if (!identical(_displayRequest, _translation.request)) {
          _displayRequest = _translation.request;
          _showTranslated = true;
          _layoutMessage = null;
        }
      });
    }
  }

  void _layoutChanged() {
    if (_valid) setState(() {});
  }

  MangaTranslationResult? _resultFor(int index) {
    final sources = _translationSources([index]);
    return sources.isEmpty ? null : _translation.resultFor(sources.single);
  }

  MangaLayoutTarget _target(
    MangaTranslationResult result,
    MangaTranslationRegion region,
  ) => MangaLayoutTarget(
    artwork: widget.detail.artwork.id,
    from: _translation.request!.sourceLanguage,
    result: result,
    region: region,
  );

  Size _imageSize(int index) {
    if (_imageSizes[index] case final size?) return size;
    final viewport = MediaQuery.sizeOf(context);
    final meta = widget.pages.pages[index]?.size ?? widget.detail.artwork.size;
    if (meta == null) return Size.zero;
    final paired =
        _preferences.doublePage &&
        viewport.width >= 600 &&
        _preferences.mode != MangaReadingMode.continuous;
    final width = paired ? (viewport.width - 2) / 2 : viewport.width;
    return _preferences.mode == MangaReadingMode.continuous ||
            _preferences.imageFit == MangaImageFit.width
        ? Size(width, width / meta.aspectRatio)
        : applyBoxFit(
            BoxFit.contain,
            Size(meta.width.toDouble(), meta.height.toDouble()),
            Size(width, viewport.height),
          ).destination;
  }

  MangaLayoutFallback? _fallback(
    MangaTranslationResult result,
    MangaTranslationRegion r, [
    MangaLayoutOptions? options,
  ]) {
    final rect = mangaRegionRect(r, _imageSize(result.page.index));
    if (result.regions.any(
      (other) =>
          other.id != r.id &&
          mangaRegionRect(other, _imageSize(result.page.index)).overlaps(rect),
    )) {
      return MangaLayoutFallback.overlap;
    }
    return widget.typesetter
        .plan(
          r,
          result.target,
          rect.size,
          options ?? _typography.options(_target(result, r)),
          minimumFontSize: MediaQuery.textScalerOf(context).scale(12),
        )
        .fallback;
  }

  Future<void> _textFlow({
    String? regionId,
    int? page,
    bool layout = false,
  }) async {
    if (!_valid || _sheetOpen) return;
    final index = page ?? _page;
    var selected = regionId;
    var showLayout = layout;
    while (_valid) {
      final result = _resultFor(index);
      if (result == null || result.regions.isEmpty) return;
      if (selected != null && !result.regions.any((r) => r.id == selected)) {
        return;
      }
      bool canEdit() => _valid && identical(_resultFor(index), result);
      // Prefer a readable multi-character sample when previewing a full page.
      final region =
          result.regions.where((r) => r.id == selected).firstOrNull ??
          (showLayout
              ? result.regions
                    .where(
                      (r) =>
                          r.insideBubble &&
                          r.translated.characters.length > 2 &&
                          _fallback(result, r) == null,
                    )
                    .firstOrNull
              : null) ??
          result.regions.first;
      setState(() {
        _selectedRegion = selected;
        _selectedRegionPage = index;
      });
      final action = await _sheet<MangaTextAction>(
        (_) => showLayout
            ? MangaTypesettingSheet(
                result: result,
                region: region,
                typesetter: widget.typesetter,
                initial: _typography.options(_target(result, region)),
                local: selected != null,
                canInteract: canEdit,
              )
            : selected == null
            ? MangaRegionListSheet(result: result, canInteract: canEdit)
            : MangaRegionCompareSheet(
                controller: _translation,
                page: result.page,
                regionId: region.id,
                fallback: _fallback,
                canInteract: () =>
                    _valid &&
                    _page == index &&
                    _selectedRegionPage == index &&
                    _selectedRegion == region.id,
              ),
      );
      if (!_valid) return;
      setState(() {
        _selectedRegion = null;
        _selectedRegionPage = null;
      });
      if (action == null) {
        if (showLayout && selected != null) {
          showLayout = false;
          continue;
        }
        return;
      }
      if ((showLayout || selected == null) && !canEdit()) return;
      switch (action.kind) {
        case MangaTextActionKind.region:
          selected = action.region;
          showLayout = false;
        case MangaTextActionKind.layout:
          selected = action.region;
          showLayout = true;
        case MangaTextActionKind.applied:
          final targets = <MangaLayoutTarget>[];
          final results = action.scope == MangaLayoutScope.translatedChapter
              ? [for (var i = 0; i < widget.pages.length; i++) ?_resultFor(i)]
              : [result];
          for (final r in results) {
            for (final region in r.regions) {
              if (action.scope != MangaLayoutScope.region ||
                  region.id == action.region) {
                targets.add(_target(r, region));
              }
            }
          }
          final change = _typography.apply(
            targets,
            action.options!,
            fits: (t, o) => _fallback(t.result, t.region, o) == null,
          );
          setState(() {
            _showTranslated = true;
            _controls = true;
            _layoutMessage = context.l10n.mangaTextApplied(
              '${change.applied}',
              '${change.skipped}',
            );
          });
          return;
        case MangaTextActionKind.done:
          return;
      }
    }
  }

  List<int> get _translationVisible {
    final paired =
        _preferences.doublePage &&
        MediaQuery.sizeOf(context).width >= 600 &&
        _preferences.mode != MangaReadingMode.continuous;
    final step = paired ? 2 : 1;
    return widget.pages.spread((_page ~/ step) * step, doublePage: paired);
  }

  List<MangaTranslationPage> _translationSources(Iterable<int> indexes) => [
    for (final index in indexes)
      if ((widget.pages.pages[index]?.images.original ??
              widget.pages.pages[index]?.images.large ??
              widget.pages.pages[index]?.images.medium)
          case final uri?)
        MangaTranslationPage(index, uri),
  ];

  Future<void> _translationSettings({bool showResult = false}) async {
    var resultView =
        showResult || (_translation.request != null && !_translation.running);
    while (_valid) {
      final visible = _translationVisible;
      final current = _translationSources(visible);
      final all = _translationSources([
        ...visible,
        for (var i = 0; i < widget.pages.length; i++)
          if (!visible.contains(i)) i,
      ]);
      final ready =
          visible.every(_readyPages.contains) &&
          current.length == visible.length;
      final action = await _sheet<MangaAiAction>(
        (context) => resultView && _translation.request != null
            ? MangaTranslationResultSheet(controller: _translation)
            : MangaTranslationPanel(
                artworkId: widget.detail.artwork.id,
                position: context.l10n.mangaAiPosition(
                  widget.detail.artwork.title,
                  '${_page + 1}',
                ),
                draft: _translationDraft,
                currentPages: current,
                allPages:
                    widget.pages.totalKnown && all.length == widget.pages.length
                    ? all
                    : null,
                currentReady: ready,
                controller: _translation,
              ),
      );
      if (!mounted || !_valid || action == null) return;
      switch (action.kind) {
        case MangaAiActionKind.settings:
          await Navigator.of(context).push<void>(
            MaterialPageRoute(
              builder: (_) => MangaReaderScopeGuard(
                scope: widget.scope,
                detail: widget.detail,
                child: const TranslationSettingsPage(fromReader: true),
              ),
            ),
          );
          if (!_valid) return;
          ref.invalidate(mangaTranslationModelProvider);
          resultView = false;
        case MangaAiActionKind.source:
        case MangaAiActionKind.target:
          final source = action.kind == MangaAiActionKind.source;
          final choice = await _sheet<MangaAiAction>(
            (_) => MangaTranslationLanguageSheet(
              source: source,
              draft: _translationDraft,
              engine: _translation.engine,
            ),
          );
          if (!_valid) return;
          if (choice?.language case final value?) {
            if (source) {
              _translationDraft.source = value;
            } else {
              _translationDraft.target = value;
            }
          }
          resultView = false;
        case MangaAiActionKind.start:
          if (visible.every(_readyPages.contains) && action.request != null) {
            setState(() => _controls = true);
            unawaited(_translation.start(action.request!));
          }
          return;
        case MangaAiActionKind.retry:
          unawaited(_translation.retryFailures());
          return;
        case MangaAiActionKind.recognize:
          unawaited(_translation.recognizeAgain(action.page!));
          return;
        case MangaAiActionKind.resume:
          unawaited(_translation.resumeCancelled());
          return;
        case MangaAiActionKind.page:
          setState(() => _showTranslated = false);
          _jump(action.page!);
          return;
        case MangaAiActionKind.translated:
        case MangaAiActionKind.original:
          setState(
            () => _showTranslated = action.kind == MangaAiActionKind.translated,
          );
          return;
        case MangaAiActionKind.fresh:
          resultView = false;
        case MangaAiActionKind.result:
          resultView = true;
      }
    }
  }

  String _counter(int start, int step) =>
      '${start + 1}${step == 2 && start + 1 < widget.pages.length ? '–${start + 2}' : ''} / ${widget.pages.totalKnown ? widget.pages.length : context.l10n.mangaReaderPageChild4('${widget.pages.length}')}';

  Future<void> _jumpDialog() async {
    final result = await _sheet<int>(
      (_) => MangaJumpSheet(
        page: _page,
        count: widget.pages.length,
        counter: _counter(_page, 1),
        totalKnown: widget.pages.totalKnown,
        canInteract: () => _valid,
      ),
    );
    if (_valid && result != null) _jump(result);
  }

  Future<void> _indexSheet() async {
    final selected = await _sheet<int>(
      (context) => MangaSheet(
        key: const ValueKey('manga-overview-sheet'),
        title: context.l10n.mangaPageOverview,
        subtitle: context.l10n.mangaOverviewHint(_counter(_page, 1)),
        height: 662,
        overviewStyle: true,
        body: MangaOverviewGrid(
          detail: widget.detail,
          pages: widget.pages,
          page: _page,
          canSelect: () => _valid,
        ),
        footer: Align(
          alignment: Alignment.centerLeft,
          child: Text(
            widget.pages.totalKnown
                ? context.l10n.mangaOverviewAllPages('${widget.pages.length}')
                : context.l10n.mangaOverviewAvailablePages,
            key: const ValueKey('manga-overview-footer'),
            style: context
                .mangaText(12, color: context.mangaSecondary)
                .copyWith(height: 17 / 12),
          ),
        ),
      ),
    );
    if (_valid && selected != null) _jump(selected);
  }

  Widget _pageImage(int index, {EdgeInsets statusOcclusion = EdgeInsets.zero}) {
    final layoutVersion = _layoutVersion;
    final result = _showTranslated ? _resultFor(index) : null;
    final engine = _translation.engine;
    final source = engine is MangaSampleEngine
        ? _translationSources([index]).firstOrNull
        : null;
    final samples = engine is MangaSampleEngine && source != null
        ? engine.originals(widget.detail.artwork.id, source)
        : null;
    return MangaPageImage(
      key: ValueKey((widget.detail.artwork.id, index)),
      detail: widget.detail,
      pages: widget.pages,
      index: index,
      continuous: _preferences.mode == MangaReadingMode.continuous,
      statusOcclusion: statusOcclusion,
      showPageLabel:
          !(_controls &&
              !_sheetOpen &&
              _preferences.doublePage &&
              MediaQuery.sizeOf(context).width >= 600 &&
              _preferences.mode != MangaReadingMode.continuous),
      topAligned:
          !(_preferences.doublePage &&
              MediaQuery.sizeOf(context).width >= 600) &&
          _preferences.imageFit == MangaImageFit.width,
      canRetry: () {
        if (!_foreground || layoutVersion != _layoutVersion) return false;
        if (_preferences.mode == MangaReadingMode.continuous) return true;
        final paired =
            _preferences.doublePage && MediaQuery.sizeOf(context).width >= 600;
        final start = paired ? (_page ~/ 2) * 2 : _page;
        return widget.pages.spread(start, doublePage: paired).contains(index);
      },
      overlay: samples == null && result == null
          ? null
          : Stack(
              fit: StackFit.expand,
              children: [
                if (samples != null && samples.isNotEmpty)
                  MangaSampleDialogue(
                    regions: samples,
                    typesetter: widget.typesetter,
                  ),
                if (result != null && result.regions.isNotEmpty)
                  MangaTranslationOverlay(
                    result: result,
                    typesetter: widget.typesetter,
                    selectedId: _selectedRegionPage == index
                        ? _selectedRegion
                        : null,
                    options: (r) => _typography.options(_target(result, r)),
                    onRegion: (id) => _textFlow(regionId: id, page: index),
                    onSize: (size) => _imageSizes[index] = size,
                    label: (n) => context.l10n.mangaTextPosition(
                      '${index + 1}',
                      '$n',
                      context.l10n.mangaTextCompare,
                    ),
                  ),
              ],
            ),
      onReady: (ready) {
        if (!_valid ||
            layoutVersion != _layoutVersion ||
            _readyPages.contains(index) == ready) {
          return;
        }
        setState(() {
          if (ready) {
            _readyPages.add(index);
          } else {
            _readyPages.remove(index);
          }
        });
      },
    );
  }

  Future<void> _finish() async {
    if (!_valid || _sheetOpen) return;
    setState(() => _completed = widget.pages.totalKnown);
    _save();
    final action = await _sheet<MangaChapterAction>(
      (_) => MangaCompletionSheet(
        detail: widget.detail,
        count: widget.pages.length,
        totalKnown: widget.pages.totalKnown,
        prepare: _prepareChapter,
        canInteract: () => _valid,
      ),
    );
    await _chapterAction(action);
  }

  @override
  Widget build(BuildContext context) {
    final reading = ref.watch(mangaReadingProvider),
        series = widget.detail.artwork.series;
    final s = context.l10n;
    return PopScope(
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) {
          _translation.cancel();
          _save();
        }
      },
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.light,
        child: Scaffold(
          backgroundColor: mangaBackground,
          resizeToAvoidBottomInset: false,
          body: LayoutBuilder(
            builder: (context, constraints) {
              if (_viewportSize != constraints.biggest) {
                if (_viewportSize != null) _layoutVersion++;
                _viewportSize = constraints.biggest;
              }
              final revision = _interactionRevision;
              final layoutVersion = _layoutVersion;
              VoidCallback guard(VoidCallback action) => () {
                if (_canInteract(revision)) action();
              };
              final doublePage =
                  _preferences.doublePage &&
                  constraints.maxWidth >= 600 &&
                  _preferences.mode != MangaReadingMode.continuous;
              final step = doublePage ? 2 : 1, start = (_page ~/ step) * step;
              final imageGeometry = (
                constraints.biggest,
                _preferences.mode,
                doublePage,
                _preferences.imageFit,
              );
              if (_imageGeometry != imageGeometry) {
                _imageGeometry = imageGeometry;
                _imageSizes.clear();
              }
              final wideControls =
                  constraints.maxWidth >= 760 &&
                  MediaQuery.textScalerOf(context).scale(14) <= 20;
              final rtl = _preferences.mode == MangaReadingMode.rightToLeft;
              final scaler = MediaQuery.textScalerOf(context);
              final constrainedStatus =
                  _controls &&
                  !_sheetOpen &&
                  (constraints.maxHeight < 600 || scaler.scale(14) > 20);
              final statusOcclusion = constrainedStatus
                  ? EdgeInsets.only(
                      top:
                          math.max(40, MediaQuery.paddingOf(context).top - 4) +
                          math.max(
                            48,
                            scaler.scale(series == null ? 23 : 40) +
                                (series == null ? 0 : 2),
                          ) +
                          14,
                      bottom: constraints.maxHeight * .52,
                    )
                  : EdgeInsets.zero;
              final fitWidth =
                  !doublePage && _preferences.imageFit == MangaImageFit.width;
              final canTranslate = widget.pages
                  .spread(start, doublePage: doublePage)
                  .every(_readyPages.contains);
              Widget tool(
                String key,
                MangaControlGlyph icon,
                String label,
                VoidCallback? tap,
              ) => Expanded(
                child: TextButton(
                  key: ValueKey(key),
                  onPressed: tap == null ? null : guard(tap),
                  style: TextButton.styleFrom(
                    minimumSize: const Size(48, 48),
                    padding: const EdgeInsets.symmetric(horizontal: 2),
                    foregroundColor: Colors.white,
                    disabledForegroundColor: Colors.white38,
                  ).withoutPressOverlay(),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      MangaControlIcon(icon),
                      const SizedBox(height: 4),
                      Text(
                        label,
                        style: context
                            .mangaText(
                              11,
                              color: tap == null
                                  ? Colors.white38
                                  : Colors.white.withValues(alpha: .8),
                            )
                            .copyWith(height: 16 / 11),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
              );
              Widget next(bool forward) => SizedBox(
                width: math.min(100, constraints.maxWidth * .26),
                child: TextButton(
                  key: ValueKey(forward ? 'manga-next' : 'manga-previous'),
                  style: TextButton.styleFrom(
                    minimumSize: const Size(48, 48),
                    padding: EdgeInsets.zero,
                    foregroundColor: Colors.white,
                    disabledForegroundColor: Colors.white38,
                  ).withoutPressOverlay(),
                  onPressed: forward
                      ? (start + step < widget.pages.length
                            ? guard(() => _jump(start + step))
                            : null)
                      : (start > 0 ? guard(() => _jump(start - step)) : null),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      MangaControlIcon(
                        (forward == rtl)
                            ? MangaControlGlyph.left
                            : MangaControlGlyph.right,
                        size: 18,
                      ),
                      const SizedBox(width: 4),
                      Flexible(
                        child: Text(
                          forward
                              ? (doublePage
                                    ? s.mangaNextSpread
                                    : s.mangaReaderPageTooltip3)
                              : (doublePage
                                    ? s.mangaPreviousSpread
                                    : s.mangaReaderPageTooltip2),
                          style: context
                              .mangaText(
                                12,
                                color:
                                    (forward
                                        ? start + step < widget.pages.length
                                        : start > 0)
                                    ? Colors.white
                                    : Colors.white38,
                              )
                              .copyWith(height: 17 / 12),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ),
              );
              final jumpButton = TextButton(
                key: const ValueKey('manga-page-jump'),
                style: TextButton.styleFrom(
                  minimumSize: const Size(48, 48),
                  padding: EdgeInsets.zero,
                ),
                onPressed: guard(_jumpDialog),
                child: Text(
                  _counter(start, step),
                  style: context
                      .mangaText(15, color: Colors.white)
                      .copyWith(height: 22 / 15),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              );
              final pageNavigation = Row(
                children: [
                  Tooltip(
                    message: rtl
                        ? s.mangaReaderPageTooltip3
                        : s.mangaReaderPageTooltip2,
                    child: next(rtl),
                  ),
                  const SizedBox(width: 12),
                  Expanded(child: jumpButton),
                  const SizedBox(width: 12),
                  Tooltip(
                    message: rtl
                        ? s.mangaReaderPageTooltip2
                        : s.mangaReaderPageTooltip3,
                    child: next(!rtl),
                  ),
                ],
              );
              final readingProgress = SizedBox(
                key: const ValueKey('manga-progress-area'),
                height: 48,
                child: Directionality(
                  textDirection: rtl ? TextDirection.rtl : TextDirection.ltr,
                  child: SliderTheme(
                    data: SliderTheme.of(context).copyWith(
                      trackHeight: 3,
                      thumbColor: context.mangaDark
                          ? context.mangaCard
                          : Colors.white,
                      activeTrackColor: context.mangaAccent,
                      inactiveTrackColor: context.mangaDark
                          ? const Color(0x382b3340)
                          : const Color(0x38ffffff),
                      overlayShape: SliderComponentShape.noOverlay,
                      trackShape: const ReaderProgressTrack(),
                      thumbShape: const RoundSliderThumbShape(
                        enabledThumbRadius: 8,
                      ),
                    ),
                    child: Slider(
                      key: const ValueKey('manga-progress-slider'),
                      padding: EdgeInsets.zero,
                      min: 0,
                      max: math.max(1, widget.pages.length - 1).toDouble(),
                      value: _page.toDouble(),
                      semanticFormatterCallback: (value) =>
                          '${value.round() + 1}',
                      onChanged: widget.pages.length == 1
                          ? null
                          : (value) {
                              if (_canInteract(revision)) _jump(value.round());
                            },
                    ),
                  ),
                ),
              );
              final readingTools = Row(
                children: [
                  tool(
                    'manga-overview',
                    MangaControlGlyph.grid,
                    s.mangaPageOverview,
                    _indexSheet,
                  ),
                  const SizedBox(width: 8),
                  tool(
                    'manga-translation',
                    MangaControlGlyph.language,
                    s.translationTitle,
                    canTranslate ? _translationSettings : null,
                  ),
                  const SizedBox(width: 8),
                  tool(
                    'manga-chapters',
                    MangaControlGlyph.list,
                    s.mangaChapterDirectory,
                    series == null ? null : _chapters,
                  ),
                  const SizedBox(width: 8),
                  tool(
                    'manga-settings',
                    MangaControlGlyph.settings,
                    s.mangaSettings,
                    _settings,
                  ),
                ],
              );
              final hasTranslations = _translation.translated > 0;
              final currentText = _resultFor(_page);
              final hasCurrentText =
                  currentText?.regions.isNotEmpty == true &&
                  _readyPages.contains(_page);
              final fallbackReasons = hasCurrentText
                  ? currentText!.regions
                        .map((r) => _fallback(currentText, r))
                        .whereType<MangaLayoutFallback>()
                        .toList(growable: false)
                  : const <MangaLayoutFallback>[];
              final fallbackCount = fallbackReasons.length;
              final retainedCount = fallbackReasons
                  .where((reason) => reason == MangaLayoutFallback.tooSmall)
                  .length;
              Widget translatedArrow(bool forward) => IconButton(
                key: ValueKey(forward ? 'manga-next' : 'manga-previous'),
                tooltip: forward
                    ? s.mangaReaderPageTooltip3
                    : s.mangaReaderPageTooltip2,
                highlightColor: Colors.transparent,
                color: Colors.white,
                disabledColor: Colors.white38,
                onPressed: forward
                    ? (start + step < widget.pages.length
                          ? guard(() => _jump(start + step))
                          : null)
                    : (start > 0 ? guard(() => _jump(start - step)) : null),
                icon: MangaControlIcon(
                  forward == rtl
                      ? MangaControlGlyph.left
                      : MangaControlGlyph.right,
                ),
              );
              final translatedNavigation = Row(
                children: [
                  translatedArrow(rtl),
                  Expanded(
                    child: TextButton(
                      key: const ValueKey('manga-page-jump'),
                      onPressed: guard(_jumpDialog),
                      style: TextButton.styleFrom(
                        minimumSize: const Size(48, 48),
                        padding: EdgeInsets.zero,
                      ),
                      child: Text(
                        _counter(start, step),
                        textAlign: TextAlign.center,
                        style: context.mangaText(13, color: Colors.white),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    flex: 2,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: const Color(0xef20232a),
                        borderRadius: BorderRadius.circular(24),
                      ),
                      child: Row(
                        children: [
                          for (final (show, label) in [
                            (false, s.mangaTextOriginal),
                            (true, s.mangaTextTranslated),
                          ])
                            Expanded(
                              child: TextButton(
                                key: ValueKey(
                                  show
                                      ? 'manga-show-translated'
                                      : 'manga-show-original',
                                ),
                                onPressed: () =>
                                    setState(() => _showTranslated = show),
                                style: TextButton.styleFrom(
                                  minimumSize: const Size(48, 48),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 4,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                  backgroundColor: _showTranslated == show
                                      ? context.mangaDark
                                            ? context.mangaCard
                                            : Colors.white
                                      : Colors.transparent,
                                  side:
                                      context.mangaDark &&
                                          _showTranslated == show
                                      ? BorderSide(color: context.mangaAccent)
                                      : BorderSide.none,
                                  foregroundColor: _showTranslated == show
                                      ? context.mangaDark
                                            ? context.mangaInk
                                            : const Color(0xff15171b)
                                      : Colors.white,
                                ).withoutPressOverlay(),
                                child: Text(
                                  label,
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: _showTranslated == show
                                        ? FontWeight.w500
                                        : FontWeight.w400,
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  translatedArrow(!rtl),
                ],
              );
              final targetLabel = mangaLanguageLabel(
                context,
                _translation.request?.targetLanguage ??
                    MangaLanguage.simplifiedChinese,
              );
              final notice =
                  _layoutMessage ??
                  (_showTranslated && hasTranslations
                      ? !hasCurrentText
                            ? s.mangaTextNoPage
                            : fallbackCount > 0
                            ? retainedCount == fallbackCount
                                  ? s.mangaTextRetainedCount('$retainedCount')
                                  : s.mangaTextPending('$fallbackCount')
                            : null
                      : null);
              // Keep the region markers visible above the translated toolbar.
              final inlineFallback =
                  notice != null &&
                  _layoutMessage == null &&
                  hasCurrentText &&
                  fallbackCount > 0;
              final viewFallback = TextButton(
                key: const ValueKey('manga-layout-view'),
                onPressed: () => _textFlow(),
                style: TextButton.styleFrom(
                  minimumSize: const Size(48, 48),
                  padding: EdgeInsets.zero,
                  foregroundColor: Colors.white,
                ).withoutPressOverlay(),
                child: Text(
                  s.mangaTextView,
                  style: context.mangaText(13, color: Colors.white),
                ),
              );
              final translationInfo = Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    _translation.engine is MangaSampleEngine
                        ? s.mangaDemoTarget(targetLabel)
                        : targetLabel,
                    style: context.mangaText(
                      12,
                      color: const Color(0xccffffff),
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  if (inlineFallback)
                    Text(
                      notice,
                      key: const ValueKey('manga-layout-notice-copy'),
                      style: context.mangaText(11, color: Colors.white),
                    ),
                ],
              );
              final translationButtons = <Widget>[
                TextButton(
                  key: const ValueKey('manga-open-text-list'),
                  onPressed: hasCurrentText ? () => _textFlow() : null,
                  style: TextButton.styleFrom(
                    minimumSize: const Size(88, 48),
                    padding: EdgeInsets.zero,
                    foregroundColor: Colors.white,
                    disabledForegroundColor: Colors.white54,
                  ).withoutPressOverlay(),
                  child: Text(
                    s.mangaTextCompare,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w400,
                    ),
                  ),
                ),
                TextButton(
                  key: const ValueKey('manga-open-typesetting'),
                  onPressed: hasCurrentText && !_translation.running
                      ? () => _textFlow(layout: true)
                      : null,
                  style: TextButton.styleFrom(
                    minimumSize: const Size(88, 48),
                    padding: EdgeInsets.zero,
                    foregroundColor: Colors.white,
                    disabledForegroundColor: Colors.white54,
                  ).withoutPressOverlay(),
                  child: Text(
                    s.mangaTextLayout,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w400,
                    ),
                  ),
                ),
              ];
              final wrapTranslation =
                  constraints.maxWidth - (wideControls ? 80 : 32) <
                  176 +
                      (inlineFallback ? 48 : 0) +
                      scaler.scale(inlineFallback ? 134 : 84);
              const actionsKey = ValueKey('manga-text-actions');
              final translationActions = wrapTranslation
                  ? Column(
                      key: actionsKey,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Row(
                          children: [
                            Expanded(child: translationInfo),
                            if (inlineFallback) viewFallback,
                          ],
                        ),
                        Row(
                          children: [
                            for (final action in translationButtons)
                              Expanded(child: action),
                          ],
                        ),
                      ],
                    )
                  : Row(
                      key: actionsKey,
                      children: [
                        Expanded(child: translationInfo),
                        if (inlineFallback) viewFallback,
                        ...translationButtons,
                      ],
                    );
              return Stack(
                fit: StackFit.expand,
                children: [
                  Semantics(
                    label: s.mangaToggleControls,
                    button: true,
                    onTap: guard(_toggle),
                    child: KeyedSubtree(
                      key: const ValueKey('manga-viewport'),
                      child: _preferences.mode == MangaReadingMode.continuous
                          ? _ContinuousPages(
                              key: ValueKey((
                                _layoutVersion,
                                constraints.biggest,
                              )),
                              pages: widget.pages,
                              fallbackSize: widget.detail.artwork.size,
                              initialPage: _page,
                              initialFraction: _scrollFraction,
                              pageBuilder: _pageImage,
                              onChanged: (page, fraction) {
                                if (!_foreground ||
                                    layoutVersion != _layoutVersion) {
                                  return;
                                }
                                _scrollFraction = fraction;
                                _changed(page);
                              },
                              onTap: guard(_toggle),
                              onFinish: _finish,
                            )
                          : _PagedPages(
                              key: ValueKey((
                                _layoutVersion,
                                doublePage,
                                _preferences.mode,
                                constraints.maxWidth,
                              )),
                              count: (widget.pages.length / step).ceil(),
                              initialPage: _page ~/ step,
                              reverse: rtl,
                              fitWidth: fitWidth,
                              onChanged: (index) {
                                if (layoutVersion == _layoutVersion) {
                                  _changed(index * step);
                                }
                              },
                              sizeForPage: (index, viewport) {
                                final size =
                                    widget.pages.pages[index]?.size ??
                                    widget.detail.artwork.size;
                                return fitWidth && size != null
                                    ? Size(
                                        viewport.width,
                                        viewport.width *
                                            size.height /
                                            size.width,
                                      )
                                    : viewport;
                              },
                              builder: (index) => MangaSpread(
                                indexes: widget.pages.spread(
                                  index * step,
                                  doublePage: doublePage,
                                ),
                                pages: widget.pages,
                                detail: widget.detail,
                                reverse: rtl,
                                pageBuilder: (index) => _pageImage(
                                  index,
                                  statusOcclusion: statusOcclusion,
                                ),
                              ),
                              onTap: guard(_toggle),
                            ),
                    ),
                  ),
                  if (!_controls && !_sheetOpen && _preferences.showPageNumber)
                    Positioned(
                      right: 16,
                      bottom: math.max(
                        24,
                        MediaQuery.viewPaddingOf(context).bottom,
                      ),
                      child: Container(
                        key: const ValueKey('manga-immersive-counter'),
                        constraints: const BoxConstraints(minWidth: 66),
                        height: 26,
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        decoration: BoxDecoration(
                          color: const Color(0xb80b0c0e),
                          borderRadius: BorderRadius.circular(13),
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          _counter(start, step),
                          style: const TextStyle(
                            fontFamily: 'Inter',
                            fontSize: 11,
                            color: Color(0xccffffff),
                          ),
                        ),
                      ),
                    ),
                  if (_controls && !_sheetOpen) ...[
                    if (_translation.request != null &&
                        (!hasTranslations ||
                            _translation.running ||
                            _translation.completed < _translation.pages.length))
                      Positioned(
                        top: MediaQuery.viewPaddingOf(context).top + 76,
                        left: 16,
                        right: 16,
                        child: ConstrainedBox(
                          constraints: BoxConstraints(
                            maxHeight: math.max(64, constraints.maxHeight * .3),
                          ),
                          child: SingleChildScrollView(
                            child: MangaTranslationTaskBar(
                              controller: _translation,
                              onResult: () =>
                                  _translationSettings(showResult: true),
                            ),
                          ),
                        ),
                      ),
                    Positioned(
                      top: 0,
                      left: 0,
                      right: 0,
                      child: Container(
                        key: const ValueKey('manga-top-controls'),
                        padding: EdgeInsets.fromLTRB(
                          wideControls ? 24 : 12,
                          wideControls
                              ? math.max(
                                  24,
                                  MediaQuery.paddingOf(context).top - 20,
                                )
                              : math.max(
                                  40,
                                  MediaQuery.paddingOf(context).top - 4,
                                ),
                          wideControls ? 24 : 12,
                          wideControls ? 16 : 14,
                        ),
                        decoration: const BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [Color(0xf50b0c0e), Color(0x000b0c0e)],
                          ),
                        ),
                        child: Row(
                          children: [
                            IconButton(
                              key: const ValueKey('manga-back'),
                              tooltip: s.back,
                              onPressed: guard(() {
                                _save();
                                _leave(context, widget.detail.artwork.id);
                              }),
                              style: IconButton.styleFrom(
                                minimumSize: const Size(48, 48),
                                padding: EdgeInsets.zero,
                                foregroundColor: Colors.white,
                              ).withoutPressOverlay(),
                              icon: const MangaControlIcon(
                                MangaControlGlyph.back,
                                size: 24,
                              ),
                            ),
                            const SizedBox(width: 4),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    series?.title ??
                                        widget.detail.artwork.title,
                                    key: const ValueKey('manga-controls-title'),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: context
                                        .mangaText(
                                          16,
                                          color: Colors.white,
                                          weight: FontWeight.w600,
                                        )
                                        .copyWith(height: 23 / 16),
                                  ),
                                  if (series != null) const SizedBox(height: 2),
                                  if (series != null)
                                    Text(
                                      doublePage
                                          ? s.mangaSpreadSubtitle(
                                              widget.detail.artwork.title,
                                              rtl
                                                  ? s.mangaRightToLeft
                                                  : s.mangaLeftToRight,
                                            )
                                          : widget.detail.artwork.title,
                                      key: const ValueKey(
                                        'manga-controls-subtitle',
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: context
                                          .mangaText(
                                            12,
                                            color: const Color(0xb3ffffff),
                                          )
                                          .copyWith(height: 17 / 12),
                                    ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 4),
                            IconTheme(
                              data: const IconThemeData(color: Colors.white),
                              child: ArtworkBookmarkControl(
                                artwork: widget.detail.artwork,
                                readerStyle: true,
                                canInteract: () => _canInteract(revision),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    Positioned(
                      bottom: 0,
                      left: 0,
                      right: 0,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (notice != null && !inlineFallback)
                            Padding(
                              padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
                              child: Container(
                                key: const ValueKey('manga-layout-notice'),
                                constraints: const BoxConstraints(
                                  minHeight: 48,
                                ),
                                padding: const EdgeInsets.only(
                                  left: 12,
                                  right: 12,
                                ),
                                decoration: BoxDecoration(
                                  color: const Color(0xf520232a),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        notice,
                                        key: const ValueKey(
                                          'manga-layout-notice-copy',
                                        ),
                                        style: context.mangaText(
                                          13,
                                          color: Colors.white,
                                        ),
                                      ),
                                    ),
                                    if (_layoutMessage != null &&
                                        _typography.canUndo)
                                      TextButton(
                                        key: const ValueKey(
                                          'manga-layout-undo',
                                        ),
                                        onPressed: () {
                                          _typography.undo();
                                          setState(() => _layoutMessage = null);
                                        },
                                        child: Text(
                                          s.mangaTextUndo,
                                          style: context.mangaText(
                                            13,
                                            color: const Color(0xffafc9ff),
                                          ),
                                        ),
                                      )
                                    else if (hasCurrentText)
                                      viewFallback,
                                  ],
                                ),
                              ),
                            ),
                          Container(
                            key: const ValueKey('manga-bottom-controls'),
                            constraints: BoxConstraints(
                              maxHeight: constraints.maxHeight * .52,
                            ),
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: const [
                                  Color(0x000b0c0e),
                                  Color(0xeb0b0c0e),
                                  Color(0xf50b0c0e),
                                ],
                                stops: [
                                  0,
                                  hasTranslations && wrapTranslation
                                      ? .09
                                      : wideControls
                                      ? .35
                                      : .22,
                                  1,
                                ],
                              ),
                            ),
                            child: SingleChildScrollView(
                              child: Padding(
                                padding: EdgeInsets.fromLTRB(
                                  wideControls ? 40 : 16,
                                  wideControls ? 20 : 8,
                                  wideControls ? 40 : 16,
                                  math.max(
                                    wideControls ? 30 : 34,
                                    MediaQuery.viewPaddingOf(context).bottom,
                                  ),
                                ),
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    if (reading.failure != null)
                                      TextButton(
                                        key: const ValueKey(
                                          'manga-progress-retry',
                                        ),
                                        onPressed: _save,
                                        child: Text(
                                          s.mangaProgressFailed,
                                          style: context.mangaText(
                                            12,
                                            color: Colors.white,
                                          ),
                                        ),
                                      ),
                                    if (widget.detail.snapshotSavedAt != null)
                                      Text(
                                        s.mangaReaderPageChildren5,
                                        style: context.mangaText(
                                          12,
                                          color: Colors.white,
                                        ),
                                      ),
                                    if (hasTranslations) ...[
                                      if (_showTranslated ||
                                          _translation.engine
                                              is! MangaSampleEngine) ...[
                                        translationActions,
                                        const SizedBox(height: 6),
                                      ],
                                      translatedNavigation,
                                      const SizedBox(height: 6),
                                      if (!_showTranslated) ...[
                                        readingProgress,
                                        const SizedBox(height: 6),
                                      ],
                                      readingTools,
                                    ] else if (wideControls) ...[
                                      Row(
                                        key: const ValueKey(
                                          'manga-wide-controls-row',
                                        ),
                                        mainAxisAlignment:
                                            MainAxisAlignment.spaceBetween,
                                        children: [
                                          next(rtl),
                                          SizedBox(
                                            width: 134,
                                            child: jumpButton,
                                          ),
                                          next(!rtl),
                                          SizedBox(
                                            width: 300,
                                            child: readingTools,
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 4),
                                      readingProgress,
                                    ] else ...[
                                      pageNavigation,
                                      const SizedBox(height: 6),
                                      readingProgress,
                                      const SizedBox(height: 6),
                                      readingTools,
                                    ],
                                    if (series == null)
                                      Text(
                                        s.mangaStandalone,
                                        style: context.mangaText(
                                          12,
                                          color: Colors.white70,
                                        ),
                                      ),
                                    if (start + step >= widget.pages.length)
                                      TextButton(
                                        key: const ValueKey('manga-finish'),
                                        onPressed: _finish,
                                        child: Text(
                                          s.mangaReaderPageChild5,
                                          style: context.mangaText(
                                            12,
                                            color: Colors.white,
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
                    ),
                  ],
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _PagedPages extends StatefulWidget {
  const _PagedPages({
    required this.count,
    required this.sizeForPage,
    required this.fitWidth,
    required this.initialPage,
    required this.reverse,
    required this.builder,
    required this.onChanged,
    required this.onTap,
    super.key,
  });
  final int count;
  final Size Function(int, Size) sizeForPage;
  final bool fitWidth;
  final int initialPage;
  final bool reverse;
  final Widget Function(int) builder;
  final ValueChanged<int> onChanged;
  final VoidCallback onTap;
  @override
  State<_PagedPages> createState() => _PagedPagesState();
}

class _PagedPagesState extends State<_PagedPages> {
  late final _controller = PageController(initialPage: widget.initialPage);
  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => PhotoViewGallery.builder(
    pageController: _controller,
    itemCount: widget.count,
    reverse: widget.reverse,
    onPageChanged: widget.onChanged,
    backgroundDecoration: const BoxDecoration(color: mangaBackground),
    builder: (context, index) => PhotoViewGalleryPageOptions.customChild(
      child: widget.builder(index),
      childSize: widget.sizeForPage(index, MediaQuery.sizeOf(context)),
      basePosition: widget.fitWidth ? Alignment.topCenter : Alignment.center,
      initialScale: 1.0,
      minScale: 1.0,
      maxScale: 4.0,
      onTapUp: (_, details, _) {
        final x = details.localPosition.dx,
            width = MediaQuery.sizeOf(context).width;
        if (x >= width * .25 && x <= width * .75) widget.onTap();
      },
    ),
  );
}

class MangaSpread extends StatelessWidget {
  const MangaSpread({
    required this.indexes,
    required this.pages,
    required this.detail,
    required this.reverse,
    required this.pageBuilder,
    super.key,
  });
  final List<int> indexes;
  final MangaPages pages;
  final ArtworkDetail detail;
  final bool reverse;
  final Widget Function(int) pageBuilder;
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      if (indexes.length == 1) return pageBuilder(indexes.single);
      final ratios = [
        for (final index in indexes)
          (pages.pages[index]?.size ?? detail.artwork.size)?.aspectRatio ?? 1.0,
      ];
      final height = math.min(
        box.maxHeight,
        (box.maxWidth - 2) / (ratios[0] + ratios[1]),
      );
      return Center(
        child: Row(
          mainAxisSize: MainAxisSize.min,
          textDirection: reverse ? TextDirection.rtl : TextDirection.ltr,
          children: [
            SizedBox(
              width: height * ratios[0],
              height: height,
              child: pageBuilder(indexes[0]),
            ),
            const SizedBox(width: 2),
            SizedBox(
              width: height * ratios[1],
              height: height,
              child: pageBuilder(indexes[1]),
            ),
          ],
        ),
      );
    },
  );
}

class _ContinuousPages extends StatefulWidget {
  const _ContinuousPages({
    required this.pages,
    required this.fallbackSize,
    required this.initialPage,
    required this.initialFraction,
    required this.pageBuilder,
    required this.onChanged,
    required this.onTap,
    required this.onFinish,
    super.key,
  });
  final MangaPages pages;
  final ImageSize? fallbackSize;
  final int initialPage;
  final double initialFraction;
  final Widget Function(int) pageBuilder;
  final void Function(int, double) onChanged;
  final VoidCallback onTap, onFinish;
  @override
  State<_ContinuousPages> createState() => _ContinuousPagesState();
}

class _ContinuousPagesState extends State<_ContinuousPages> {
  ScrollController? _controller;
  List<double> _offsets = const [], _heights = const [];
  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  void _scrolled() {
    final offset = math.max(0.0, _controller!.offset);
    var lower = 0, upper = _heights.length - 1;
    while (lower < upper) {
      final middle = (lower + upper + 1) ~/ 2;
      if (_offsets[middle] <= offset + .01) {
        lower = middle;
      } else {
        upper = middle - 1;
      }
    }
    widget.onChanged(
      lower,
      ((offset - _offsets[lower]) / _heights[lower]).clamp(0, 1),
    );
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      _heights = [
        for (var i = 0; i < widget.pages.length; i++)
          if ((widget.pages.pages[i]?.size ?? widget.fallbackSize)
              case final size?)
            box.maxWidth / size.aspectRatio
          else
            box.maxHeight,
      ];
      _offsets = [0];
      for (final height in _heights) {
        _offsets.add(_offsets.last + height + 8);
      }
      _controller ??= ScrollController(
        keepScrollOffset: false,
        initialScrollOffset:
            _offsets[widget.initialPage] +
            widget.initialFraction * _heights[widget.initialPage],
      )..addListener(_scrolled);
      return GestureDetector(
        onTapUp: (details) {
          final x = details.localPosition.dx;
          if (x >= box.maxWidth * .25 && x <= box.maxWidth * .75) {
            widget.onTap();
          }
        },
        child: ListView.builder(
          key: const ValueKey('manga-continuous-list'),
          controller: _controller,
          padding: EdgeInsets.zero,
          itemCount: _heights.length + 1,
          itemBuilder: (context, index) => index == _heights.length
              ? SizedBox(
                  height: math.min(160, box.maxHeight * .25),
                  child: Center(
                    child: TextButton(
                      key: const ValueKey('manga-continuous-finish'),
                      onPressed: widget.onFinish,
                      child: Text(context.l10n.mangaReaderPageChild5),
                    ),
                  ),
                )
              : Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: SizedBox(
                    key: ValueKey('manga-continuous-page-$index'),
                    height: _heights[index],
                    child: widget.pageBuilder(index),
                  ),
                ),
        ),
      );
    },
  );
}

void _leave(BuildContext context, String id) {
  if (context.canPop()) {
    context.pop();
  } else {
    context.go('/artworks/${Uri.encodeComponent(id)}');
  }
}

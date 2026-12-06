import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:photo_view/photo_view_gallery.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../artworks/application/artwork_account_scope.dart';
import '../../artworks/application/artwork_providers.dart';
import '../../artworks/domain/artwork_detail.dart';
import '../../artworks/presentation/widgets/artwork_image.dart';
import '../../content_control/application/content_control_providers.dart';
import '../../content_control/presentation/artwork_content_guard.dart';
import '../application/manga_reading_providers.dart';
import '../domain/manga_reading.dart';
import 'manga_labels.dart';
import 'manga_series_page.dart';
import '../../translation/presentation/translation_settings_page.dart';
import '../../translation/presentation/translation_components.dart';
import '../../../shared/widgets/app_modal.dart';

class MangaReaderPage extends ConsumerWidget {
  const MangaReaderPage({required this.artworkId, this.initialPage, super.key});
  final String artworkId;
  final int? initialPage;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scope = ref.watch(artworkAccountScopeProvider);
    final detail = ref.watch(artworkProvider(artworkId));
    return detail.when(
      loading: () => _status(context, const CircularProgressIndicator()),
      error: (error, _) => _status(
        context,
        Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(mangaFailureLabel(error)),
            TextButton(
              onPressed: () => ref.invalidate(artworkProvider(artworkId)),
              child: Text(context.l10n.commentsPageChild),
            ),
          ],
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
        MangaPages pages;
        try {
          pages = MangaPages(detail);
        } catch (_) {
          return _status(context, Text(context.l10n.mangaReaderPageData));
        }
        final start =
            initialPage ??
            pages.restoreIndex(
              reading.library?.forArtwork(artworkId)?.pageIndex ?? 0,
            );
        if (!pages.contains(start)) {
          return _status(context, Text(context.l10n.mangaReaderPageData2));
        }
        return _MangaReader(
          key: ValueKey((artworkId, scope, detail, initialPage)),
          detail: detail,
          pages: pages,
          initialPage: start,
          initialPreferences:
              reading.library?.preferences ?? const MangaReadingPreferences(),
        );
      },
    );
  }

  Widget _status(BuildContext context, Widget child) => Scaffold(
    appBar: AppBar(
      title: Text(context.l10n.mangaReaderPageTitle),
      leading: IconButton(
        tooltip: context.l10n.back,
        onPressed: () => _leave(context, artworkId),
        icon: const Icon(Icons.arrow_back),
      ),
    ),
    body: Center(child: child),
  );
}

class _MangaReader extends ConsumerStatefulWidget {
  const _MangaReader({
    required this.detail,
    required this.pages,
    required this.initialPage,
    required this.initialPreferences,
    super.key,
  });
  final ArtworkDetail detail;
  final MangaPages pages;
  final int initialPage;
  final MangaReadingPreferences initialPreferences;
  @override
  ConsumerState<_MangaReader> createState() => _MangaReaderState();
}

class _MangaReaderState extends ConsumerState<_MangaReader>
    with WidgetsBindingObserver {
  late int _page;
  late MangaReadingPreferences _preferences;
  bool _controls = true;
  int _layoutVersion = 0;
  bool _completed = false;
  bool _settingsBusy = false;
  Timer? _saveTimer;

  @override
  void initState() {
    super.initState();
    _page = widget.initialPage;
    _preferences = widget.initialPreferences;
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _save();
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _saveTimer?.cancel();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) _save();
  }

  void _save() {
    _saveTimer?.cancel();
    if (!mounted ||
        ref.read(artworkContentGateProvider(widget.detail.artwork)) != null) {
      return;
    }
    unawaited(
      ref
          .read(mangaReadingProvider.notifier)
          .record(
            MangaReadingProgress(
              artwork: widget.detail.artwork,
              pageIndex: _page,
              pageCount: widget.pages.totalKnown ? widget.pages.length : null,
              completed: _completed,
              updatedAt: DateTime.now().toUtc(),
            ),
          ),
    );
  }

  void _changed(int page) {
    if (_page == page) return;
    setState(() {
      _page = page;
      _completed = false;
    });
    _saveTimer?.cancel();
    _saveTimer = Timer(const Duration(milliseconds: 250), _save);
  }

  void _jump(int page) {
    if (!widget.pages.contains(page)) return;
    setState(() {
      _page = page;
      _completed = false;
      _layoutVersion++;
    });
    _save();
  }

  Future<void> _setPreferences(MangaReadingPreferences preferences) async {
    if (_settingsBusy) return;
    setState(() => _settingsBusy = true);
    final saved = await ref
        .read(mangaReadingProvider.notifier)
        .savePreferences(preferences);
    if (!mounted) return;
    setState(() {
      _settingsBusy = false;
      if (saved || ref.read(mangaReadingProvider).library == null) {
        _preferences = preferences;
        _layoutVersion++;
      }
    });
  }

  Future<void> _translationSettings() async {
    final configure = await showAppBottomSheet<bool>(
      context: context,
      showDragHandle: false,
      backgroundColor: Colors.transparent,
      builder: (context) => TranslationSheet(
        title: context.l10n.translationTitle,
        subtitle: context.l10n.translationReaderSettings,
        height: 280,
        onClose: () => Navigator.pop(context),
        footer: TranslationButton(
          context.l10n.translationReaderSettings,
          onPressed: () => Navigator.pop(context, true),
        ),
        children: [TranslationNote(context.l10n.translationReaderNote)],
      ),
    );
    if (configure != true || !mounted) return;
    // Push keeps the existing reader subtree, zoom and scroll controllers alive.
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => const TranslationSettingsPage(fromReader: true),
      ),
    );
    if (mounted) unawaited(_translationSettings());
  }

  Future<void> _jumpDialog() async {
    final controller = TextEditingController(text: '${_page + 1}');
    String? error;
    final result = await showDialog<int>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(context.l10n.mangaReaderPageTitle2),
          content: TextField(
            key: const ValueKey('manga-page-input'),
            controller: controller,
            autofocus: true,
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            decoration: InputDecoration(
              labelText: '1–${widget.pages.length}',
              errorText: error,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(context.l10n.cancel),
            ),
            TextButton(
              onPressed: () {
                final page = int.tryParse(controller.text);
                if (page == null || !widget.pages.contains(page - 1)) {
                  setDialogState(
                    () => error = context.l10n.mangaReaderPageOnPressed(
                      (widget.pages.length).toString(),
                    ),
                  );
                  return;
                }
                Navigator.pop(context, page - 1);
              },
              child: Text(context.l10n.mangaReaderPageChild),
            ),
          ],
        ),
      ),
    );
    // The closing route may still animate using its controller.
    WidgetsBinding.instance.addPostFrameCallback((_) => controller.dispose());
    if (mounted && result != null) _jump(result);
  }

  Future<void> _indexSheet() async {
    final selected = await showModalBottomSheet<int>(
      context: context,
      backgroundColor: Colors.black,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (context) => SizedBox(
        height: MediaQuery.sizeOf(context).height * .72,
        child: Column(
          children: [
            Padding(
              padding: EdgeInsets.all(16),
              child: Text(
                context.l10n.mangaReaderPageChild2,
                style: TextStyle(color: Colors.white),
              ),
            ),
            Expanded(
              child: GridView.builder(
                padding: const EdgeInsets.all(16),
                gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                  maxCrossAxisExtent: 140,
                  childAspectRatio: .65,
                  crossAxisSpacing: 12,
                  mainAxisSpacing: 12,
                ),
                itemCount: widget.pages.length,
                itemBuilder: (context, index) => InkWell(
                  key: ValueKey('manga-index-$index'),
                  onTap: () => Navigator.pop(context, index),
                  child: Column(
                    children: [
                      Expanded(child: _pageImage(index)),
                      Text(
                        context.l10n.mangaReaderPageChildren2(
                          (index + 1).toString(),
                          (index == _page
                                  ? context.l10n.mangaReaderPageChildren
                                  : '')
                              .toString(),
                        ),
                        style: const TextStyle(color: Colors.white),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
    if (mounted && selected != null) _jump(selected);
  }

  Widget _pageImage(int index) {
    final page = widget.pages.pages[index];
    if (page == null) {
      return Center(
        child: Text(
          context.l10n.artworkViewerPagePageOptions((index + 1).toString()),
          style: const TextStyle(color: Colors.white70),
          textAlign: TextAlign.center,
        ),
      );
    }
    return Semantics(
      label: context.l10n.downloadsPageTitle7((index + 1).toString()),
      child: ArtworkImage(
        key: ValueKey((widget.detail.artwork.id, index)),
        artwork: widget.detail.artwork,
        page: page,
        usage: ArtworkImageUsage.detail,
        fit: BoxFit.contain,
      ),
    );
  }

  Future<void> _finish() async {
    setState(() => _completed = widget.pages.totalKnown);
    _save();
    await showModalBottomSheet<void>(
      context: context,
      useSafeArea: true,
      isScrollControlled: true,
      builder: (context) => SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                widget.pages.totalKnown
                    ? context.l10n.mangaReaderPageChildren3
                    : context.l10n.mangaReaderPageChildren4,
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 12),
              if (widget.detail.artwork.series != null)
                MangaChapterNavigation(
                  artworkId: widget.detail.artwork.id,
                  seriesId: widget.detail.artwork.series!.id,
                  beforeNavigate: () {
                    _save();
                    Navigator.pop(context);
                  },
                ),
              TextButton(
                onPressed: () {
                  Navigator.pop(context);
                  _jump(0);
                },
                child: Text(context.l10n.mangaReaderPageChild3),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final reading = ref.watch(mangaReadingProvider);
    final series = widget.detail.artwork.series;
    final darkTheme = ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      scaffoldBackgroundColor: Colors.black,
      textTheme: Theme.of(context).textTheme
          .apply(bodyColor: Colors.white, displayColor: Colors.white),
      colorScheme: ColorScheme.fromSeed(
        seedColor: const Color(0xFF4C7DFF),
        brightness: Brightness.dark,
      ),
    );
    return PopScope(
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) _save();
      },
      child: Theme(
        data: darkTheme,
        child: AnnotatedRegion<SystemUiOverlayStyle>(
          value: SystemUiOverlayStyle.light,
          child: Scaffold(
            backgroundColor: Colors.black,
            body: LayoutBuilder(
              builder: (context, constraints) {
                final doublePage =
                    _preferences.doublePage &&
                    constraints.maxWidth >= 600 &&
                    _preferences.mode != MangaReadingMode.continuous;
                final step = doublePage ? 2 : 1;
                final visibleStart = (_page ~/ step) * step;
                return Stack(
                  fit: StackFit.expand,
                  children: [
                    if (_preferences.mode == MangaReadingMode.continuous)
                      _ContinuousPages(
                        key: ValueKey((_layoutVersion, constraints.maxWidth)),
                        pages: widget.pages,
                        initialPage: _page,
                        pageBuilder: _pageImage,
                        onChanged: _changed,
                        onTap: () => setState(() => _controls = !_controls),
                      )
                    else
                      _PagedPages(
                        key: ValueKey((
                          _layoutVersion,
                          doublePage,
                          _preferences.mode,
                          constraints.maxWidth,
                        )),
                        count: (widget.pages.length / step).ceil(),
                        initialPage: _page ~/ step,
                        reverse:
                            _preferences.mode == MangaReadingMode.rightToLeft,
                        onChanged: (index) => _changed(index * step),
                        builder: (index) => Row(
                          textDirection:
                              _preferences.mode == MangaReadingMode.rightToLeft
                              ? TextDirection.rtl
                              : TextDirection.ltr,
                          children: [
                            for (final page in widget.pages.spread(
                              index * step,
                              doublePage: doublePage,
                            ))
                              Expanded(child: _pageImage(page)),
                          ],
                        ),
                        onTap: () => setState(() => _controls = !_controls),
                      ),
                    if (_controls)
                      Align(
                        alignment: Alignment.topCenter,
                        child: ColoredBox(
                          color: const Color(0xDD000000),
                          child: SafeArea(
                            bottom: false,
                            child: Row(
                              children: [
                                IconButton(
                                  tooltip: context.l10n.back,
                                  onPressed: () {
                                    _save();
                                    _leave(context, widget.detail.artwork.id);
                                  },
                                  icon: const Icon(Icons.arrow_back),
                                ),
                                Expanded(
                                  child: Text(
                                    widget.detail.artwork.title,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                if (series != null)
                                  IconButton(
                                    tooltip:
                                        context.l10n.mangaReaderPageTooltip,
                                    onPressed: () {
                                      _save();
                                      context.push(
                                        '/manga/series/${Uri.encodeComponent(series.id)}',
                                      );
                                    },
                                    icon: const Icon(
                                      Icons.library_books_outlined,
                                    ),
                                  ),
                                IconButton(
                                  tooltip: context.l10n.mangaReaderPageChild2,
                                  onPressed: _indexSheet,
                                  icon: const Icon(Icons.grid_view),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    if (_controls)
                      Align(
                        alignment: Alignment.bottomCenter,
                        child: ColoredBox(
                          color: const Color(0xDD000000),
                          child: SafeArea(
                            top: false,
                            child: ConstrainedBox(
                              constraints: BoxConstraints(
                                maxHeight: constraints.maxHeight * .52,
                              ),
                              child: SingleChildScrollView(
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 8,
                                  ),
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      if (reading.failure != null)
                                        Wrap(
                                          alignment: WrapAlignment.center,
                                          crossAxisAlignment:
                                              WrapCrossAlignment.center,
                                          children: [
                                            Text(
                                              mangaFailureLabel(
                                                reading.failure,
                                              ),
                                            ),
                                            TextButton(
                                              onPressed: reading.library == null
                                                  ? () => ref.invalidate(
                                                      mangaReadingProvider,
                                                    )
                                                  : _save,
                                              child: Text(
                                                context
                                                    .l10n
                                                    .accountPageRetryLabel,
                                              ),
                                            ),
                                          ],
                                        ),
                                      if (widget.detail.snapshotSavedAt != null)
                                        Text(
                                          context.l10n.mangaReaderPageChildren5,
                                        ),
                                      Wrap(
                                        alignment: WrapAlignment.center,
                                        crossAxisAlignment:
                                            WrapCrossAlignment.center,
                                        spacing: 4,
                                        children: [
                                          IconButton(
                                            tooltip: context
                                                .l10n
                                                .mangaReaderPageTooltip2,
                                            onPressed: visibleStart <= 0
                                                ? null
                                                : () => _jump(
                                                    math.max(
                                                      0,
                                                      visibleStart - step,
                                                    ),
                                                  ),
                                            icon: const Icon(
                                              Icons.skip_previous,
                                            ),
                                          ),
                                          TextButton(
                                            key: const ValueKey(
                                              'manga-page-jump',
                                            ),
                                            onPressed: _jumpDialog,
                                            child: Text(
                                              '${visibleStart + 1}${doublePage && visibleStart + 1 < widget.pages.length ? '–${visibleStart + 2}' : ''} / ${widget.pages.totalKnown ? widget.pages.length : context.l10n.mangaReaderPageChild4((widget.pages.length).toString())}',
                                            ),
                                          ),
                                          IconButton(
                                            tooltip: context
                                                .l10n
                                                .mangaReaderPageTooltip3,
                                            onPressed:
                                                visibleStart + step >=
                                                    widget.pages.length
                                                ? null
                                                : () => _jump(
                                                    visibleStart + step,
                                                  ),
                                            icon: const Icon(Icons.skip_next),
                                          ),
                                          if (visibleStart + step >=
                                              widget.pages.length)
                                            TextButton(
                                              onPressed: _finish,
                                              child: Text(
                                                context
                                                    .l10n
                                                    .mangaReaderPageChild5,
                                              ),
                                            ),
                                        ],
                                      ),
                                      Wrap(
                                        alignment: WrapAlignment.center,
                                        crossAxisAlignment:
                                            WrapCrossAlignment.center,
                                        spacing: 8,
                                        children: [
                                          DropdownButton<MangaReadingMode>(
                                            key: const ValueKey(
                                              'manga-direction',
                                            ),
                                            value: _preferences.mode,
                                            items: [
                                              for (final mode
                                                  in MangaReadingMode.values)
                                                DropdownMenuItem(
                                                  value: mode,
                                                  child: Text(
                                                    mangaModeLabel(mode),
                                                  ),
                                                ),
                                            ],
                                            onChanged: _settingsBusy
                                                ? null
                                                : (mode) {
                                                    if (mode != null) {
                                                      unawaited(
                                                        _setPreferences(
                                                          MangaReadingPreferences(
                                                            mode: mode,
                                                            doublePage:
                                                                _preferences
                                                                    .doublePage,
                                                          ),
                                                        ),
                                                      );
                                                    }
                                                  },
                                          ),
                                          FilterChip(
                                            label: Text(
                                              context.l10n.mangaReaderPageLabel,
                                            ),
                                            selected: _preferences.doublePage,
                                            onSelected: _settingsBusy
                                                ? null
                                                : (value) => unawaited(
                                                    _setPreferences(
                                                      MangaReadingPreferences(
                                                        mode: _preferences.mode,
                                                        doublePage: value,
                                                      ),
                                                    ),
                                                  ),
                                          ),
                                          TextButton(
                                            key: const ValueKey(
                                              'manga-translation',
                                            ),
                                            onPressed: _translationSettings,
                                            child: Text(
                                              context.l10n.translationTitle,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    if (!_controls)
                      Positioned(
                        top: MediaQuery.paddingOf(context).top + 4,
                        right: 8,
                        child: IconButton(
                          tooltip: context.l10n.mangaReaderPageTooltip4,
                          onPressed: () => setState(() => _controls = true),
                          icon: const Icon(
                            Icons.more_horiz,
                            color: Colors.white,
                          ),
                        ),
                      ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

class _PagedPages extends StatefulWidget {
  const _PagedPages({
    required this.count,
    required this.initialPage,
    required this.reverse,
    required this.builder,
    required this.onChanged,
    required this.onTap,
    super.key,
  });
  final int count;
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
    backgroundDecoration: const BoxDecoration(color: Colors.black),
    builder: (context, index) => PhotoViewGalleryPageOptions.customChild(
      child: widget.builder(index),
      childSize: MediaQuery.sizeOf(context),
      initialScale: 1.0,
      minScale: 1.0,
      maxScale: 4.0,
      onTapUp: (_, _, _) => widget.onTap(),
    ),
  );
}

class _ContinuousPages extends StatefulWidget {
  const _ContinuousPages({
    required this.pages,
    required this.initialPage,
    required this.pageBuilder,
    required this.onChanged,
    required this.onTap,
    super.key,
  });
  final MangaPages pages;
  final int initialPage;
  final Widget Function(int) pageBuilder;
  final ValueChanged<int> onChanged;
  final VoidCallback onTap;
  @override
  State<_ContinuousPages> createState() => _ContinuousPagesState();
}

class _ContinuousPagesState extends State<_ContinuousPages> {
  ScrollController? _controller;
  List<double> _offsets = const [];
  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  void _scrolled() {
    final offset = _controller!.offset + 1;
    var lower = 0;
    var upper = _offsets.length - 2;
    while (lower < upper) {
      final middle = (lower + upper + 1) ~/ 2;
      if (_offsets[middle] <= offset) {
        lower = middle;
      } else {
        upper = middle - 1;
      }
    }
    widget.onChanged(lower);
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final heights = [
        for (var index = 0; index < widget.pages.length; index++)
          math.max(
            160.0,
            widget.pages.pages[index]?.size == null
                ? constraints.maxHeight
                : constraints.maxWidth *
                      widget.pages.pages[index]!.size!.height /
                      widget.pages.pages[index]!.size!.width,
          ),
      ];
      _offsets = [0];
      for (final height in heights) {
        _offsets.add(_offsets.last + height);
      }
      _controller ??= ScrollController(
        initialScrollOffset: _offsets[widget.initialPage],
      )..addListener(_scrolled);
      return GestureDetector(
        onTap: widget.onTap,
        child: ListView.builder(
          controller: _controller,
          padding: EdgeInsets.zero,
          itemCount: heights.length + 1,
          itemBuilder: (context, index) => index == heights.length
              ? SizedBox(height: constraints.maxHeight)
              : SizedBox(
                  height: heights[index],
                  child: widget.pageBuilder(index),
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

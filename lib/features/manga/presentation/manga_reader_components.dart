import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../../shared/widgets/app_frosted_modal_surface.dart';
import '../../../shared/widgets/app_glyph.dart';
import '../../../shared/widgets/app_switch.dart';
import '../../../shared/widgets/app_image.dart';
import '../../artworks/domain/artwork_detail.dart';
import '../../artworks/presentation/widgets/artwork_image.dart';
import '../../content_control/application/content_control_providers.dart';
import '../application/manga_reader_scope.dart';
import '../domain/manga_reading.dart';

const mangaBackground = Color(0xff0b0c0e);

TextStyle mangaText(
  double size, {
  Color color = const Color(0xff17181a),
  FontWeight weight = FontWeight.w400,
}) => TextStyle(
  fontFamily: 'Noto Sans SC',
  fontSize: size,
  height: 1.4,
  color: color,
  fontWeight: weight,
);

ThemeData mangaSheetTheme(BuildContext context) => Theme.of(context).copyWith(
  brightness: Brightness.light,
  colorScheme: const ColorScheme.light(
    primary: Color(0xff2f6bff),
    onPrimary: Colors.white,
    surface: Colors.white,
    onSurface: Color(0xff17181a),
    onSurfaceVariant: Color(0xff656d78),
  ),
  textTheme: Theme.of(context).textTheme.apply(
    bodyColor: const Color(0xff17181a),
    displayColor: const Color(0xff17181a),
  ),
);

class MangaReaderScopeGuard extends ConsumerWidget {
  const MangaReaderScopeGuard({
    required this.scope,
    required this.detail,
    required this.child,
    super.key,
  });
  final MangaReaderScope scope;
  final ArtworkDetail detail;
  final Widget child;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (ref.watch(mangaReaderScopeProvider) != scope ||
        ref.watch(artworkContentGateProvider(detail.artwork)) != null) {
      final route = ModalRoute.of(context), nav = Navigator.of(context);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (context.mounted && route?.isActive == true) nav.removeRoute(route!);
      });
      return const SizedBox.shrink();
    }
    return child;
  }
}

class MangaSheet extends StatelessWidget {
  const MangaSheet({
    required this.title,
    required this.subtitle,
    required this.height,
    required this.body,
    this.footer,
    this.maxWidth,
    super.key,
  });
  final String title, subtitle;
  final double height;
  final Widget body;
  final Widget? footer;
  final double? maxWidth;
  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    final extra = math.max(0.0, mq.textScaler.scale(14) - 14) * 12;
    return Theme(
      data: mangaSheetTheme(context),
      child: Padding(
        padding: EdgeInsets.only(bottom: mq.viewInsets.bottom),
        child: AppFrostedModalSurface(
          sheet: true,
          child: SizedBox(
            width: maxWidth,
            height: math.min(
              height + extra,
              mq.size.height - mq.padding.top - mq.viewInsets.bottom,
            ),
            child: Column(
              children: [
                SizedBox(
                  height: 22,
                  child: Center(
                    child: Container(
                      width: 36,
                      height: 4,
                      decoration: BoxDecoration(
                        color: const Color(0xffe6eaf0),
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                ),
                SizedBox(
                  height: 56 + math.max(0, mq.textScaler.scale(24) - 24) * 2.8,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                title,
                                style: mangaText(24, weight: FontWeight.w600),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              Text(
                                subtitle,
                                style: mangaText(
                                  10,
                                  color: const Color(0xff656d78),
                                ),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          key: const ValueKey('manga-sheet-close'),
                          tooltip: context.l10n.readerClose,
                          onPressed: () => Navigator.pop(context),
                          icon: Container(
                            width: 36,
                            height: 36,
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: .65),
                              shape: BoxShape.circle,
                              boxShadow: const [
                                BoxShadow(
                                  color: Color(0x17232d41),
                                  offset: Offset(0, 2),
                                  blurRadius: 6,
                                ),
                              ],
                            ),
                            child: const Center(
                              child: AppGlyphIcon(
                                AppGlyph.close,
                                size: 18,
                                color: Color(0xff656d78),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                Expanded(child: body),
                if (footer != null)
                  Padding(
                    padding: EdgeInsets.fromLTRB(
                      16,
                      4,
                      16,
                      math.max(14, mq.padding.bottom),
                    ),
                    child: footer,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class MangaSettingsSheet extends StatefulWidget {
  const MangaSettingsSheet({
    required this.initial,
    required this.wide,
    required this.onSave,
    super.key,
  });
  final MangaReadingPreferences initial;
  final bool wide;
  final Future<bool> Function(MangaReadingPreferences) onSave;
  @override
  State<MangaSettingsSheet> createState() => _MangaSettingsSheetState();
}

class _MangaSettingsSheetState extends State<MangaSettingsSheet> {
  late MangaReadingPreferences _value = widget.initial;
  bool _busy = false, _failed = false;
  Future<void> _change(MangaReadingPreferences value) async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _failed = false;
    });
    final saved = await widget.onSave(value);
    if (!mounted) return;
    setState(() {
      _busy = false;
      _failed = !saved;
      if (saved) _value = value;
    });
  }

  @override
  Widget build(BuildContext context) {
    final s = context.l10n, p = _value;
    final paired =
        widget.wide && p.doublePage && p.mode != MangaReadingMode.continuous;
    Widget choices<T>(
      String label,
      List<(T, String)> options,
      T selected,
      ValueChanged<T> select, {
      bool Function(T)? enabled,
    }) => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: mangaText(14, weight: FontWeight.w500)),
        const SizedBox(height: 6),
        Row(
          children: [
            for (var i = 0; i < options.length; i++) ...[
              if (i != 0) const SizedBox(width: 8),
              Expanded(
                child: Semantics(
                  selected: selected == options[i].$1,
                  inMutuallyExclusiveGroup: true,
                  child: TextButton(
                    key: ValueKey('manga-option-${options[i].$1}'),
                    style: TextButton.styleFrom(
                      minimumSize: const Size(48, 48),
                      padding: const EdgeInsets.symmetric(horizontal: 3),
                      backgroundColor: selected == options[i].$1
                          ? const Color(0xffeaf0ff)
                          : const Color(0xfff6f7f9),
                      foregroundColor: selected == options[i].$1
                          ? const Color(0xff2f6bff)
                          : const Color(0xff656d78),
                      shape: const StadiumBorder(),
                      textStyle: mangaText(13),
                    ),
                    onPressed: _busy || enabled?.call(options[i].$1) == false
                        ? null
                        : () => select(options[i].$1),
                    child: Text(options[i].$2, textAlign: TextAlign.center),
                  ),
                ),
              ),
            ],
          ],
        ),
      ],
    );
    Widget toggle(
      String key,
      String title,
      String note,
      bool value,
      ValueChanged<bool>? change,
    ) => ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 64),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: mangaText(15)),
                const SizedBox(height: 3),
                Text(
                  note,
                  style: mangaText(12, color: const Color(0xff656d78)),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          AppSwitch(
            key: ValueKey(key),
            value: value,
            semanticLabel: title,
            onChanged: _busy ? null : change,
          ),
        ],
      ),
    );
    return MangaSheet(
      title: s.mangaSettings,
      subtitle: s.mangaSettingsImmediate,
      height: widget.wide ? 550 : 484,
      maxWidth: widget.wide ? 420 : null,
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 34),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            choices(
              s.mangaReadingMode,
              [
                (MangaReadingMode.rightToLeft, s.mangaRightToLeft),
                (MangaReadingMode.leftToRight, s.mangaLeftToRight),
                (MangaReadingMode.continuous, s.mangaContinuous),
              ],
              p.mode,
              (v) => _change(p.copyWith(mode: v)),
            ),
            const SizedBox(height: 12),
            if (widget.wide) ...[
              toggle(
                'manga-double-page',
                s.mangaDoublePage,
                s.mangaContinuousSingle,
                p.doublePage,
                p.mode == MangaReadingMode.continuous
                    ? null
                    : (v) => _change(p.copyWith(doublePage: v)),
              ),
              const SizedBox(height: 12),
            ],
            choices(
              s.mangaImageFit,
              [
                (MangaImageFit.screen, s.mangaFitScreen),
                (MangaImageFit.width, s.mangaFitWidth),
              ],
              paired ? MangaImageFit.screen : p.imageFit,
              (v) => _change(p.copyWith(imageFit: v)),
              enabled: (v) => !paired || v == MangaImageFit.screen,
            ),
            const SizedBox(height: 12),
            toggle(
              'manga-show-page',
              s.mangaShowPage,
              s.mangaShowPageHint,
              p.showPageNumber,
              (v) => _change(p.copyWith(showPageNumber: v)),
            ),
            const SizedBox(height: 12),
            toggle(
              'manga-remember',
              s.mangaRemember,
              s.mangaRememberHint,
              p.rememberPosition,
              (v) => _change(p.copyWith(rememberPosition: v)),
            ),
            const SizedBox(height: 12),
            Text(
              widget.wide ? s.mangaSpreadFitHint : s.mangaFitHint,
              style: mangaText(12, color: const Color(0xff656d78)),
            ),
            if (_busy) const LinearProgressIndicator(),
            if (_failed)
              Text(
                s.mangaSettingsFailed,
                key: const ValueKey('manga-settings-failed'),
                style: mangaText(12, color: const Color(0xffff4d4f)),
              ),
          ],
        ),
      ),
    );
  }
}

class MangaJumpSheet extends StatefulWidget {
  const MangaJumpSheet({
    required this.page,
    required this.count,
    required this.counter,
    super.key,
  });
  final int page, count;
  final String counter;
  @override
  State<MangaJumpSheet> createState() => _MangaJumpSheetState();
}

class _MangaJumpSheetState extends State<MangaJumpSheet> {
  late final _controller = TextEditingController(text: '${widget.page + 1}');
  int? get _index {
    final raw = int.tryParse(_controller.text);
    return raw != null && raw >= 1 && raw <= widget.count ? raw - 1 : null;
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = context.l10n, valid = _index != null;
    return MangaSheet(
      title: s.mangaReaderPageTitle2,
      subtitle: s.mangaCurrentPage(widget.counter),
      height: 299,
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              s.mangaTargetPage,
              style: mangaText(13, color: const Color(0xff656d78)),
            ),
            const SizedBox(height: 8),
            SizedBox(
              height: 48,
              child: TextField(
                key: const ValueKey('manga-page-input'),
                controller: _controller,
                autofocus: true,
                keyboardType: TextInputType.number,
                textInputAction: TextInputAction.done,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                style: mangaText(20),
                onChanged: (_) => setState(() {}),
                onSubmitted: (_) {
                  if (_index != null) Navigator.pop(context, _index);
                },
                decoration: InputDecoration(
                  filled: true,
                  fillColor: const Color(0xfff6f7f9),
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: BorderSide.none,
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: BorderSide.none,
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: BorderSide(
                      color: valid
                          ? const Color(0xff2f6bff)
                          : const Color(0xffff4d4f),
                    ),
                  ),
                  suffixIcon: IconButton(
                    tooltip: s.mangaClearPage,
                    onPressed: () {
                      _controller.clear();
                      setState(() {});
                    },
                    icon: const Icon(Icons.cancel_outlined, size: 16),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              valid
                  ? s.mangaPageRange('${widget.count}')
                  : s.mangaInvalidPage('${widget.count}'),
              key: const ValueKey('manga-page-validation'),
              style: mangaText(
                12,
                color: valid
                    ? const Color(0xff656d78)
                    : const Color(0xffff4d4f),
              ),
            ),
          ],
        ),
      ),
      footer: Row(
        children: [
          SizedBox(
            width: 92,
            child: TextButton(
              style: mangaActionStyle(primary: false),
              onPressed: () => Navigator.pop(context),
              child: Text(s.cancel),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: FilledButton(
              key: const ValueKey('manga-jump-submit'),
              style: mangaActionStyle(primary: true),
              onPressed: valid
                  ? () {
                      final index = _index;
                      if (index != null) Navigator.pop(context, index);
                    }
                  : null,
              child: Text(s.mangaReaderPageChild),
            ),
          ),
        ],
      ),
    );
  }
}

ButtonStyle mangaActionStyle({required bool primary}) => TextButton.styleFrom(
  minimumSize: const Size(48, 48),
  padding: const EdgeInsets.symmetric(horizontal: 8),
  backgroundColor: primary ? const Color(0xff2f6bff) : const Color(0xfff6f7f9),
  foregroundColor: primary ? Colors.white : const Color(0xff17181a),
  disabledBackgroundColor: const Color(0xffedf0f5),
  disabledForegroundColor: const Color(0xff656d78),
  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
  textStyle: mangaText(12, weight: FontWeight.w600),
);

class MangaPageImage extends StatefulWidget {
  const MangaPageImage({
    required this.detail,
    required this.pages,
    required this.index,
    this.thumbnail = false,
    this.continuous = false,
    this.onReady,
    this.overlay,
    super.key,
  });
  final ArtworkDetail detail;
  final MangaPages pages;
  final int index;
  final bool thumbnail;
  final bool continuous;
  final ValueChanged<bool>? onReady;
  final Widget? overlay;
  @override
  State<MangaPageImage> createState() => _MangaPageImageState();
}

class _MangaPageImageState extends State<MangaPageImage> {
  bool? _ready;
  int _reportVersion = 0;
  void _report(bool ready) {
    if (_ready == ready) return;
    _ready = ready;
    final version = ++_reportVersion;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && version == _reportVersion) widget.onReady?.call(ready);
    });
  }

  @override
  Widget build(BuildContext context) {
    final page = widget.pages.pages[widget.index];
    final size = page?.size ?? widget.detail.artwork.size;
    Widget present(
      BuildContext context,
      Widget child,
      AppImagePhase phase,
      VoidCallback? retry,
    ) {
      _report(phase == AppImagePhase.ready);
      if (phase == AppImagePhase.ready) {
        return Stack(
          fit: StackFit.expand,
          children: [child, if (widget.overlay != null) widget.overlay!],
        );
      }
      return MangaPageStatus(
        index: widget.index,
        phase: phase,
        retry: retry,
        compact: widget.thumbnail,
        continuous: widget.continuous,
      );
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final viewport = Size(constraints.maxWidth, constraints.maxHeight);
        final fitted = size == null
            ? viewport
            : applyBoxFit(
                BoxFit.contain,
                Size(size.width.toDouble(), size.height.toDouble()),
                viewport,
              ).destination;
        return Center(
          child: SizedBox(
            width: fitted.width,
            height: fitted.height,
            child: Semantics(
              label: context.l10n.downloadsPageTitle7('${widget.index + 1}'),
              image: true,
              child: page == null
                  ? present(
                      context,
                      const SizedBox.shrink(),
                      AppImagePhase.missing,
                      null,
                    )
                  : ArtworkImage(
                      artwork: widget.detail.artwork,
                      page: page,
                      usage: widget.thumbnail
                          ? ArtworkImageUsage.thumbnail
                          : ArtworkImageUsage.detail,
                      fit: BoxFit.contain,
                      stateBuilder: present,
                    ),
            ),
          ),
        );
      },
    );
  }
}

class MangaPageStatus extends StatelessWidget {
  const MangaPageStatus({
    required this.index,
    required this.phase,
    this.retry,
    this.compact = false,
    this.continuous = false,
    super.key,
  });
  final int index;
  final AppImagePhase phase;
  final VoidCallback? retry;
  final bool compact;
  final bool continuous;
  @override
  Widget build(BuildContext context) {
    final s = context.l10n, number = '${index + 1}';
    final loading =
        phase == AppImagePhase.loading || phase == AppImagePhase.retrying;
    return ColoredBox(
      key: ValueKey('manga-status-$index'),
      color: const Color(0xff191b20),
      child: Stack(
        children: [
          if (!compact)
            Positioned(
              left: 16,
              top: 16,
              child: Text(
                s.downloadsPageTitle7(number),
                style: mangaText(12, color: const Color(0xffaeb5c0)),
              ),
            ),
          Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(12),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (loading)
                    SizedBox.square(
                      dimension: compact ? 20 : 28,
                      child: const CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Color(0xff2f6bff),
                      ),
                    )
                  else
                    Icon(
                      Icons.image_not_supported_outlined,
                      size: compact ? 20 : 28,
                      color: const Color(0xffaeb5c0),
                    ),
                  if (!compact) ...[
                    const SizedBox(height: 12),
                    Text(
                      loading
                          ? s.mangaPageLoading(number)
                          : phase == AppImagePhase.missing
                          ? s.artworkViewerPagePageOptions(number)
                          : s.mangaPageFailed(number),
                      textAlign: TextAlign.center,
                      style: mangaText(
                        15,
                        color: Colors.white,
                        weight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      continuous ? s.mangaKeepScrolling : s.mangaKeepReading,
                      textAlign: TextAlign.center,
                      style: mangaText(12, color: const Color(0xffb7bdc7)),
                    ),
                  ],
                  if (retry != null) ...[
                    const SizedBox(height: 12),
                    SizedBox(
                      width: compact ? null : 160,
                      height: 48,
                      child: TextButton(
                        key: ValueKey('manga-retry-$index'),
                        onPressed: retry,
                        style: TextButton.styleFrom(
                          backgroundColor: const Color(0xff30343d),
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                            side: const BorderSide(color: Color(0x1fffffff)),
                          ),
                        ),
                        child: Text(
                          s.mangaRetryPage,
                          style: mangaText(
                            14,
                            color: Colors.white,
                            weight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class MangaOverviewGrid extends StatefulWidget {
  const MangaOverviewGrid({
    required this.detail,
    required this.pages,
    required this.page,
    super.key,
  });
  final ArtworkDetail detail;
  final MangaPages pages;
  final int page;
  @override
  State<MangaOverviewGrid> createState() => _MangaOverviewGridState();
}

class _MangaOverviewGridState extends State<MangaOverviewGrid> {
  ScrollController? _controller;
  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final width = (constraints.maxWidth - 48) / 2;
      final tileHeight = width * 218 / 171 + 30;
      return GridView.builder(
        key: const ValueKey('manga-overview-grid'),
        controller: _controller ??= ScrollController(
          initialScrollOffset: (widget.page ~/ 2) * (tileHeight + 12),
        ),
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 34),
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          crossAxisSpacing: 16,
          mainAxisSpacing: 12,
          mainAxisExtent: tileHeight,
        ),
        itemCount: widget.pages.length,
        itemBuilder: (context, index) => Semantics(
          selected: index == widget.page,
          child: InkWell(
            key: ValueKey('manga-index-$index'),
            onTap: () => Navigator.pop(context, index),
            child: Column(
              children: [
                Expanded(
                  child: Container(
                    decoration: BoxDecoration(
                      color: index == widget.page
                          ? const Color(0xffeaf0ff)
                          : const Color(0xfff6f7f9),
                      border: Border.all(
                        color: index == widget.page
                            ? const Color(0xff2f6bff)
                            : Colors.transparent,
                        width: 2,
                      ),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: MangaPageImage(
                      detail: widget.detail,
                      pages: widget.pages,
                      index: index,
                      thumbnail: true,
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  index == widget.page
                      ? context.l10n.mangaCurrentThumbnail('${index + 1}')
                      : '${index + 1}',
                  style: mangaText(
                    12,
                    color: index == widget.page
                        ? const Color(0xff2f6bff)
                        : const Color(0xff656d78),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    },
  );
}

import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../../app/theme/app_theme.dart';
import '../../../shared/theme/app_press.dart';
import '../../../shared/widgets/app_frosted_modal_surface.dart';
import '../../../shared/widgets/app_sheet_close_button.dart';
import '../../../shared/widgets/app_switch.dart';
import '../../../shared/widgets/app_image.dart';
import '../../artworks/domain/artwork_detail.dart';
import '../../artworks/presentation/widgets/artwork_image.dart';
import '../../content_control/application/content_control_providers.dart';
import '../application/manga_reader_scope.dart';
import '../domain/manga_reading.dart';
import 'manga_status_icon.dart';

const mangaBackground = Color(0xff0b0c0e);

/// The image stage stays dark. Sheets follow the app theme and accent.
extension MangaReaderStyle on BuildContext {
  bool get mangaDark => Theme.of(this).brightness == Brightness.dark;
  AppActionColors get mangaActions => AppActionColors.of(this);
  Color get mangaAccent =>
      mangaDark && mangaActions.fill == AppActionColors.dark.fill
      ? mangaActions.onSoft
      : Theme.of(this).colorScheme.primary;
  Color get mangaInk => mangaDark ? AppColors.commentDarkText : AppColors.ink;
  Color get mangaSecondary =>
      mangaDark ? AppColors.commentDarkTextSecondary : AppColors.secondary;
  Color get mangaMuted =>
      AppColors.commentMutedIconFor(Theme.of(this).brightness);
  Color get mangaCard =>
      mangaDark ? AppColors.commentDarkSurface : const Color(0xfff6f7f9);
  Color get mangaDisabled =>
      mangaDark ? AppColors.commentDarkRaisedSurface : const Color(0xffedf0f5);
  Color get mangaError =>
      mangaDark ? const Color(0xffff858c) : const Color(0xffff4d4f);

  TextStyle mangaText(
    double size, {
    Color? color,
    FontWeight weight = FontWeight.w400,
  }) => TextStyle(
    fontFamily: 'Noto Sans SC',
    fontSize: size,
    height: 1.4,
    color: color ?? mangaInk,
    fontWeight: weight,
  );

  ButtonStyle mangaChoice(
    bool selected, {
    double size = 11,
    EdgeInsetsGeometry? padding,
  }) => TextButton.styleFrom(
    minimumSize: const Size(48, 48),
    padding: padding,
    backgroundColor: selected ? mangaActions.soft : mangaCard,
    foregroundColor: selected ? mangaActions.onSoft : mangaSecondary,
    disabledBackgroundColor: mangaDark
        ? mangaDisabled.withValues(alpha: .55)
        : mangaCard.withValues(alpha: .55),
    disabledForegroundColor: mangaSecondary.withValues(alpha: .5),
    side: selected && mangaDark
        ? BorderSide(color: mangaActions.onSoft)
        : BorderSide.none,
    shape: const StadiumBorder(),
    textStyle: mangaText(
      size,
      weight: selected ? FontWeight.w600 : FontWeight.w400,
    ).copyWith(height: size == 13 ? 19 / 13 : 16 / 11),
  ).withoutPressOverlay();
}

ThemeData mangaSheetTheme(BuildContext context) {
  final theme = Theme.of(context);
  if (!context.mangaDark) return theme;
  return theme.copyWith(
    colorScheme: theme.colorScheme.copyWith(
      onSurface: context.mangaInk,
      onSurfaceVariant: context.mangaSecondary,
      surfaceContainerHighest: AppColors.commentDarkBorder,
    ),
    textTheme: theme.textTheme.apply(
      bodyColor: context.mangaInk,
      displayColor: context.mangaInk,
    ),
  );
}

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
    this.headerActions,
    this.maxWidth,
    this.overviewStyle = false,
    this.compactHeader = false,
    this.onClose,
    super.key,
  });
  final String title, subtitle;
  final double height;
  final Widget body;
  final Widget? footer;
  final Widget? headerActions;
  final double? maxWidth;
  final bool overviewStyle;
  final bool compactHeader;
  final VoidCallback? onClose;
  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    final separateActions =
        headerActions != null && mq.size.width < 176 + mq.textScaler.scale(170);
    final fittedHeader = overviewStyle || compactHeader || separateActions;
    final extra = math.max(0.0, mq.textScaler.scale(14) - 14) * 12;
    final subtitleText = Text(
      subtitle,
      key: const ValueKey('manga-sheet-subtitle'),
      style: context.mangaText(10, color: context.mangaSecondary),
      maxLines: headerActions == null || separateActions ? 2 : 1,
      overflow: headerActions == null || separateActions
          ? TextOverflow.ellipsis
          : TextOverflow.clip,
    );
    return Theme(
      data: mangaSheetTheme(context),
      child: Padding(
        padding: EdgeInsets.only(bottom: mq.viewInsets.bottom),
        child: AppFrostedModalSurface(
          sheet: true,
          elevatedFrost: true,
          child: SizedBox(
            key: const ValueKey('manga-sheet-surface'),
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
                      key: const ValueKey('manga-sheet-grabber'),
                      width: 36,
                      height: 4,
                      decoration: BoxDecoration(
                        color: context.mangaDark
                            ? AppColors.commentDarkBorder
                            : AppColors.line,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                ),
                ConstrainedBox(
                  key: const ValueKey('manga-sheet-header'),
                  constraints: BoxConstraints(
                    minHeight: fittedHeader
                        ? 56
                        : 56 + math.max(0, mq.textScaler.scale(24) - 24) * 2.8,
                    maxHeight: fittedHeader
                        ? double.infinity
                        : 56 + math.max(0, mq.textScaler.scale(24) - 24) * 2.8,
                  ),
                  child: Padding(
                    padding: EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: fittedHeader ? 2.5 : 0,
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Text(
                                    title,
                                    key: const ValueKey('manga-sheet-title'),
                                    style: context
                                        .mangaText(24, weight: FontWeight.w600)
                                        .copyWith(
                                          height: fittedHeader ? 35 / 24 : null,
                                        ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  if (fittedHeader && !separateActions)
                                    const SizedBox(height: 2),
                                  if (headerActions == null)
                                    subtitleText
                                  else if (!separateActions)
                                    FittedBox(
                                      fit: BoxFit.scaleDown,
                                      alignment: Alignment.centerLeft,
                                      child: subtitleText,
                                    ),
                                ],
                              ),
                            ),
                            if (!separateActions) ?headerActions,
                            AppSheetCloseButton(
                              elevatedFrost: true,
                              buttonKey: const ValueKey('manga-sheet-close'),
                              tooltip: context.l10n.readerClose,
                              onPressed: () {
                                if (context.mounted &&
                                    ModalRoute.of(context)?.isCurrent == true) {
                                  if (onClose != null) {
                                    onClose!();
                                  } else {
                                    Navigator.pop(context);
                                  }
                                }
                              },
                            ),
                          ],
                        ),
                        if (separateActions)
                          Row(
                            children: [
                              Expanded(child: subtitleText),
                              ?headerActions,
                            ],
                          ),
                      ],
                    ),
                  ),
                ),
                Expanded(
                  child: KeyedSubtree(
                    key: const ValueKey('manga-sheet-body'),
                    child: body,
                  ),
                ),
                if (footer != null)
                  Padding(
                    key: const ValueKey('manga-sheet-footer'),
                    padding: EdgeInsets.fromLTRB(
                      16,
                      4,
                      16,
                      math.max(overviewStyle ? 35 : 14, mq.padding.bottom),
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
    this.canInteract,
    super.key,
  });
  final MangaReadingPreferences initial;
  final bool wide;
  final Future<bool> Function(MangaReadingPreferences) onSave;
  final bool Function()? canInteract;
  @override
  State<MangaSettingsSheet> createState() => _MangaSettingsSheetState();
}

class _MangaSettingsSheetState extends State<MangaSettingsSheet> {
  late MangaReadingPreferences _value = widget.initial;
  bool _busy = false, _failed = false, _closed = false;
  int _revision = 0;
  bool get _usable =>
      mounted &&
      !_closed &&
      (widget.canInteract?.call() ?? true) &&
      ModalRoute.of(context)?.isCurrent == true;

  void _close() {
    if (!_usable) return;
    _closed = true;
    _revision++;
    Navigator.pop(context);
  }

  @override
  void didUpdateWidget(covariant MangaSettingsSheet oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.wide != widget.wide) _revision++;
  }

  Future<void> _change(MangaReadingPreferences value, int revision) async {
    if (!_usable || _busy || revision != _revision) return;
    if (value.mode == _value.mode &&
        value.imageFit == _value.imageFit &&
        value.doublePage == _value.doublePage &&
        value.showPageNumber == _value.showPageNumber &&
        value.rememberPosition == _value.rememberPosition) {
      return;
    }
    _revision++;
    setState(() {
      _busy = true;
      _failed = false;
    });
    var saved = false;
    try {
      saved = await widget.onSave(value);
    } catch (_) {
      // Keep the confirmed selection and allow an explicit retry.
    }
    if (!mounted || _closed || !(widget.canInteract?.call() ?? true)) return;
    setState(() {
      _busy = false;
      _failed = !saved;
      if (saved) _value = value;
    });
  }

  @override
  Widget build(BuildContext context) {
    final s = context.l10n, p = _value;
    final revision = _revision;
    final paired =
        widget.wide && p.doublePage && p.mode != MangaReadingMode.continuous;
    Widget choices<T>(
      String key,
      String label,
      List<(T, String)> options,
      T selected,
      ValueChanged<T> select, {
      bool Function(T)? enabled,
    }) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          label,
          key: ValueKey('$key-title'),
          style: context
              .mangaText(14, weight: FontWeight.w500)
              .copyWith(height: 1.5),
        ),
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
                    style: context.mangaChoice(
                      selected == options[i].$1,
                      size: 13,
                      padding: const EdgeInsets.symmetric(horizontal: 3),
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
      key: ValueKey('$key-row'),
      constraints: const BoxConstraints(minHeight: 64),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  title,
                  key: ValueKey('$key-title'),
                  style: context.mangaText(15).copyWith(height: 23 / 15),
                ),
                const SizedBox(height: 3),
                Text(
                  note,
                  key: ValueKey('$key-note'),
                  style: context
                      .mangaText(12, color: context.mangaSecondary)
                      .copyWith(height: 1.5),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Theme(
            data: Theme.of(context).copyWith(
              colorScheme: Theme.of(context).colorScheme.copyWith(
                primary: context.mangaActions.fill,
                onPrimary: context.mangaActions.onFill,
                surfaceContainerHighest: AppColors.commentDarkBorder,
              ),
            ),
            child: AppSwitch(
              key: ValueKey(key),
              value: value,
              inactiveBorder: context.mangaDark
                  ? AppColors.commentDarkTextMuted
                  : null,
              semanticLabel: title,
              onChanged: _busy ? null : change,
            ),
          ),
        ],
      ),
    );
    return MangaSheet(
      title: s.mangaSettings,
      compactHeader: true,
      onClose: _close,
      subtitle: widget.wide
          ? s.mangaWideSettingsImmediate
          : s.mangaSettingsImmediate,
      height: widget.wide ? 550 : 484,
      maxWidth: widget.wide ? 420 : null,
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 34),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            choices(
              'manga-mode',
              s.mangaReadingMode,
              [
                (MangaReadingMode.rightToLeft, s.mangaRightToLeft),
                (MangaReadingMode.leftToRight, s.mangaLeftToRight),
                (MangaReadingMode.continuous, s.mangaContinuous),
              ],
              p.mode,
              (v) => _change(p.copyWith(mode: v), revision),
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
                    : (v) => _change(p.copyWith(doublePage: v), revision),
              ),
              const SizedBox(height: 12),
            ],
            choices(
              'manga-fit',
              s.mangaImageFit,
              [
                (MangaImageFit.screen, s.mangaFitScreen),
                (MangaImageFit.width, s.mangaFitWidth),
              ],
              paired ? MangaImageFit.screen : p.imageFit,
              (v) => _change(p.copyWith(imageFit: v), revision),
              enabled: (v) => !paired || v == MangaImageFit.screen,
            ),
            const SizedBox(height: 12),
            toggle(
              'manga-show-page',
              s.mangaShowPage,
              s.mangaShowPageHint,
              p.showPageNumber,
              (v) => _change(p.copyWith(showPageNumber: v), revision),
            ),
            const SizedBox(height: 12),
            toggle(
              'manga-remember',
              s.mangaRemember,
              s.mangaRememberHint,
              p.rememberPosition,
              (v) => _change(p.copyWith(rememberPosition: v), revision),
            ),
            const SizedBox(height: 12),
            Text(
              widget.wide ? s.mangaSpreadFitHint : s.mangaFitHint,
              key: const ValueKey('manga-settings-note'),
              style: context
                  .mangaText(12, color: context.mangaSecondary)
                  .copyWith(height: 1.6),
            ),
            if (_busy) const LinearProgressIndicator(),
            if (_failed)
              Text(
                s.mangaSettingsFailed,
                key: const ValueKey('manga-settings-failed'),
                style: context.mangaText(12, color: context.mangaError),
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
    this.totalKnown = true,
    this.canInteract,
    super.key,
  });
  final int page, count;
  final String counter;
  final bool totalKnown;
  final bool Function()? canInteract;
  @override
  State<MangaJumpSheet> createState() => _MangaJumpSheetState();
}

class _MangaJumpSheetState extends State<MangaJumpSheet> {
  late final _controller = TextEditingController(text: '${widget.page + 1}');
  bool _closed = false;
  int _revision = 0;
  bool get _usable =>
      mounted &&
      !_closed &&
      (widget.canInteract?.call() ?? true) &&
      ModalRoute.of(context)?.isCurrent == true;

  void _close() {
    if (!_usable) return;
    _closed = true;
    Navigator.pop(context);
  }

  void _submit(int revision) {
    if (!_usable || revision != _revision) return;
    final index = _index;
    if (index == null) return;
    _closed = true;
    Navigator.pop(context, index);
  }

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
    final revision = _revision;
    return MangaSheet(
      title: s.mangaReaderPageTitle2,
      compactHeader: true,
      onClose: _close,
      subtitle: s.mangaCurrentPage(widget.counter),
      height: 299,
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              s.mangaTargetPage,
              key: const ValueKey('manga-page-label'),
              style: context
                  .mangaText(13, color: context.mangaSecondary)
                  .copyWith(height: 19 / 13),
            ),
            const SizedBox(height: 8),
            SizedBox(
              height: math.max(
                48,
                MediaQuery.textScalerOf(context).scale(24) + 24,
              ),
              child: TextField(
                key: const ValueKey('manga-page-input'),
                controller: _controller,
                autofocus: true,
                keyboardType: TextInputType.number,
                textInputAction: TextInputAction.done,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                style: context
                    .mangaText(20)
                    .copyWith(
                      fontFamily: 'Inter',
                      fontFamilyFallback: const ['Noto Sans SC'],
                      height: 1.2,
                    ),
                onChanged: (_) {
                  if (_usable) setState(() => _revision++);
                },
                onSubmitted: (text) {
                  // The IME can submit its new value before the next build.
                  if (_usable && text == _controller.text) _submit(_revision);
                },
                decoration: InputDecoration(
                  isDense: true,
                  hintText: s.mangaTargetPage,
                  hintStyle: context
                      .mangaText(20, color: context.mangaSecondary)
                      .copyWith(height: 1.2),
                  filled: true,
                  fillColor: context.mangaDark
                      ? AppColors.commentInputDarkBackground
                      : context.mangaCard,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 12,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: BorderSide.none,
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: BorderSide(
                      width: 1.5,
                      color: valid ? context.mangaAccent : context.mangaError,
                    ),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: BorderSide(
                      width: 1.5,
                      color: valid ? context.mangaAccent : context.mangaError,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              valid
                  ? (widget.totalKnown
                        ? s.mangaPageRange('${widget.count}')
                        : s.mangaAvailablePageRange('${widget.count}'))
                  : s.mangaInvalidPage('${widget.count}'),
              key: const ValueKey('manga-page-validation'),
              style: context
                  .mangaText(
                    12,
                    color: valid ? context.mangaSecondary : context.mangaError,
                  )
                  .copyWith(height: 17 / 12),
            ),
          ],
        ),
      ),
      footer: Row(
        children: [
          SizedBox(
            width: 92,
            child: TextButton(
              key: const ValueKey('manga-jump-cancel'),
              style: mangaActionStyle(context, primary: false),
              onPressed: _close,
              child: Text(s.cancel),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: FilledButton(
              key: const ValueKey('manga-jump-submit'),
              style: mangaActionStyle(context, primary: true),
              onPressed: valid ? () => _submit(revision) : null,
              child: Text(
                valid
                    ? s.mangaJumpToPage('${_index! + 1}')
                    : s.mangaReaderPageChild,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

ButtonStyle mangaActionStyle(BuildContext context, {required bool primary}) =>
    TextButton.styleFrom(
      minimumSize: const Size(48, 48),
      padding: const EdgeInsets.symmetric(horizontal: 8),
      backgroundColor: primary ? context.mangaActions.fill : context.mangaCard,
      foregroundColor: primary ? context.mangaActions.onFill : context.mangaInk,
      disabledBackgroundColor: context.mangaDisabled,
      disabledForegroundColor: context.mangaSecondary,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      textStyle: context.mangaText(12, weight: FontWeight.w600),
    ).withoutPressOverlay();

class MangaPageImage extends StatefulWidget {
  const MangaPageImage({
    required this.detail,
    required this.pages,
    required this.index,
    this.thumbnail = false,
    this.continuous = false,
    this.onReady,
    this.canRetry,
    this.statusOcclusion = EdgeInsets.zero,
    this.topAligned = false,
    this.showPageLabel = true,
    this.overlay,
    super.key,
  });
  final ArtworkDetail detail;
  final MangaPages pages;
  final int index;
  final bool thumbnail;
  final bool continuous;
  final ValueChanged<bool>? onReady;
  final bool Function()? canRetry;
  // Reader controls only constrain status content, never the image or its zoom.
  final EdgeInsets statusOcclusion;
  final bool topAligned;
  final bool showPageLabel;
  final Widget? overlay;
  @override
  State<MangaPageImage> createState() => _MangaPageImageState();
}

class _MangaPageImageState extends State<MangaPageImage> {
  bool? _ready;
  int _reportVersion = 0;
  int _presentationRevision = 0;

  @override
  void didUpdateWidget(MangaPageImage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.detail != widget.detail ||
        oldWidget.pages != widget.pages ||
        oldWidget.index != widget.index) {
      _ready = null;
      _reportVersion++;
      _presentationRevision++;
    }
  }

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
    var statusPadding = EdgeInsets.zero;
    Widget present(
      BuildContext context,
      Widget child,
      AppImagePhase phase,
      VoidCallback? retry,
    ) {
      final revision = ++_presentationRevision;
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
        retry: retry == null
            ? null
            : () {
                if (!mounted ||
                    revision != _presentationRevision ||
                    !(widget.canRetry?.call() ?? true) ||
                    ModalRoute.of(context)?.isCurrent != true) {
                  return;
                }
                _presentationRevision++;
                retry();
              },
        compact: widget.thumbnail,
        continuous: widget.continuous,
        contentPadding: statusPadding,
        showPageLabel: widget.showPageLabel,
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
        if (widget.statusOcclusion != EdgeInsets.zero) {
          final height = MediaQuery.sizeOf(context).height;
          final origin = widget.topAligned ? 0.0 : (height - fitted.height) / 2;
          statusPadding = EdgeInsets.only(
            top: (widget.statusOcclusion.top - origin).clamp(0, fitted.height),
            bottom:
                (origin +
                        fitted.height -
                        height +
                        widget.statusOcclusion.bottom)
                    .clamp(0, fitted.height),
          );
        }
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
    this.contentPadding = EdgeInsets.zero,
    this.showPageLabel = true,
    super.key,
  });
  final int index;
  final AppImagePhase phase;
  final VoidCallback? retry;
  final bool compact;
  final bool continuous;
  final EdgeInsets contentPadding;
  final bool showPageLabel;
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
          if (!compact && showPageLabel && contentPadding.top == 0)
            Positioned(
              left: 16,
              top: 16,
              child: Text(
                s.downloadsPageTitle7(number),
                key: ValueKey('manga-status-page-$index'),
                style: context
                    .mangaText(
                      12,
                      color: context.mangaDark
                          ? AppColors.commentDarkTextMuted
                          : const Color(0xffaeb5c0),
                    )
                    .copyWith(height: 17 / 12),
              ),
            ),
          Padding(
            padding: contentPadding,
            child: Center(
              child: SingleChildScrollView(
                key: ValueKey('manga-status-scroll-$index'),
                padding: compact
                    ? const EdgeInsets.all(12)
                    : EdgeInsets.symmetric(
                        horizontal: 32,
                        vertical: contentPadding == EdgeInsets.zero ? 24 : 0,
                      ),
                child: Column(
                  key: ValueKey('manga-status-content-$index'),
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    MangaStatusIcon(
                      key: ValueKey('manga-status-icon-$index'),
                      loading: loading,
                      size: compact ? 20 : 28,
                    ),
                    if (!compact) ...[
                      const SizedBox(height: 12),
                      Text(
                        key: ValueKey('manga-status-title-$index'),
                        loading
                            ? s.mangaPageLoading(number)
                            : phase == AppImagePhase.missing
                            ? s.artworkViewerPagePageOptions(number)
                            : s.mangaPageFailed(number),
                        textAlign: TextAlign.center,
                        style: context
                            .mangaText(
                              15,
                              color: Colors.white,
                              weight: FontWeight.w500,
                            )
                            .copyWith(height: 22 / 15),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        continuous ? s.mangaKeepScrolling : s.mangaKeepReading,
                        key: ValueKey('manga-status-note-$index'),
                        textAlign: TextAlign.center,
                        style: context
                            .mangaText(12, color: const Color(0xffb7bdc7))
                            .copyWith(height: 17 / 12),
                      ),
                    ],
                    if (retry != null) ...[
                      const SizedBox(height: 12),
                      SizedBox(
                        width: compact ? null : 160,
                        child: TextButton(
                          key: ValueKey('manga-retry-$index'),
                          onPressed: retry,
                          style: TextButton.styleFrom(
                            minimumSize: const Size(48, 48),
                            padding: const EdgeInsets.symmetric(horizontal: 8),
                            backgroundColor: const Color(0xff30343d),
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                              side: const BorderSide(color: Color(0x1fffffff)),
                            ),
                          ).withoutPressOverlay(),
                          child: Text(
                            s.mangaRetryPage,
                            key: ValueKey('manga-retry-label-$index'),
                            style: context
                                .mangaText(
                                  14,
                                  color: Colors.white,
                                  weight: FontWeight.w600,
                                )
                                .copyWith(height: 20 / 14),
                          ),
                        ),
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

class MangaOverviewGrid extends StatefulWidget {
  const MangaOverviewGrid({
    required this.detail,
    required this.pages,
    required this.page,
    required this.canSelect,
    super.key,
  });
  final ArtworkDetail detail;
  final MangaPages pages;
  final int page;
  final bool Function() canSelect;
  @override
  State<MangaOverviewGrid> createState() => _MangaOverviewGridState();
}

class _MangaOverviewGridState extends State<MangaOverviewGrid> {
  ScrollController? _controller;
  Object? _geometry;
  bool _selected = false;

  void _select(int index) {
    if (!mounted ||
        _selected ||
        !widget.canSelect() ||
        ModalRoute.of(context)?.isCurrent != true) {
      return;
    }
    _selected = true;
    Navigator.pop(context, index);
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final width = (constraints.maxWidth - 48) / 2;
      final labelHeight = MediaQuery.textScalerOf(context).scale(17);
      final imageHeight = math.min(
        width * 218 / 171,
        math.max(48.0, constraints.maxHeight - labelHeight - 37),
      );
      final tileHeight = imageHeight + labelHeight + 13;
      final rows = (widget.pages.length / 2).ceil();
      final maximumOffset = math.max(
        0.0,
        rows * (tileHeight + 12) + 12 - constraints.maxHeight,
      );
      final geometry = (constraints.biggest, labelHeight);
      final offset = math.min(
        (widget.page ~/ 2) * (tileHeight + 12),
        maximumOffset,
      );
      if (_geometry != geometry) {
        _geometry = geometry;
        if (_controller != null) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted && _geometry == geometry && _controller!.hasClients) {
              _controller!.jumpTo(
                offset.clamp(0.0, _controller!.position.maxScrollExtent),
              );
            }
          });
        }
      }
      return GridView.builder(
        key: const ValueKey('manga-overview-grid'),
        controller: _controller ??= ScrollController(
          initialScrollOffset: offset,
        ),
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          crossAxisSpacing: 16,
          mainAxisSpacing: 12,
          mainAxisExtent: tileHeight,
        ),
        itemCount: widget.pages.length,
        itemBuilder: (context, index) => Semantics(
          button: true,
          selected: index == widget.page,
          child: InkWell(
            key: ValueKey('manga-index-$index'),
            onTap: () => _select(index),
            child: Column(
              children: [
                SizedBox(
                  height: imageHeight,
                  width: width,
                  child: Container(
                    key: ValueKey('manga-thumbnail-$index'),
                    decoration: BoxDecoration(
                      color: index == widget.page
                          ? context.mangaActions.soft
                          : context.mangaDark
                          ? AppColors.commentDarkBackground
                          : Colors.white,
                      border: Border.all(
                        color: index == widget.page
                            ? context.mangaActions.onSoft
                            : context.mangaDark
                            ? AppColors.commentDarkBorder
                            : AppColors.line,
                        width: index == widget.page ? 2 : 1,
                      ),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: MangaPageImage(
                      detail: widget.detail,
                      pages: widget.pages,
                      index: index,
                      thumbnail: true,
                      canRetry: () =>
                          mounted && !_selected && widget.canSelect(),
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  index == widget.page
                      ? context.l10n.mangaCurrentThumbnail('${index + 1}')
                      : '${index + 1}',
                  key: ValueKey('manga-thumbnail-label-$index'),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: context
                      .mangaText(
                        12,
                        weight: index == widget.page
                            ? FontWeight.w600
                            : FontWeight.w400,
                        color: index == widget.page
                            ? context.mangaActions.onSoft
                            : context.mangaSecondary,
                      )
                      .copyWith(height: 17 / 12),
                ),
              ],
            ),
          ),
        ),
      );
    },
  );
}

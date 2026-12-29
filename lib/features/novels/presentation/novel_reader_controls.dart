import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../../app/theme/app_theme.dart';
import '../../../shared/theme/app_press.dart';
import '../../../shared/theme/app_surfaces.dart';
import '../../../shared/widgets/app_frosted_modal_surface.dart';
import '../../../shared/widgets/app_glyph.dart';
import '../../../shared/widgets/app_sheet_close_button.dart';
import '../../../shared/widgets/reader_progress_track.dart';
import '../application/novel_reader_scope.dart';
import '../application/novel_reading_providers.dart';
import '../application/novel_providers.dart';
import '../domain/novel.dart';
import '../domain/novel_reading.dart';
import 'novel_widgets.dart';

Color novelReaderBackground(NovelTheme theme) => switch (theme) {
  NovelTheme.paper => const Color(0xffffffff),
  NovelTheme.gray => const Color(0xfff6f7f9),
  NovelTheme.sepia => const Color(0xffeee2c9),
  NovelTheme.night => const Color(0xff0b0c0e),
};
ThemeData novelReaderTheme(
  BuildContext context,
  NovelTheme theme, {
  bool statusPage = false,
}) {
  final base = Theme.of(context);
  final night = theme == NovelTheme.night;
  final dark =
      night ||
      (theme == NovelTheme.paper && base.brightness == Brightness.dark);
  final ink = night
      ? const Color(0xffe7e9ed)
      : dark
      ? AppColors.commentDarkText
      : AppColors.ink;
  final muted = night
      ? const Color(0xffadb4bf)
      : dark
      ? AppColors.commentDarkTextSecondary
      : AppColors.secondary;
  final background = dark && !night
      ? (statusPage ? AppColors.darkBackground : AppColors.commentDarkSurface)
      : novelReaderBackground(theme);
  final actions = dark == (base.brightness == Brightness.dark)
      ? AppActionColors.of(context)
      : dark
      ? AppActionColors.dark
      : AppActionColors.light;
  final colors = base.colorScheme.copyWith(
    brightness: dark ? Brightness.dark : Brightness.light,
    primary: actions.onSoft,
    onPrimary: actions.onFill,
    surface: background,
    onSurface: ink,
    onSurfaceVariant: muted,
    outlineVariant: dark ? AppColors.commentDarkBorder : AppColors.line,
    surfaceContainerLow: dark
        ? AppColors.commentDarkSurface
        : const Color(0xfff6f7f9),
    surfaceContainerHighest: dark
        ? AppColors.commentDarkRaisedSurface
        : const Color(0xffedf0f5),
  );
  return base.copyWith(
    scaffoldBackgroundColor: background,
    disabledColor: muted.withValues(alpha: .55),
    filledButtonTheme: FilledButtonThemeData(
      style: (base.filledButtonTheme.style ?? const ButtonStyle()).merge(
        FilledButton.styleFrom(
          backgroundColor: actions.fill,
          foregroundColor: actions.onFill,
        ),
      ),
    ),
    colorScheme: colors,
    extensions: [
      ...base.extensions.values.where(
        (extension) =>
            extension is! AppSurfaces && extension is! AppActionColors,
      ),
      actions,
      if (dark)
        AppSurfaces.fromScheme(colors).copyWith(panel: AppSurfaces.darkGlass)
      else
        AppSurfaces.fromScheme(colors),
    ],
    appBarTheme: base.appBarTheme.copyWith(
      backgroundColor: background,
      foregroundColor: ink,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
    ),
    textTheme: base.textTheme.apply(bodyColor: ink, displayColor: ink),
  );
}

TextStyle readerText(
  BuildContext c,
  double size, {
  bool secondary = false,
  FontWeight weight = FontWeight.w400,
}) => Theme.of(c).textTheme.bodySmall!.copyWith(
  fontSize: size,
  height: 1.4,
  fontWeight: weight,
  color: secondary
      ? Theme.of(c).colorScheme.onSurfaceVariant
      : Theme.of(c).colorScheme.onSurface,
);

List<int> novelDirectoryAnchors(NovelDocument document) => [
  0,
  for (var i = 1; i < document.blocks.length; i++)
    if (document.blocks[i].kind == NovelBlockKind.heading ||
        document.blocks[i].kind == NovelBlockKind.pageBreak)
      i,
];
int novelDirectoryIndex(List<int> anchors, int block) =>
    anchors.lastIndexWhere((i) => i <= block).clamp(0, anchors.length - 1);

class NovelReaderScopeGuard extends ConsumerWidget {
  const NovelReaderScopeGuard({
    required this.scope,
    required this.novel,
    required this.child,
    super.key,
  });
  final NovelReaderScope scope;
  final Novel novel;
  final Widget child;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final valid =
        ref.watch(novelReaderScopeProvider) == scope &&
        ref.watch(novelGateProvider(novel)) == null;
    if (!valid) {
      final route = ModalRoute.of(context), nav = Navigator.of(context);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (context.mounted && route?.isActive == true) nav.removeRoute(route!);
      });
      return const SizedBox.shrink();
    }
    return child;
  }
}

class ReaderSheet extends StatelessWidget {
  const ReaderSheet({
    required this.title,
    required this.subtitle,
    required this.body,
    required this.footer,
    required this.height,
    this.refined = false,
    this.onClose,
    super.key,
  });
  final String title, subtitle;
  final Widget body, footer;
  final double height;
  final bool refined;
  final VoidCallback? onClose;
  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    final enlarged = mq.textScaler.scale(12) > 18;
    return Padding(
      padding: EdgeInsets.only(bottom: mq.viewInsets.bottom),
      child: AppFrostedModalSurface(
        key: const ValueKey('reader-sheet-surface'),
        sheet: true,
        elevatedFrost: true,
        child: SizedBox(
          height: math.min(
            height + (enlarged ? 130 : 0),
            math.max(
              160,
              mq.size.height - mq.padding.top - mq.viewInsets.bottom,
            ),
          ),
          child: Column(
            children: [
              SizedBox(
                key: const ValueKey('reader-sheet-grabber-slot'),
                height: 22,
                child: Center(
                  child: Container(
                    key: const ValueKey('reader-sheet-grabber'),
                    width: 36,
                    height: 4,
                    decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.outlineVariant,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
              ),
              if (refined)
                _ReaderSheetHeader(
                  title: title,
                  subtitle: subtitle,
                  onClose: onClose,
                )
              else ...[
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              title,
                              style: readerText(
                                context,
                                24,
                                weight: FontWeight.w400,
                              ),
                            ),
                            Text(
                              subtitle,
                              style: readerText(context, 10, secondary: true),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        key: const ValueKey('reader-sheet-close'),
                        tooltip: context.l10n.readerClose,
                        onPressed:
                            onClose ??
                            () {
                              if (context.mounted &&
                                  ModalRoute.of(context)?.isCurrent == true) {
                                Navigator.pop(context);
                              }
                            },
                        icon: const AppGlyphIcon(AppGlyph.close, size: 18),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 4),
              ],
              Expanded(
                child: SizedBox(
                  key: const ValueKey('reader-sheet-body'),
                  width: double.infinity,
                  child: body,
                ),
              ),
              Padding(
                key: const ValueKey('reader-sheet-footer'),
                padding: EdgeInsets.fromLTRB(
                  16,
                  4,
                  16,
                  math.max(12, mq.padding.bottom),
                ),
                child: footer,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ReaderSheetHeader extends StatelessWidget {
  const _ReaderSheetHeader({
    required this.title,
    required this.subtitle,
    this.onClose,
  });
  final String title, subtitle;
  final VoidCallback? onClose;
  @override
  Widget build(BuildContext context) => ConstrainedBox(
    key: const ValueKey('reader-sheet-header'),
    constraints: const BoxConstraints(minHeight: 56),
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  title,
                  key: const ValueKey('reader-sheet-title'),
                  style: readerText(
                    context,
                    24,
                    weight: FontWeight.w400,
                  ).copyWith(height: 35 / 24),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  key: const ValueKey('reader-sheet-subtitle'),
                  style: readerText(context, 10, secondary: true),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          AppSheetCloseButton(
            elevatedFrost: true,
            key: const ValueKey('reader-sheet-close'),
            tooltip: context.l10n.readerClose,
            onPressed:
                onClose ??
                () {
                  if (context.mounted &&
                      ModalRoute.of(context)?.isCurrent == true) {
                    Navigator.pop(context);
                  }
                },
          ),
        ],
      ),
    ),
  );
}

class ReaderChoice extends StatelessWidget {
  const ReaderChoice({
    required this.label,
    required this.selected,
    required this.onSelected,
    super.key,
  });
  final Widget label;
  final bool selected;
  final ValueChanged<bool> onSelected;
  @override
  Widget build(BuildContext context) => MergeSemantics(
    child: Semantics(
      selected: selected,
      inMutuallyExclusiveGroup: true,
      child: TextButton(
        onPressed: () {
          if (!selected) onSelected(true);
        },
        style: TextButton.styleFrom(
          minimumSize: const Size(48, 48),
          padding: EdgeInsets.zero,
        ),
        child: Container(
          key: ValueKey((key, 'visual')),
          padding: selected && Theme.of(context).brightness == Brightness.dark
              ? const EdgeInsets.fromLTRB(11, 2, 11, 4)
              : const EdgeInsets.fromLTRB(12, 3, 12, 5),
          decoration: BoxDecoration(
            color: selected
                ? AppActionColors.of(context).soft
                : Theme.of(context).colorScheme.surfaceContainerLow,
            borderRadius: BorderRadius.circular(999),
            border: selected && Theme.of(context).brightness == Brightness.dark
                ? Border.all(
                    color: AppActionColors.of(context).onSoft,
                    strokeAlign: BorderSide.strokeAlignInside,
                  )
                : null,
          ),
          child: DefaultTextStyle(
            style:
                readerText(
                  context,
                  11,
                  secondary: !selected,
                  weight: selected ? FontWeight.w500 : FontWeight.w400,
                ).copyWith(
                  height: 16 / 11,
                  color: selected ? AppActionColors.of(context).onSoft : null,
                ),
            child: label,
          ),
        ),
      ),
    ),
  );
}

class ReaderSettingsSheet extends ConsumerStatefulWidget {
  const ReaderSettingsSheet({
    required this.title,
    required this.preview,
    required this.onChanged,
    super.key,
  });
  final String title, preview;
  final ValueChanged<NovelReadingPreferences> onChanged;
  @override
  ConsumerState<ReaderSettingsSheet> createState() =>
      _ReaderSettingsSheetState();
}

class _ReaderSettingsSheetState extends ConsumerState<ReaderSettingsSheet> {
  bool _more = false;
  late final NovelReaderScope _scope;
  @override
  void initState() {
    super.initState();
    _scope = ref.read(novelReaderScopeProvider);
  }

  bool get _current =>
      mounted &&
      ModalRoute.of(context)?.isCurrent == true &&
      ref.read(novelReaderScopeProvider) == _scope;
  void _apply(
    NovelReadingPreferences Function(NovelReadingPreferences) update,
  ) {
    if (!_current) return;
    final before = ref.read(novelReadingProvider).library?.preferences;
    if (before == null) return;
    final after = update(before);
    if (before.fontSize == after.fontSize &&
        before.theme == after.theme &&
        before.lineHeight == after.lineHeight) {
      return;
    }
    widget.onChanged(after);
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(novelReadingProvider), s = context.l10n;
    final p = state.library?.preferences;
    if (p == null) return const SizedBox.shrink();
    return Theme(
      data: novelReaderTheme(context, p.theme),
      child: Builder(
        builder: (c) => ReaderSheet(
          key: const ValueKey('reader-settings-sheet'),
          title: s.novelReaderPageChildren2,
          subtitle: s.readerInstant,
          height: 479,
          refined: true,
          body: ListView(
            key: const ValueKey('reader-settings-scroll'),
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            children: [
              Text(
                s.novelReaderPageChildren3,
                key: const ValueKey('reader-font-label'),
                style: readerText(
                  c,
                  12,
                  secondary: true,
                ).copyWith(height: 19 / 12),
              ),
              Wrap(
                spacing: 6,
                children: [
                  for (final size in [14, 16, 18, 20, 22])
                    ReaderChoice(
                      key: ValueKey('reader-font-$size'),
                      label: Text('$size'),
                      selected: p.fontSize == size,
                      onSelected: (_) => _apply(
                        (latest) => latest.copyWith(fontSize: size.toDouble()),
                      ),
                    ),
                  Tooltip(
                    triggerMode: TooltipTriggerMode.longPress,
                    message: s.readerFontMore(p.fontSize.round()),
                    child: TextButton(
                      key: const ValueKey('reader-font-more'),
                      style: TextButton.styleFrom(
                        minimumSize: const Size(48, 48),
                        padding: EdgeInsets.zero,
                      ),
                      onPressed: () {
                        if (_current) setState(() => _more = !_more);
                      },
                      child: Text(
                        p.fontSize > 22 || p.fontSize.round().isOdd
                            ? '${p.fontSize.round()}'
                            : '…',
                        style: readerText(c, 11),
                      ),
                    ),
                  ),
                ],
              ),
              if (_more)
                Slider(
                  overlayColor: appPressOverlay(),
                  key: const ValueKey('novel-font-size'),
                  min: 14,
                  max: 32,
                  divisions: 18,
                  value: p.fontSize,
                  label: '${p.fontSize.round()}',
                  onChanged: (v) =>
                      _apply((latest) => latest.copyWith(fontSize: v)),
                ),
              Text(
                s.readerBackground,
                key: const ValueKey('reader-background-label'),
                style: readerText(
                  c,
                  12,
                  secondary: true,
                ).copyWith(height: 19 / 12),
              ),
              Wrap(
                spacing: 6,
                children: [
                  for (final t in [
                    NovelTheme.paper,
                    NovelTheme.gray,
                    NovelTheme.night,
                    NovelTheme.sepia,
                  ])
                    ReaderChoice(
                      key: ValueKey('reader-theme-${t.name}'),
                      label: Text(switch (t) {
                        NovelTheme.paper => s.paperTheme,
                        NovelTheme.gray => s.readerGray,
                        NovelTheme.night => s.readerDark,
                        NovelTheme.sepia => s.novelReaderPageLabel,
                      }),
                      selected: p.theme == t,
                      onSelected: (_) =>
                          _apply((latest) => latest.copyWith(theme: t)),
                    ),
                ],
              ),
              Text(
                s.readerLineHeight,
                key: const ValueKey('reader-line-label'),
                style: readerText(
                  c,
                  12,
                  secondary: true,
                ).copyWith(height: 19 / 12),
              ),
              Wrap(
                spacing: 6,
                children: [
                  for (final entry in {
                    1.6: s.readerCompact,
                    1.9: s.readerStandard,
                    2.2: s.readerLoose,
                  }.entries)
                    ReaderChoice(
                      key: ValueKey('reader-line-${entry.key}'),
                      label: Text(entry.value),
                      selected: p.lineHeight == entry.key,
                      onSelected: (_) => _apply(
                        (latest) => latest.copyWith(lineHeight: entry.key),
                      ),
                    ),
                ],
              ),
              Container(
                key: const ValueKey('reader-preview'),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Theme.of(c).colorScheme.surfaceContainerLow,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.title,
                      key: const ValueKey('reader-preview-title'),
                      style: readerText(
                        c,
                        17,
                        weight: FontWeight.w400,
                      ).copyWith(height: 27 / 17),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      widget.preview.isEmpty ? s.readerPreview : widget.preview,
                      key: const ValueKey('reader-preview-text'),
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: readerText(
                        c,
                        p.fontSize,
                      ).copyWith(height: p.lineHeight),
                    ),
                  ],
                ),
              ),
              if (state.preferencesFailure != null)
                TextButton(
                  key: const ValueKey('reader-settings-retry'),
                  onPressed: () {
                    if (_current) {
                      ref
                          .read(novelReadingProvider.notifier)
                          .retryPreferences();
                    }
                  },
                  child: Text(s.readerPreferencesRetry),
                ),
              if (state.unsavedPreferences)
                Text(
                  s.readerPreferencesUnsaved,
                  style: readerText(c, 11, secondary: true),
                ),
            ],
          ),
          footer: SizedBox(
            width: double.infinity,
            child: FilledButton(
              key: const ValueKey('reader-settings-reset'),
              style: FilledButton.styleFrom(
                textStyle: readerText(
                  c,
                  12,
                  weight: FontWeight.w400,
                ).copyWith(height: 17 / 12),
              ),
              onPressed: () => _apply((_) => const NovelReadingPreferences()),
              child: Text(s.readerReset),
            ),
          ),
        ),
      ),
    );
  }
}

class ReaderProgressSheet extends ConsumerStatefulWidget {
  const ReaderProgressSheet({
    required this.novel,
    required this.document,
    required this.anchor,
    super.key,
  });
  final Novel novel;
  final NovelDocument document;
  final int anchor;
  @override
  ConsumerState<ReaderProgressSheet> createState() =>
      _ReaderProgressSheetState();
}

class _ReaderProgressSheetState extends ConsumerState<ReaderProgressSheet> {
  late final _anchors = novelDirectoryAnchors(widget.document);
  late final _input = TextEditingController(
    text: '${novelDirectoryIndex(_anchors, widget.anchor) + 1}',
  );
  late final double _initialPercent = widget.document.length == 0
      ? 0
      : widget.document.blocks[widget.anchor].offset / widget.document.length;
  late double _percent = _initialPercent;
  late final NovelReaderScope _scope;
  bool _invalid = false, _finished = false;
  @override
  void initState() {
    super.initState();
    _scope = ref.read(novelReaderScopeProvider);
  }

  bool get _current =>
      mounted &&
      !_finished &&
      ModalRoute.of(context)?.isCurrent == true &&
      ref.read(novelReaderScopeProvider) == _scope &&
      ref.read(novelGateProvider(widget.novel)) == null;

  void _finish([int? anchor]) {
    if (!_current) return;
    _finished = true;
    Navigator.pop(context, anchor);
  }

  @override
  void dispose() {
    _input.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_current) return;
    final input = _input.text.trim();
    final number = RegExp(r'^[0-9]+$').hasMatch(input)
        ? int.tryParse(input)
        : null;
    if (number == null || number < 1 || number > _anchors.length) {
      setState(() => _invalid = true);
      return;
    }
    _finish(_anchors[number - 1]);
  }

  @override
  Widget build(BuildContext context) {
    final s = context.l10n;
    return ReaderSheet(
      key: const ValueKey('reader-progress-sheet'),
      title: s.readerProgress,
      subtitle: s.readerProgressPosition(
        novelDirectoryIndex(_anchors, widget.anchor) + 1,
        _anchors.length,
        (_initialPercent * 100).round(),
      ),
      height: _invalid ? 278 : 370,
      refined: true,
      onClose: _finish,
      body: ListView(
        key: const ValueKey('reader-progress-scroll'),
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
        children: [
          if (!_invalid) ...[
            Text(
              s.readerDocumentProgress((_percent * 100).round()),
              key: const ValueKey('reader-progress-label'),
              style: readerText(
                context,
                12,
                weight: FontWeight.w500,
              ).copyWith(height: 19 / 12),
            ),
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: SizedBox(
                height: 48,
                child: SliderTheme(
                  data: SliderTheme.of(context).copyWith(
                    trackHeight: 6,
                    activeTrackColor: AppActionColors.of(context).onSoft,
                    inactiveTrackColor: Theme.of(context)
                        .colorScheme
                        .surfaceContainerHighest,
                    trackShape: const ReaderProgressTrack(),
                    thumbShape: const _ReaderProgressThumb(),
                    thumbColor: AppActionColors.of(context).onSoft,
                    overlayShape: const RoundSliderOverlayShape(
                      overlayRadius: 24,
                    ),
                  ),
                  child: Slider(
                    overlayColor: appPressOverlay(),
                    key: const ValueKey('reader-progress-slider'),
                    padding: EdgeInsets.zero,
                    value: _percent.clamp(0, 1),
                    semanticFormatterCallback: (v) =>
                        s.readerDocumentProgress((v * 100).round()),
                    onChanged: widget.document.length == 0
                        ? null
                        : (v) {
                            if (_current) setState(() => _percent = v);
                          },
                    onChangeEnd: widget.document.length == 0
                        ? null
                        : (v) => _finish(
                            widget.document.blockAt(
                              (v * widget.document.length).floor(),
                            ),
                          ),
                  ),
                ),
              ),
            ),
            Text(
              s.readerProgressHint,
              key: const ValueKey('reader-progress-hint'),
              style: readerText(
                context,
                12,
                secondary: true,
              ).copyWith(height: 19 / 12),
            ),
            const SizedBox(height: 10),
          ],
          Text(
            s.readerJumpLabel,
            key: const ValueKey('reader-progress-jump-label'),
            style: readerText(
              context,
              12,
              secondary: true,
            ).copyWith(height: 19 / 12),
          ),
          const SizedBox(height: 6),
          TextField(
            key: const ValueKey('reader-progress-input'),
            controller: _input,
            style: readerText(context, 12).copyWith(height: 19 / 12),
            keyboardType: TextInputType.number,
            textInputAction: TextInputAction.go,
            maxLength: 6,
            decoration: InputDecoration(
              isDense: true,
              constraints: const BoxConstraints(minHeight: 48),
              filled: true,
              fillColor: Theme.of(context).colorScheme.surfaceContainerLow,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 14.5,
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
                  color: Theme.of(context).colorScheme.primary,
                ),
              ),
              counterText: '',
            ),
            onChanged: (_) {
              if (_current && _invalid) setState(() => _invalid = false);
            },
            onSubmitted: (_) => _submit(),
          ),
          const SizedBox(height: 6),
          Semantics(
            key: const ValueKey('reader-progress-validation'),
            liveRegion: _invalid,
            child: Text(
              _invalid
                  ? s.readerJumpError(_anchors.length)
                  : s.readerJumpHint(_anchors.length),
              key: const ValueKey('reader-progress-helper'),
              style: readerText(context, 12, secondary: true).copyWith(
                height: 19 / 12,
                color: _invalid
                    ? (Theme.of(context).brightness == Brightness.dark
                          ? const Color(0xffff929b)
                          : const Color(0xffc33140))
                    : null,
              ),
            ),
          ),
        ],
      ),
      footer: Row(
        children: [
          if (_invalid) ...[
            SizedBox(
              width: math.max(
                92,
                MediaQuery.textScalerOf(context).scale(12) * 4 + 24,
              ),
              child: TextButton(
                key: const ValueKey('reader-progress-cancel'),
                style: TextButton.styleFrom(
                  minimumSize: const Size(48, 48),
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  backgroundColor: Theme.of(context)
                      .colorScheme
                      .surfaceContainerLow,
                  foregroundColor: Theme.of(context).colorScheme.onSurface,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  textStyle: readerText(context, 12).copyWith(height: 17 / 12),
                ).withoutPressOverlay(),
                onPressed: _finish,
                child: Text(
                  s.readerReturn,
                  key: const ValueKey('reader-progress-cancel-text'),
                ),
              ),
            ),
            const SizedBox(width: 10),
          ],
          Expanded(
            child: FilledButton(
              key: const ValueKey('reader-progress-submit'),
              style: FilledButton.styleFrom(
                textStyle: readerText(
                  context,
                  12,
                  weight: FontWeight.w400,
                ).copyWith(height: 17 / 12),
              ),
              onPressed: _submit,
              child: Text(
                s.readerJump,
                key: const ValueKey('reader-progress-submit-text'),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ReaderProgressThumb extends RoundSliderThumbShape {
  const _ReaderProgressThumb() : super(enabledThumbRadius: 9);
  @override
  void paint(
    PaintingContext context,
    Offset center, {
    required Animation<double> activationAnimation,
    required Animation<double> enableAnimation,
    required bool isDiscrete,
    required TextPainter labelPainter,
    required RenderBox parentBox,
    required SliderThemeData sliderTheme,
    required TextDirection textDirection,
    required double value,
    required double textScaleFactor,
    required Size sizeWithOverflow,
  }) {
    context.canvas.drawCircle(
      center,
      9,
      Paint()
        ..color = Color.lerp(
          sliderTheme.disabledThumbColor,
          sliderTheme.thumbColor,
          enableAnimation.value,
        )!,
    );
    context.canvas.drawCircle(center, 7, Paint()..color = Colors.white);
  }
}

class ReaderDirectorySheet extends ConsumerStatefulWidget {
  const ReaderDirectorySheet({
    required this.novel,
    required this.document,
    required this.anchor,
    super.key,
  });
  final Novel novel;
  final NovelDocument document;
  final int anchor;
  @override
  ConsumerState<ReaderDirectorySheet> createState() =>
      _ReaderDirectorySheetState();
}

class _ReaderDirectorySheetState extends ConsumerState<ReaderDirectorySheet> {
  bool _reverse = false, _series = false;
  final _scroll = ScrollController();
  late final NovelReaderScope _scope;
  @override
  void initState() {
    super.initState();
    _scope = ref.read(novelReaderScopeProvider);
  }

  bool get _current =>
      mounted &&
      ModalRoute.of(context)?.isCurrent == true &&
      ref.read(novelReaderScopeProvider) == _scope &&
      ref.read(novelGateProvider(widget.novel)) == null;
  void _finish(Object result) {
    if (_current) Navigator.pop(context, result);
  }

  void _select(VoidCallback update) {
    if (_current) setState(update);
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = context.l10n, anchors = novelDirectoryAnchors(widget.document);
    final current = novelDirectoryIndex(anchors, widget.anchor);
    final indices = _reverse ? anchors.reversed.toList() : anchors;
    final seriesId = widget.novel.seriesId;
    return ReaderSheet(
      key: const ValueKey('reader-directory-sheet'),
      title: s.readerDirectory,
      subtitle: _series
          ? widget.novel.seriesTitle ?? widget.novel.title
          : s.readerSourceItems(anchors.length),
      height: 546,
      refined: true,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Wrap(
              spacing: 6,
              children: [
                if (seriesId != null) ...[
                  ReaderChoice(
                    key: const ValueKey('reader-directory-document'),
                    label: Text(s.readerDocument),
                    selected: !_series,
                    onSelected: (_) => _select(() => _series = false),
                  ),
                  ReaderChoice(
                    key: const ValueKey('reader-directory-series'),
                    label: Text(s.readerSeries),
                    selected: _series,
                    onSelected: (_) => _select(() => _series = true),
                  ),
                ],
                ReaderChoice(
                  key: const ValueKey('reader-directory-forward'),
                  label: Text(s.readerForward),
                  selected: !_reverse,
                  onSelected: (_) => _select(() => _reverse = false),
                ),
                ReaderChoice(
                  key: const ValueKey('reader-directory-reverse'),
                  label: Text(s.readerReverse),
                  selected: _reverse,
                  onSelected: (_) => _select(() => _reverse = true),
                ),
              ],
            ),
          ),
          Expanded(
            child: _series && seriesId != null
                ? _seriesList(seriesId)
                : ListView.separated(
                    key: const ValueKey('reader-directory-list'),
                    controller: _scroll,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    itemCount: indices.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (context, index) {
                      final block = indices[index],
                          selected = block == anchors[current];
                      final value = widget.document.blocks[block];
                      return ReaderDirectoryRow(
                        key: ValueKey('reader-toc-$block'),
                        selected: selected,
                        title:
                            value.kind == NovelBlockKind.heading &&
                                value.text.isNotEmpty
                            ? value.text
                            : s.readerSourceLabel(anchors.indexOf(block) + 1),
                        subtitle: selected
                            ? s.readerCurrent
                            : s.readerSourceLabel(anchors.indexOf(block) + 1),
                        onTap: () => _finish(
                          block == anchors[current] ? widget.anchor : block,
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
      footer: SizedBox(
        width: double.infinity,
        child: FilledButton(
          key: const ValueKey('reader-directory-current'),
          style: FilledButton.styleFrom(
            textStyle: readerText(
              context,
              12,
              weight: FontWeight.w400,
            ).copyWith(height: 17 / 12),
          ),
          onPressed: () => _finish(widget.anchor),
          child: Text(s.readerCurrentItem),
        ),
      ),
    );
  }

  Widget _seriesList(String id) {
    final state = ref.watch(novelChaptersProvider(id)),
        action = ref.read(novelChaptersProvider(id).notifier),
        s = context.l10n;
    final entries = _reverse ? state.items.reversed.toList() : state.items;
    return ListView(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      children: [
        Text(
          s.readerLoadedSeries(entries.length),
          style: readerText(context, 10, secondary: true),
        ),
        if (state.isInitialLoading || state.isRefreshing)
          const LinearProgressIndicator(),
        if (state.initialError != null || state.refreshError != null)
          NovelError(state.initialError ?? state.refreshError, () {
            if (_current) action.refresh();
          }),
        for (final n in entries)
          ReaderDirectoryRow(
            key: ValueKey('reader-series-${n.id}'),
            selected: n.id == widget.novel.id,
            title: ref.watch(novelGateProvider(n)) == null
                ? n.title
                : s.novelWidgetsTitle,
            subtitle: n.id == widget.novel.id ? s.readerCurrent : null,
            onTap: () =>
                _finish(n.id == widget.novel.id ? widget.anchor : n.id),
          ),
        if (state.loadMoreError != null)
          Text(novelFailureLabel(state.loadMoreError)),
        if (state.canLoadMore)
          TextButton(
            key: const ValueKey('reader-series-more'),
            onPressed: state.isLoadingMore
                ? null
                : () {
                    if (_current) action.loadMore();
                  },
            child: Text(s.mangaSeriesPageChild13),
          ),
        if (state.cursorLoopDetected)
          TextButton(
            onPressed: () {
              if (_current) action.refresh();
            },
            child: Text(s.retry),
          ),
      ],
    );
  }
}

class ReaderDirectoryRow extends StatelessWidget {
  const ReaderDirectoryRow({
    required this.title,
    required this.selected,
    required this.onTap,
    this.subtitle,
    super.key,
  });
  final String title;
  final String? subtitle;
  final bool selected;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => MergeSemantics(
    child: Semantics(
      selected: selected,
      inMutuallyExclusiveGroup: true,
      button: true,
      child: Material(
        color: selected ? AppActionColors.of(context).soft : Colors.transparent,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 56),
            child: Padding(
              padding: EdgeInsets.symmetric(
                horizontal: selected ? 12 : 0,
                vertical: 6,
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          key: ValueKey((key, 'title')),
                          style: readerText(
                            context,
                            12,
                            weight: FontWeight.w500,
                          ).copyWith(height: 19 / 12),
                        ),
                        if (subtitle != null) ...[
                          const SizedBox(height: 2),
                          Text(
                            subtitle!,
                            key: ValueKey((key, 'subtitle')),
                            style: readerText(
                              context,
                              9,
                              secondary: true,
                            ).copyWith(height: 14 / 9),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  if (selected)
                    Icon(
                      Icons.bookmark_border_rounded,
                      key: ValueKey((key, 'icon')),
                      size: 20,
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    )
                  else
                    AppGlyphIcon(
                      AppGlyph.chevronRight,
                      key: ValueKey((key, 'icon')),
                      size: 20,
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

class ReaderStatus extends StatelessWidget {
  const ReaderStatus({
    required this.title,
    required this.message,
    required this.icon,
    required this.actions,
    this.note,
    this.refined = false,
    super.key,
  });
  final String title, message;
  final AppGlyph icon;
  final List<Widget> actions;
  final String? note;
  final bool refined;
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) => SingleChildScrollView(
      child: ConstrainedBox(
        constraints: BoxConstraints(minHeight: constraints.maxHeight),
        child: Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 24),
            child: Column(
              key: const ValueKey('reader-status-group'),
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  key: const ValueKey('reader-status-icon-surface'),
                  width: 64,
                  height: 64,
                  decoration: BoxDecoration(
                    color: refined
                        ? Theme.of(context).colorScheme.surfaceContainerHighest
                        : Theme.of(context).colorScheme.surfaceContainerLow,
                    borderRadius: BorderRadius.circular(refined ? 999 : 20),
                  ),
                  child: Center(
                    child: icon == AppGlyph.book
                        ? CustomPaint(
                            key: const ValueKey('reader-status-icon'),
                            size: const Size.square(28),
                            painter: _FinishedBook(
                              Theme.of(context).colorScheme.onSurfaceVariant,
                            ),
                          )
                        : AppGlyphIcon(
                            icon,
                            key: const ValueKey('reader-status-icon'),
                            size: 28,
                            color: Theme.of(context)
                                .colorScheme
                                .onSurfaceVariant,
                          ),
                  ),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: refined ? double.infinity : null,
                  child: Text(
                    title,
                    key: const ValueKey('reader-status-title'),
                    textAlign: TextAlign.center,
                    style: readerText(
                      context,
                      18,
                      weight: refined ? FontWeight.w700 : FontWeight.w600,
                    ).copyWith(height: refined ? 23 / 18 : 1.4),
                  ),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: refined ? double.infinity : null,
                  child: Text(
                    message,
                    key: const ValueKey('reader-status-message'),
                    textAlign: TextAlign.center,
                    style: readerText(
                      context,
                      10,
                      secondary: true,
                    ).copyWith(height: refined ? 1.6 : 1.4),
                  ),
                ),
                for (final action in actions) ...[
                  const SizedBox(height: 12),
                  SizedBox(width: 220, child: action),
                ],
                if (note != null) ...[
                  const SizedBox(height: 12),
                  SizedBox(
                    width: refined ? double.infinity : null,
                    child: Text(
                      note!,
                      key: const ValueKey('reader-status-note'),
                      textAlign: TextAlign.center,
                      style: readerText(
                        context,
                        9,
                        secondary: true,
                      ).copyWith(height: refined ? 14 / 9 : 1.4),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

class _FinishedBook extends CustomPainter {
  const _FinishedBook(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..strokeJoin = StrokeJoin.round
      ..strokeCap = StrokeCap.round
      ..color = color;
    canvas.scale(size.width / 24, size.height / 24);
    canvas.drawPath(
      Path()
        ..moveTo(12, 21)
        ..lineTo(12, 7)
        ..quadraticBezierTo(12, 3, 8, 3)
        ..lineTo(2, 3)
        ..lineTo(2, 18)
        ..lineTo(8, 18)
        ..quadraticBezierTo(11, 18, 12, 21)
        ..quadraticBezierTo(13, 18, 16, 18)
        ..lineTo(22, 18)
        ..lineTo(22, 16)
        ..moveTo(12, 7)
        ..quadraticBezierTo(12, 3, 16, 3)
        ..lineTo(22, 3)
        ..lineTo(22, 6)
        ..moveTo(15, 11)
        ..lineTo(17, 13)
        ..lineTo(22, 8),
      stroke,
    );
  }

  @override
  bool shouldRepaint(_FinishedBook oldDelegate) => oldDelegate.color != color;
}

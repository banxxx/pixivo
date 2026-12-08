import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../../shared/widgets/app_frosted_modal_surface.dart';
import '../../../shared/widgets/app_glyph.dart';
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
ThemeData novelReaderTheme(BuildContext context, NovelTheme theme) {
  final dark = theme == NovelTheme.night;
  final ink = dark ? const Color(0xffe7e9ed) : const Color(0xff17181a);
  final muted = dark ? const Color(0xffadb4bf) : const Color(0xff656d78);
  final background = novelReaderBackground(theme);
  final base = Theme.of(context);
  return base.copyWith(
    brightness: dark ? Brightness.dark : Brightness.light,
    scaffoldBackgroundColor: background,
    colorScheme: base.colorScheme.copyWith(
      brightness: dark ? Brightness.dark : Brightness.light,
      primary: const Color(0xff2f6bff),
      onPrimary: Colors.white,
      surface: background,
      onSurface: ink,
      onSurfaceVariant: muted,
      surfaceContainerLow: dark
          ? const Color(0xff202329)
          : const Color(0xfff6f7f9),
    ),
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
    super.key,
  });
  final String title, subtitle;
  final Widget body, footer;
  final double height;
  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    final enlarged = mq.textScaler.scale(12) > 18;
    return Padding(
      padding: EdgeInsets.only(bottom: mq.viewInsets.bottom),
      child: AppFrostedModalSurface(
        sheet: true,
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
                              weight: FontWeight.w600,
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
                      onPressed: () => Navigator.pop(context),
                      icon: const AppGlyphIcon(AppGlyph.close, size: 18),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 4),
              Expanded(child: body),
              Padding(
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
  Widget build(BuildContext context) => Semantics(
    selected: selected,
    inMutuallyExclusiveGroup: true,
    child: TextButton(
      onPressed: () => onSelected(!selected),
      style: TextButton.styleFrom(
        minimumSize: const Size(48, 48),
        padding: EdgeInsets.zero,
      ),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        decoration: BoxDecoration(
          color: selected
              ? const Color(0xffeaf0ff)
              : Theme.of(context).colorScheme.surfaceContainerLow,
          borderRadius: BorderRadius.circular(20),
        ),
        child: DefaultTextStyle(
          style: readerText(
            context,
            11,
            secondary: !selected,
          ).copyWith(color: selected ? const Color(0xff2f6bff) : null),
          child: label,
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
          height: 535,
          body: ListView(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            children: [
              Text(
                s.novelReaderPageChildren3,
                style: readerText(c, 12, secondary: true),
              ),
              Wrap(
                spacing: 6,
                children: [
                  for (final size in [14, 16, 18, 20, 22])
                    ReaderChoice(
                      key: ValueKey('reader-font-$size'),
                      label: Text('$size'),
                      selected: p.fontSize == size,
                      onSelected: (_) => widget.onChanged(
                        p.copyWith(fontSize: size.toDouble()),
                      ),
                    ),
                  ActionChip(
                    label: Text(s.readerFontMore(p.fontSize.round())),
                    onPressed: () => setState(() => _more = !_more),
                  ),
                ],
              ),
              if (_more)
                Slider(
                  key: const ValueKey('novel-font-size'),
                  min: 14,
                  max: 32,
                  divisions: 18,
                  value: p.fontSize,
                  label: '${p.fontSize.round()}',
                  onChanged: (v) => widget.onChanged(p.copyWith(fontSize: v)),
                ),
              Text(
                s.readerBackground,
                style: readerText(c, 12, secondary: true),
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
                      onSelected: (_) => widget.onChanged(p.copyWith(theme: t)),
                    ),
                ],
              ),
              Text(
                s.readerLineHeight,
                style: readerText(c, 12, secondary: true),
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
                      onSelected: (_) =>
                          widget.onChanged(p.copyWith(lineHeight: entry.key)),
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
                      style: readerText(c, 17, weight: FontWeight.w600),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      widget.preview.isEmpty ? s.readerPreview : widget.preview,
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
                  onPressed: ref
                      .read(novelReadingProvider.notifier)
                      .retryPreferences,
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
              onPressed: () =>
                  widget.onChanged(const NovelReadingPreferences()),
              child: Text(s.readerReset),
            ),
          ),
        ),
      ),
    );
  }
}

class ReaderProgressSheet extends StatefulWidget {
  const ReaderProgressSheet({
    required this.document,
    required this.anchor,
    super.key,
  });
  final NovelDocument document;
  final int anchor;
  @override
  State<ReaderProgressSheet> createState() => _ReaderProgressSheetState();
}

class _ReaderProgressSheetState extends State<ReaderProgressSheet> {
  late final _anchors = novelDirectoryAnchors(widget.document);
  late final _input = TextEditingController(
    text: '${novelDirectoryIndex(_anchors, widget.anchor) + 1}',
  );
  late double _percent = widget.document.length == 0
      ? 0
      : widget.document.blocks[widget.anchor].offset / widget.document.length;
  bool _invalid = false;
  @override
  void dispose() {
    _input.dispose();
    super.dispose();
  }

  void _submit() {
    final input = _input.text.trim();
    final number = RegExp(r'^[0-9]+$').hasMatch(input)
        ? int.tryParse(input)
        : null;
    if (number == null || number < 1 || number > _anchors.length) {
      setState(() => _invalid = true);
      return;
    }
    Navigator.pop(context, _anchors[number - 1]);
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
        (_percent * 100).round(),
      ),
      height: _invalid ? 278 : 370,
      body: ListView(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        children: [
          if (!_invalid) ...[
            Text(
              s.readerDocumentProgress((_percent * 100).round()),
              style: readerText(context, 12),
            ),
            Slider(
              key: const ValueKey('reader-progress-slider'),
              value: _percent.clamp(0, 1),
              onChanged: widget.document.length == 0
                  ? null
                  : (v) => setState(() => _percent = v),
              onChangeEnd: widget.document.length == 0
                  ? null
                  : (v) => Navigator.pop(
                      context,
                      widget.document.blockAt(
                        (v * widget.document.length).floor(),
                      ),
                    ),
            ),
            Text(
              s.readerProgressHint,
              style: readerText(context, 12, secondary: true),
            ),
            const SizedBox(height: 10),
          ],
          Text(
            s.readerJumpLabel,
            style: readerText(context, 12, secondary: true),
          ),
          const SizedBox(height: 6),
          TextField(
            key: const ValueKey('reader-progress-input'),
            controller: _input,
            style: readerText(context, 12),
            keyboardType: TextInputType.number,
            maxLength: 6,
            decoration: InputDecoration(
              filled: true,
              fillColor: Theme.of(context).colorScheme.surfaceContainerLow,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 10,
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
              helperText: _invalid ? null : s.readerJumpHint(_anchors.length),
              errorText: _invalid ? s.readerJumpError(_anchors.length) : null,
              errorMaxLines: 2,
            ),
            onChanged: (_) {
              if (_invalid) setState(() => _invalid = false);
            },
            onSubmitted: (_) => _submit(),
          ),
        ],
      ),
      footer: Row(
        children: [
          if (_invalid) ...[
            Expanded(
              child: TextButton(
                onPressed: () => Navigator.pop(context),
                child: Text(s.readerReturn),
              ),
            ),
            const SizedBox(width: 10),
          ],
          Expanded(
            child: FilledButton(
              key: const ValueKey('reader-progress-submit'),
              onPressed: _submit,
              child: Text(s.readerJump),
            ),
          ),
        ],
      ),
    );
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
      body: Column(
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
                    onSelected: (_) => setState(() => _series = false),
                  ),
                  ReaderChoice(
                    key: const ValueKey('reader-directory-series'),
                    label: Text(s.readerSeries),
                    selected: _series,
                    onSelected: (_) => setState(() => _series = true),
                  ),
                ],
                ReaderChoice(
                  key: const ValueKey('reader-directory-forward'),
                  label: Text(s.readerForward),
                  selected: !_reverse,
                  onSelected: (_) => setState(() => _reverse = false),
                ),
                ReaderChoice(
                  key: const ValueKey('reader-directory-reverse'),
                  label: Text(s.readerReverse),
                  selected: _reverse,
                  onSelected: (_) => setState(() => _reverse = true),
                ),
              ],
            ),
          ),
          Expanded(
            child: _series && seriesId != null
                ? _seriesList(seriesId)
                : ListView.builder(
                    controller: _scroll,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    itemCount: indices.length,
                    itemBuilder: (context, index) {
                      final block = indices[index],
                          selected = block == anchors[current];
                      final value = widget.document.blocks[block];
                      return ListTile(
                        key: ValueKey('reader-toc-$block'),
                        selected: selected,
                        selectedTileColor: const Color(0xffeaf0ff),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        title: Text(
                          value.kind == NovelBlockKind.heading &&
                                  value.text.isNotEmpty
                              ? value.text
                              : s.readerSourceLabel(anchors.indexOf(block) + 1),
                          style: readerText(context, 12),
                        ),
                        subtitle: Text(
                          selected
                              ? s.readerCurrent
                              : s.readerSourceLabel(anchors.indexOf(block) + 1),
                          style: readerText(context, 9, secondary: true),
                        ),
                        trailing: AppGlyphIcon(
                          selected ? AppGlyph.book : AppGlyph.chevronRight,
                          size: 20,
                        ),
                        onTap: () => Navigator.pop(
                          context,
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
          onPressed: () => Navigator.pop(context, widget.anchor),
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
          NovelError(state.initialError ?? state.refreshError, action.refresh),
        for (final n in entries)
          ListTile(
            key: ValueKey('reader-series-${n.id}'),
            selected: n.id == widget.novel.id,
            title: Text(
              ref.watch(novelGateProvider(n)) == null
                  ? n.title
                  : s.novelWidgetsTitle,
              style: readerText(context, 12),
            ),
            trailing: const AppGlyphIcon(AppGlyph.chevronRight),
            onTap: () => Navigator.pop(
              context,
              n.id == widget.novel.id ? widget.anchor : n.id,
            ),
          ),
        if (state.loadMoreError != null)
          Text(novelFailureLabel(state.loadMoreError)),
        if (state.canLoadMore)
          TextButton(
            key: const ValueKey('reader-series-more'),
            onPressed: state.isLoadingMore ? null : action.loadMore,
            child: Text(s.mangaSeriesPageChild13),
          ),
        if (state.cursorLoopDetected)
          TextButton(onPressed: action.refresh, child: Text(s.retry)),
      ],
    );
  }
}

class ReaderStatus extends StatelessWidget {
  const ReaderStatus({
    required this.title,
    required this.message,
    required this.icon,
    required this.actions,
    this.note,
    super.key,
  });
  final String title, message;
  final AppGlyph icon;
  final List<Widget> actions;
  final String? note;
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) => SingleChildScrollView(
      child: ConstrainedBox(
        constraints: BoxConstraints(minHeight: constraints.maxHeight),
        child: Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 64,
                  height: 64,
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.surfaceContainerLow,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Center(
                    child: AppGlyphIcon(
                      icon,
                      size: 28,
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  title,
                  textAlign: TextAlign.center,
                  style: readerText(context, 18, weight: FontWeight.w600),
                ),
                const SizedBox(height: 12),
                Text(
                  message,
                  textAlign: TextAlign.center,
                  style: readerText(context, 10, secondary: true),
                ),
                for (final action in actions) ...[
                  const SizedBox(height: 12),
                  SizedBox(width: 220, child: action),
                ],
                if (note != null) ...[
                  const SizedBox(height: 12),
                  Text(
                    note!,
                    textAlign: TextAlign.center,
                    style: readerText(context, 9, secondary: true),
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

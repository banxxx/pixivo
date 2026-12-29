import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../application/manga_translation_controller.dart';
import '../domain/manga_translation.dart';
import '../domain/manga_typesetting.dart';
import 'manga_reader_components.dart';
import 'manga_chapter_icon.dart';
import 'manga_text_layout.dart';
import 'manga_translation_sheets.dart';

String _regionTypeLabel(BuildContext c, MangaTranslationRegion r) {
  final s = c.l10n;
  return switch (r.kind) {
    MangaRegionKind.dialogue => s.mangaTextDialogue,
    MangaRegionKind.narration => s.mangaTextNarration,
    MangaRegionKind.offscreen => s.mangaTextOffscreen,
    MangaRegionKind.sign => s.mangaTextSign,
    MangaRegionKind.soundEffect => s.mangaTextSoundEffect,
    MangaRegionKind.unknown => s.mangaTextUnknown,
  };
}

String mangaRegionKindLabel(BuildContext c, MangaTranslationRegion r) =>
    '${_regionTypeLabel(c, r)} · ${r.insideBubble ? c.l10n.mangaTextInBubble : c.l10n.mangaTextOutside}';

String mangaLayoutFallbackLabel(BuildContext c, MangaLayoutFallback? reason) =>
    switch (reason) {
      MangaLayoutFallback.tooSmall => c.l10n.mangaTextTooSmall,
      MangaLayoutFallback.unsupportedVertical => c.l10n.mangaTextUnsupported,
      _ => c.l10n.mangaTextUnsafe,
    };

String _mangaCompareFont(MangaLanguage language) => switch (language) {
  MangaLanguage.japanese => 'Noto Sans JP',
  MangaLanguage.english => 'Inter',
  _ => 'Noto Sans SC',
};

List<String> _mangaCompareFontFallback(MangaLanguage language) =>
    language == MangaLanguage.english
    ? const ['Noto Sans SC', 'Noto Sans JP']
    : language == MangaLanguage.japanese
    ? const ['Noto Sans SC']
    : const ['Noto Sans JP'];

enum MangaTextActionKind { region, layout, applied, done }

final class MangaTextAction {
  const MangaTextAction(this.kind, {this.region, this.options, this.scope});
  final MangaTextActionKind kind;
  final String? region;
  final MangaLayoutOptions? options;
  final MangaLayoutScope? scope;
}

Widget _actions(BuildContext c, List<Widget> actions, {double gap = 8}) {
  if (MediaQuery.textScalerOf(c).scale(14) > 21 ||
      MediaQuery.sizeOf(c).width < 350) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < actions.length; i++) ...[
          if (i > 0) const SizedBox(height: 6),
          actions[i],
        ],
      ],
    );
  }
  return Row(
    children: [
      for (var i = 0; i < actions.length; i++) ...[
        if (i > 0) SizedBox(width: gap),
        Expanded(child: actions[i]),
      ],
    ],
  );
}

mixin _TextPanelActions<T extends StatefulWidget> on State<T> {
  bool _closed = false;
  int _revision = 0;
  bool Function()? get canInteract;
  bool get _routeUsable =>
      mounted && !_closed && ModalRoute.of(context)?.isCurrent == true;
  bool get _usable => _routeUsable && (canInteract?.call() ?? true);
  VoidCallback _guard(
    int revision,
    VoidCallback action, {
    bool closing = false,
  }) => () {
    if (revision != _revision || !(closing ? _routeUsable : _usable)) return;
    _revision++;
    action();
  };
  void _close() {
    if (!_routeUsable) return;
    _closed = true;
    _revision++;
    Navigator.pop(context);
  }

  void _reply(MangaTextAction action) {
    if (!_usable) return;
    _closed = true;
    _revision++;
    Navigator.pop(context, action);
  }
}

class MangaRegionListSheet extends StatefulWidget {
  const MangaRegionListSheet({
    required this.result,
    this.canInteract,
    super.key,
  });
  final MangaTranslationResult result;
  final bool Function()? canInteract;
  @override
  State<MangaRegionListSheet> createState() => _MangaRegionListSheetState();
}

class _MangaRegionListSheetState extends State<MangaRegionListSheet>
    with _TextPanelActions<MangaRegionListSheet> {
  @override
  bool Function()? get canInteract => widget.canInteract;
  @override
  Widget build(BuildContext context) {
    final s = context.l10n, result = widget.result;
    final revision = ++_revision;
    final scaler = MediaQuery.textScalerOf(context);
    final finish = MangaAiButton(
      s.mangaTextReturn,
      key: const ValueKey('manga-text-list-return'),
      textStyle: context
          .mangaText(14, weight: FontWeight.w600)
          .copyWith(height: 20 / 14),
      onPressed: _guard(
        revision,
        () => _reply(const MangaTextAction(MangaTextActionKind.done)),
      ),
    );
    return MangaSheet(
      key: const ValueKey('manga-text-list'),
      compactHeader: true,
      onClose: _guard(revision, _close, closing: true),
      title: s.mangaTextCompare,
      subtitle: s.mangaTextListPosition(
        '${result.page.index + 1}',
        '${result.regions.length}',
      ),
      height: 524,
      maxWidth: 640,
      body: LayoutBuilder(
        builder: (context, constraints) {
          final estimated =
              12 +
              scaler.scale(40) +
              12 +
              result.regions.length * math.max(76, scaler.scale(39) + 21) +
              math.max(0, result.regions.length - 1) * 4 +
              12 +
              math.max(48, scaler.scale(20) + 28) +
              28;
          final inline = estimated <= constraints.maxHeight;
          final list = ListView(
            key: const ValueKey('manga-text-region-scroll'),
            padding: EdgeInsets.fromLTRB(16, 12, 16, inline ? 28 : 12),
            children: [
              Text(
                s.mangaTextListHint,
                key: const ValueKey('manga-text-list-hint'),
                style: context
                    .mangaText(13, color: context.mangaSecondary)
                    .copyWith(height: 20 / 13),
              ),
              const SizedBox(height: 12),
              for (final (i, r) in result.regions.indexed) ...[
                if (i > 0) const SizedBox(height: 4),
                TextButton(
                  key: ValueKey('manga-text-row-${r.id}'),
                  style: TextButton.styleFrom(
                    minimumSize: const Size(double.infinity, 76),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    backgroundColor: context.mangaCard,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  onPressed: _guard(
                    revision,
                    () => _reply(
                      MangaTextAction(MangaTextActionKind.region, region: r.id),
                    ),
                  ),
                  child: Row(
                    children: [
                      Container(
                        key: ValueKey('manga-text-number-${r.id}'),
                        width: 28,
                        height: 28,
                        decoration: BoxDecoration(
                          color: context.mangaActions.soft,
                          shape: BoxShape.circle,
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          '${i + 1}',
                          key: ValueKey('manga-text-number-label-${r.id}'),
                          style: TextStyle(
                            fontFamily: 'Inter',
                            fontSize: 12,
                            fontWeight: FontWeight.w400,
                            height: 15 / 12,
                            color: context.mangaActions.onSoft,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(
                              mangaRegionKindLabel(context, r),
                              key: ValueKey('manga-text-kind-${r.id}'),
                              style: context
                                  .mangaText(12, color: context.mangaSecondary)
                                  .copyWith(height: 17 / 12),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 5),
                            Text(
                              r.translated,
                              key: ValueKey('manga-text-summary-${r.id}'),
                              style: context
                                  .mangaText(15)
                                  .copyWith(height: 22 / 15),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      MangaChapterIcon(
                        MangaChapterGlyph.next,
                        key: ValueKey('manga-text-arrow-${r.id}'),
                        size: 18,
                        color: context.mangaMuted,
                      ),
                    ],
                  ),
                ),
              ],
              if (inline) ...[const SizedBox(height: 12), finish],
            ],
          );
          if (inline) return list;
          return Column(
            children: [
              Expanded(child: list),
              Padding(
                padding: EdgeInsets.fromLTRB(
                  16,
                  4,
                  16,
                  math.max(14, MediaQuery.paddingOf(context).bottom),
                ),
                child: finish,
              ),
            ],
          );
        },
      ),
    );
  }
}

class MangaRegionCompareSheet extends StatelessWidget {
  const MangaRegionCompareSheet({
    required this.controller,
    required this.page,
    required this.regionId,
    required this.fallback,
    this.canInteract,
    super.key,
  });
  final MangaTranslationController controller;
  final MangaTranslationPage page;
  final String regionId;
  final MangaLayoutFallback? Function(
    MangaTranslationResult,
    MangaTranslationRegion,
  )
  fallback;
  final bool Function()? canInteract;
  @override
  Widget build(BuildContext context) => _MangaCompareActionHost(
    controller: controller,
    page: page,
    regionId: regionId,
    canInteract: canInteract,
    builder: (context, revision, guard, reply) {
      final result = controller.resultFor(page);
      final r = result?.regions.where((r) => r.id == regionId).firstOrNull;
      if (result == null || r == null) return const SizedBox.shrink();
      final s = context.l10n,
          index = result.regions.indexOf(r),
          reason = fallback(result, r);
      final outside = !r.insideBubble && r.kind != MangaRegionKind.dialogue;
      final long = reason != null && !outside;
      final kind = outside
          ? '${_regionTypeLabel(context, r)}（${s.mangaTextOutside}）'
          : _regionTypeLabel(context, r);
      Widget content({
        required String blockKey,
        required String labelKey,
        required String textKey,
        required String label,
        required String text,
        required double font,
        required MangaLanguage language,
      }) => Column(
        key: ValueKey(blockKey),
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            label,
            key: ValueKey(labelKey),
            style: context
                .mangaText(12, color: context.mangaSecondary)
                .copyWith(height: 18 / 12),
          ),
          const SizedBox(height: 4),
          SelectableText(
            text,
            key: ValueKey(textKey),
            style: context
                .mangaText(font)
                .copyWith(
                  fontFamily: _mangaCompareFont(language),
                  fontFamilyFallback: _mangaCompareFontFallback(language),
                  height: 1.5,
                ),
          ),
        ],
      );
      final compareStyle = context.mangaText(13, weight: FontWeight.w600);
      final actions = _actions(context, [
        MangaAiButton(
          s.mangaTextRetry,
          textStyle: compareStyle,
          key: const ValueKey('manga-region-retry'),
          primary: false,
          onPressed: controller.canRetranslate && !controller.running
              ? guard(
                  revision,
                  () => unawaited(controller.retranslate(result, r.id)),
                  false,
                  true,
                )
              : null,
        ),
        MangaAiButton(
          outside ? s.mangaTextKeep : s.mangaTextAdjust,
          textStyle: compareStyle,
          key: const ValueKey('manga-region-layout'),
          primary: false,
          onPressed: outside || controller.running
              ? null
              : reply(
                  revision,
                  MangaTextAction(MangaTextActionKind.layout, region: r.id),
                ),
        ),
        MangaAiButton(
          s.mangaTextReturn,
          textStyle: compareStyle,
          key: const ValueKey('manga-text-return'),
          onPressed: reply(
            revision,
            const MangaTextAction(MangaTextActionKind.done),
          ),
        ),
      ], gap: 12);
      final navigation = outside
          ? Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  key: const ValueKey('manga-region-previous'),
                  tooltip: s.mangaTextPrevious,
                  constraints: const BoxConstraints.tightFor(
                    width: 48,
                    height: 48,
                  ),
                  visualDensity: VisualDensity.standard,
                  padding: EdgeInsets.zero,
                  onPressed: index == 0
                      ? null
                      : reply(
                          revision,
                          MangaTextAction(
                            MangaTextActionKind.region,
                            region: result.regions[index - 1].id,
                          ),
                        ),
                  icon: const Icon(Icons.chevron_left, size: 20),
                ),
                IconButton(
                  key: const ValueKey('manga-region-next'),
                  tooltip: s.mangaTextNext,
                  constraints: const BoxConstraints.tightFor(
                    width: 48,
                    height: 48,
                  ),
                  visualDensity: VisualDensity.standard,
                  padding: EdgeInsets.zero,
                  onPressed: index + 1 == result.regions.length
                      ? null
                      : reply(
                          revision,
                          MangaTextAction(
                            MangaTextActionKind.region,
                            region: result.regions[index + 1].id,
                          ),
                        ),
                  icon: const Icon(Icons.chevron_right, size: 20),
                ),
              ],
            )
          : null;
      return MangaSheet(
        key: const ValueKey('manga-text-compare'),
        onClose: guard(revision, () => Navigator.pop(context), true, false),
        title: s.mangaTextOriginalCompare,
        subtitle: s.mangaTextPosition(
          '${page.index + 1}',
          '${index + 1}',
          kind,
        ),
        height: outside
            ? 380
            : long
            ? 400
            : 310,
        // Outside-bubble comparisons keep their actions in the scrollable
        // body, without the separate footer that normally applies this inset.
        body: SafeArea(
          top: false,
          left: false,
          right: false,
          bottom: outside,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                content(
                  blockKey: 'manga-region-source-block',
                  labelKey: 'manga-region-source-label',
                  textKey: 'manga-region-source-text',
                  label: r.sourceLanguage == MangaLanguage.automatic
                      ? s.mangaTextDetected
                      : '${mangaLanguageLabel(context, r.sourceLanguage)} · ${s.mangaTextOriginalLabel}',
                  text: r.original,
                  font: outside ? 16 : 20,
                  language: r.sourceLanguage,
                ),
                const SizedBox(height: 12),
                content(
                  blockKey: 'manga-region-translation-block',
                  labelKey: 'manga-region-translation-label',
                  textKey: 'manga-region-translation-text',
                  label:
                      '${mangaLanguageLabel(context, result.target)} · ${s.mangaTextTranslatedLabel}',
                  text: r.translated,
                  font: outside ? 18 : 20,
                  language: result.target,
                ),
                if (reason != null && !outside) ...[
                  const SizedBox(height: 12),
                  if (reason == MangaLayoutFallback.tooSmall && !outside)
                    Container(
                      key: const ValueKey('manga-region-retained-note'),
                      width: double.infinity,
                      constraints: const BoxConstraints(minHeight: 90),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: context.mangaCard,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            s.mangaTextRetained,
                            key: const ValueKey('manga-region-retained-title'),
                            style: context
                                .mangaText(14, weight: FontWeight.w500)
                                .copyWith(height: 21 / 14),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            s.mangaTextCompareOverflowHint,
                            key: const ValueKey('manga-region-retained-copy'),
                            style: context
                                .mangaText(13, color: context.mangaSecondary)
                                .copyWith(height: 19.5 / 13),
                          ),
                        ],
                      ),
                    )
                  else
                    Text(
                      mangaLayoutFallbackLabel(context, reason),
                      key: const ValueKey('manga-region-layout-note'),
                      style: context
                          .mangaText(13, color: context.mangaSecondary)
                          .copyWith(height: 19.5 / 13),
                    ),
                ],
                if (outside) ...[
                  const SizedBox(height: 12),
                  Text(
                    s.mangaTextOutsideCompareHint,
                    key: const ValueKey('manga-region-outside-note'),
                    style: context
                        .mangaText(13, color: context.mangaSecondary)
                        .copyWith(height: 19.5 / 13),
                  ),
                ],
                if (!controller.canRetranslate) ...[
                  const SizedBox(height: 8),
                  Text(
                    s.mangaTextRetryUnavailable,
                    style: context.mangaText(12),
                  ),
                ],
                if (controller.regionFailure != null)
                  Text(
                    s.mangaTextRetryFailed,
                    key: const ValueKey('manga-region-error'),
                    style: context.mangaText(12),
                  ),
                if (controller.regionBusyId != null)
                  Text(
                    s.mangaTextRetrying,
                    key: const ValueKey('manga-region-busy'),
                    style: context.mangaText(12),
                  ),
                if (long)
                  Row(
                    children: [
                      Expanded(
                        child: TextButton(
                          key: const ValueKey('manga-region-previous'),
                          onPressed: index == 0
                              ? null
                              : reply(
                                  revision,
                                  MangaTextAction(
                                    MangaTextActionKind.region,
                                    region: result.regions[index - 1].id,
                                  ),
                                ),
                          child: Text(s.mangaTextPrevious),
                        ),
                      ),
                      Expanded(
                        child: TextButton(
                          key: const ValueKey('manga-region-next'),
                          onPressed: index + 1 == result.regions.length
                              ? null
                              : reply(
                                  revision,
                                  MangaTextAction(
                                    MangaTextActionKind.region,
                                    region: result.regions[index + 1].id,
                                  ),
                                ),
                          child: Text(s.mangaTextNext),
                        ),
                      ),
                    ],
                  ),
                if (outside) ...[const SizedBox(height: 12), actions],
              ],
            ),
          ),
        ),
        headerActions: navigation,
        footer: outside ? null : actions,
      );
    },
  );
}

typedef _MangaCompareGuard = VoidCallback Function(
  int revision,
  VoidCallback action,
  bool closesRoute,
  bool requireScope,
);
typedef _MangaCompareReply = VoidCallback Function(
  int revision,
  MangaTextAction action,
);
typedef _MangaCompareBuilder = Widget Function(
  BuildContext context,
  int revision,
  _MangaCompareGuard guard,
  _MangaCompareReply reply,
);

class _MangaCompareActionHost extends StatefulWidget {
  const _MangaCompareActionHost({
    required this.controller,
    required this.page,
    required this.regionId,
    required this.builder,
    this.canInteract,
  });
  final MangaTranslationController controller;
  final MangaTranslationPage page;
  final String regionId;
  final bool Function()? canInteract;
  final _MangaCompareBuilder builder;

  @override
  State<_MangaCompareActionHost> createState() =>
      _MangaCompareActionHostState();
}

class _MangaCompareActionHostState extends State<_MangaCompareActionHost> {
  int _revision = 0;
  bool _closed = false;

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_controllerChanged);
  }

  @override
  void didUpdateWidget(covariant _MangaCompareActionHost oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.controller, widget.controller)) {
      oldWidget.controller.removeListener(_controllerChanged);
      widget.controller.addListener(_controllerChanged);
    }
    if (!identical(oldWidget.controller, widget.controller) ||
        oldWidget.page != widget.page ||
        oldWidget.regionId != widget.regionId ||
        oldWidget.canInteract != widget.canInteract ||
        oldWidget.builder != widget.builder) {
      _revision++;
    }
  }

  @override
  void dispose() {
    widget.controller.removeListener(_controllerChanged);
    super.dispose();
  }

  void _controllerChanged() {
    if (mounted) setState(() => _revision++);
  }

  VoidCallback _guard(
    int revision,
    VoidCallback action,
    bool closesRoute,
    bool requireScope,
  ) => () {
    if (!mounted ||
        _closed ||
        revision != _revision ||
        ModalRoute.of(context)?.isCurrent != true ||
        (requireScope && !(widget.canInteract?.call() ?? true))) {
      return;
    }
    setState(() {
      _revision++;
      if (closesRoute) _closed = true;
    });
    action();
  };

  VoidCallback _reply(int revision, MangaTextAction action) =>
      _guard(revision, () => Navigator.pop(context, action), true, true);

  @override
  Widget build(BuildContext context) =>
      widget.builder(context, _revision, _guard, _reply);
}

class MangaTypesettingSheet extends StatefulWidget {
  const MangaTypesettingSheet({
    required this.result,
    required this.region,
    required this.typesetter,
    required this.initial,
    required this.local,
    this.canInteract,
    super.key,
  });
  final MangaTranslationResult result;
  final MangaTranslationRegion region;
  final MangaTypesetter typesetter;
  final MangaLayoutOptions initial;
  final bool local;
  final bool Function()? canInteract;
  @override
  State<MangaTypesettingSheet> createState() => _MangaTypesettingSheetState();
}

class _MangaTypesettingSheetState extends State<MangaTypesettingSheet>
    with _TextPanelActions<MangaTypesettingSheet> {
  @override
  bool Function()? get canInteract => widget.canInteract;
  @override
  void didUpdateWidget(MangaTypesettingSheet oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.result, widget.result) ||
        !identical(oldWidget.region, widget.region) ||
        !identical(oldWidget.typesetter, widget.typesetter) ||
        oldWidget.local != widget.local) {
      _revision++;
      _options = widget.initial;
      _scope = widget.local ? MangaLayoutScope.region : MangaLayoutScope.page;
    }
  }

  late MangaLayoutOptions _options = widget.initial;
  late MangaLayoutScope _scope = widget.local
      ? MangaLayoutScope.region
      : MangaLayoutScope.page;
  @override
  Widget build(BuildContext context) {
    final s = context.l10n, r = widget.region;
    final revision = ++_revision;
    final vertical = widget.typesetter.supportsVertical(
      r,
      widget.result.target,
    );
    Widget choices<T>(
      String key,
      List<(T, String)> entries,
      T selected,
      ValueChanged<T> choose, {
      bool Function(T)? enabled,
    }) => Row(
      key: ValueKey(key),
      children: [
        for (var i = 0; i < entries.length; i++) ...[
          if (i > 0) const SizedBox(width: 8),
          Expanded(
            child: TextButton(
              key: ValueKey(
                'manga-layout-${entries[i].$1.toString().split('.').last}',
              ),
              onPressed: enabled?.call(entries[i].$1) == false
                  ? null
                  : _guard(
                      revision,
                      () => setState(() => choose(entries[i].$1)),
                    ),
              style: context.mangaChoice(
                selected == entries[i].$1,
                padding: const EdgeInsets.fromLTRB(12, 3, 12, 5),
              ),
              child: Text(
                entries[i].$2,
                key: ValueKey(
                  'manga-layout-${entries[i].$1.toString().split('.').last}-label',
                ),
                textAlign: TextAlign.center,
              ),
            ),
          ),
        ],
      ],
    );
    final preview = widget.typesetter.plan(
      r,
      widget.result.target,
      const Size(70, 76),
      _options,
      minimumFontSize: MediaQuery.textScalerOf(context).scale(12),
    );
    final label = s.mangaTextPosition(
      '${widget.result.page.index + 1}',
      '${widget.result.regions.indexOf(r) + 1}',
      _regionTypeLabel(context, r),
    );
    final apply = switch (_scope) {
      MangaLayoutScope.region => s.mangaTextApplyRegion,
      MangaLayoutScope.page => s.mangaTextApplyPage,
      MangaLayoutScope.translatedChapter => s.mangaTextApplyChapter,
    };
    return MangaSheet(
      key: const ValueKey('manga-typesetting-sheet'),
      compactHeader: true,
      onClose: _guard(revision, _close, closing: true),
      title: s.mangaTextLayout,
      subtitle: widget.local
          ? label
          : '${s.mangaTextPageScope} · ${widget.result.page.index + 1} · ${mangaLanguageLabel(context, widget.result.target)}',
      height: vertical ? 529 : 549,
      maxWidth: 640,
      body: SingleChildScrollView(
        key: const ValueKey('manga-layout-scroll'),
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 6),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              key: const ValueKey('manga-layout-preview-card'),
              constraints: const BoxConstraints(minHeight: 116),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              decoration: BoxDecoration(
                color: context.mangaCard,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  Container(
                    key: const ValueKey('manga-layout-preview'),
                    width: 90,
                    height: 96,
                    decoration: BoxDecoration(
                      color: context.mangaDark
                          ? context.mangaCard
                          : Colors.white,
                      border: Border.all(
                        color: context.mangaDark
                            ? context.mangaInk
                            : const Color(0xffd8dde5),
                      ),
                      borderRadius: BorderRadius.circular(
                        r.insideBubble ? 45 : 12,
                      ),
                    ),
                    clipBehavior: Clip.antiAlias,
                    padding: const EdgeInsets.all(10),
                    child: preview.readable
                        ? CustomPaint(
                            painter: MangaRegionPaint(
                              preview,
                              context.mangaDark
                                  ? context.mangaCard.toARGB32() & 0xffffff
                                  : 0xffffff,
                              paintBackground: false,
                            ),
                          )
                        : Center(
                            child: Text(
                              s.mangaTextRetained,
                              style: context.mangaText(12),
                              textAlign: TextAlign.center,
                            ),
                          ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          s.mangaTextPreviewPosition(
                            '${widget.result.regions.indexOf(r) + 1}',
                          ),
                          key: const ValueKey('manga-layout-preview-title'),
                          style: context
                              .mangaText(13, weight: FontWeight.w500)
                              .copyWith(height: 20 / 13),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          s.mangaTextPreviewHint,
                          key: const ValueKey('manga-layout-preview-hint'),
                          style: context
                              .mangaText(12, color: context.mangaSecondary)
                              .copyWith(height: 18 / 12),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            choices(
              'manga-layout-mode-group',
              [
                (MangaLayoutMode.automatic, s.mangaTextAutomatic),
                (MangaLayoutMode.horizontal, s.mangaTextHorizontal),
                (MangaLayoutMode.vertical, s.mangaTextVertical),
              ],
              _options.mode,
              (v) => _options = MangaLayoutOptions(
                mode: v,
                columns: _options.columns,
              ),
              enabled: (v) => v != MangaLayoutMode.vertical || vertical,
            ),
            const SizedBox(height: 10),
            if (_options.mode == MangaLayoutMode.vertical)
              choices(
                'manga-layout-column-group',
                [
                  (MangaColumnOrder.rightToLeft, s.mangaTextRtlColumns),
                  (MangaColumnOrder.leftToRight, s.mangaTextLtrColumns),
                ],
                _options.columns,
                (v) => _options = MangaLayoutOptions(
                  mode: _options.mode,
                  columns: v,
                ),
              )
            else
              ConstrainedBox(
                key: const ValueKey('manga-layout-direction-row'),
                constraints: const BoxConstraints(minHeight: 48),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    s.mangaTextHorizontalHint,
                    key: const ValueKey('manga-layout-direction-label'),
                    style: context.mangaText(14).copyWith(height: 21 / 14),
                  ),
                ),
              ),
            const SizedBox(height: 10),
            Text(
              s.mangaTextDirectionHint,
              key: const ValueKey('manga-layout-direction-note'),
              style: context
                  .mangaText(12, color: context.mangaSecondary)
                  .copyWith(height: 18 / 12),
            ),
            if (!vertical)
              Text(
                s.mangaTextUnsupported,
                style: context.mangaText(12, color: context.mangaSecondary),
              ),
            const SizedBox(height: 10),
            Text(
              s.mangaTextScope,
              key: const ValueKey('manga-layout-scope-title'),
              style: context
                  .mangaText(14, weight: FontWeight.w500)
                  .copyWith(height: 21 / 14),
            ),
            const SizedBox(height: 8),
            choices(
              'manga-layout-scope-group',
              [
                if (widget.local)
                  (MangaLayoutScope.region, s.mangaTextRegionScope),
                (
                  MangaLayoutScope.page,
                  widget.local
                      ? s.mangaTextPageScope
                      : s.mangaAiCurrent('${widget.result.page.index + 1}'),
                ),
                (MangaLayoutScope.translatedChapter, s.mangaTextChapterScope),
              ],
              _scope,
              (v) => _scope = v,
            ),
          ],
        ),
      ),
      footer: _actions(context, [
        MangaAiButton(
          s.mangaTextReset,
          key: const ValueKey('manga-layout-reset'),
          primary: false,
          textStyle: context
              .mangaText(14, weight: FontWeight.w600)
              .copyWith(height: 20 / 14),
          onPressed: _guard(
            revision,
            () => setState(() => _options = const MangaLayoutOptions()),
          ),
        ),
        MangaAiButton(
          apply,
          key: const ValueKey('manga-layout-apply'),
          textStyle: context
              .mangaText(14, weight: FontWeight.w600)
              .copyWith(height: 20 / 14),
          onPressed: _guard(
            revision,
            () => _reply(
              MangaTextAction(
                MangaTextActionKind.applied,
                options: _options,
                scope: _scope,
                region: r.id,
              ),
            ),
          ),
        ),
      ], gap: 12),
    );
  }
}

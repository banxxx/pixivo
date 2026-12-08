import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../application/manga_translation_controller.dart';
import '../domain/manga_translation.dart';
import '../domain/manga_typesetting.dart';
import 'manga_reader_components.dart';
import 'manga_text_layout.dart';
import 'manga_translation_sheets.dart';

String mangaRegionKindLabel(BuildContext c, MangaTranslationRegion r) {
  final s = c.l10n;
  final kind = switch (r.kind) {
    MangaRegionKind.dialogue => s.mangaTextDialogue,
    MangaRegionKind.narration => s.mangaTextNarration,
    MangaRegionKind.offscreen => s.mangaTextOffscreen,
    MangaRegionKind.sign => s.mangaTextSign,
    MangaRegionKind.soundEffect => s.mangaTextSoundEffect,
    MangaRegionKind.unknown => s.mangaTextUnknown,
  };
  return '$kind · ${r.insideBubble ? s.mangaTextInBubble : s.mangaTextOutside}';
}

String mangaLayoutFallbackLabel(BuildContext c, MangaLayoutFallback? reason) =>
    switch (reason) {
      MangaLayoutFallback.tooSmall => c.l10n.mangaTextTooSmall,
      MangaLayoutFallback.unsupportedVertical => c.l10n.mangaTextUnsupported,
      _ => c.l10n.mangaTextUnsafe,
    };

enum MangaTextActionKind { region, layout, applied, done }

final class MangaTextAction {
  const MangaTextAction(this.kind, {this.region, this.options, this.scope});
  final MangaTextActionKind kind;
  final String? region;
  final MangaLayoutOptions? options;
  final MangaLayoutScope? scope;
}

Widget _actions(BuildContext c, List<Widget> actions) {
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
        if (i > 0) const SizedBox(width: 8),
        Expanded(child: actions[i]),
      ],
    ],
  );
}

class MangaRegionListSheet extends StatelessWidget {
  const MangaRegionListSheet({required this.result, super.key});
  final MangaTranslationResult result;
  @override
  Widget build(BuildContext context) {
    final s = context.l10n;
    return MangaSheet(
      key: const ValueKey('manga-text-list'),
      title: s.mangaTextCompare,
      subtitle: s.mangaTextListPosition(
        '${result.page.index + 1}',
        '${result.regions.length}',
      ),
      height: 524,
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
        children: [
          Text(
            s.mangaTextListHint,
            style: mangaText(13, color: const Color(0xff656d78)),
          ),
          const SizedBox(height: 16),
          for (final (i, r) in result.regions.indexed)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Material(
                color: const Color(0xfff6f7f9),
                borderRadius: BorderRadius.circular(16),
                child: ListTile(
                  key: ValueKey('manga-text-row-${r.id}'),
                  minTileHeight: 76,
                  leading: CircleAvatar(
                    radius: 14,
                    backgroundColor: const Color(0xffeaf0ff),
                    child: Text(
                      '${i + 1}',
                      style: mangaText(12, color: const Color(0xff2f6bff)),
                    ),
                  ),
                  title: Text(
                    mangaRegionKindLabel(context, r),
                    style: mangaText(12, color: const Color(0xff656d78)),
                  ),
                  subtitle: Text(
                    r.translated,
                    style: mangaText(15),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  trailing: const Icon(
                    Icons.chevron_right,
                    size: 18,
                    color: Color(0xff9aa2ad),
                  ),
                  onTap: () => Navigator.pop(
                    context,
                    MangaTextAction(MangaTextActionKind.region, region: r.id),
                  ),
                ),
              ),
            ),
        ],
      ),
      footer: MangaAiButton(
        s.mangaTextReturn,
        onPressed: () => Navigator.pop(
          context,
          const MangaTextAction(MangaTextActionKind.done),
        ),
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
  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: controller,
    builder: (context, _) {
      final result = controller.resultFor(page);
      final r = result?.regions.where((r) => r.id == regionId).firstOrNull;
      if (result == null || r == null) return const SizedBox.shrink();
      final s = context.l10n,
          index = result.regions.indexOf(r),
          reason = fallback(result, r);
      final outside = !r.insideBubble && r.kind != MangaRegionKind.dialogue;
      final long = reason != null && !outside;
      Widget content(String label, String text, double font) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(label, style: mangaText(12, color: const Color(0xff656d78))),
          const SizedBox(height: 6),
          SelectableText(text, style: mangaText(font)),
        ],
      );
      return MangaSheet(
        key: const ValueKey('manga-text-compare'),
        title: s.mangaTextOriginalCompare,
        subtitle: s.mangaTextPosition(
          '${page.index + 1}',
          '${index + 1}',
          mangaRegionKindLabel(context, r),
        ),
        height: outside
            ? 380
            : long
            ? 400
            : 310,
        body: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              content(
                r.sourceLanguage == MangaLanguage.automatic
                    ? s.mangaTextDetected
                    : '${mangaLanguageLabel(context, r.sourceLanguage)} · ${s.mangaTextOriginalLabel}',
                r.original,
                outside ? 16 : 20,
              ),
              const SizedBox(height: 12),
              content(
                '${mangaLanguageLabel(context, result.target)} · ${s.mangaTextTranslatedLabel}',
                r.translated,
                outside ? 18 : 20,
              ),
              if (reason != null) ...[
                const SizedBox(height: 12),
                Text(
                  mangaLayoutFallbackLabel(context, reason),
                  style: mangaText(13, color: const Color(0xff656d78)),
                ),
              ],
              if (!controller.canRetranslate) ...[
                const SizedBox(height: 8),
                Text(s.mangaTextRetryUnavailable, style: mangaText(12)),
              ],
              if (controller.regionFailure != null)
                Text(
                  s.mangaTextRetryFailed,
                  key: const ValueKey('manga-region-error'),
                  style: mangaText(12),
                ),
              if (controller.regionBusyId != null)
                Text(
                  s.mangaTextRetrying,
                  key: const ValueKey('manga-region-busy'),
                  style: mangaText(12),
                ),
              if (long || outside)
                Row(
                  children: [
                    Expanded(
                      child: TextButton(
                        key: const ValueKey('manga-region-previous'),
                        onPressed: index == 0
                            ? null
                            : () => Navigator.pop(
                                context,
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
                            : () => Navigator.pop(
                                context,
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
            ],
          ),
        ),
        footer: _actions(context, [
          MangaAiButton(
            s.mangaTextRetry,
            key: const ValueKey('manga-region-retry'),
            primary: false,
            onPressed: controller.canRetranslate && !controller.running
                ? () => controller.retranslate(result, r.id)
                : null,
          ),
          MangaAiButton(
            outside ? s.mangaTextKeep : s.mangaTextAdjust,
            key: const ValueKey('manga-region-layout'),
            primary: false,
            onPressed: outside
                ? () => Navigator.pop(
                    context,
                    const MangaTextAction(MangaTextActionKind.done),
                  )
                : controller.running
                ? null
                : () => Navigator.pop(
                    context,
                    MangaTextAction(MangaTextActionKind.layout, region: r.id),
                  ),
          ),
          MangaAiButton(
            s.mangaTextReturn,
            key: const ValueKey('manga-text-return'),
            onPressed: () => Navigator.pop(
              context,
              const MangaTextAction(MangaTextActionKind.done),
            ),
          ),
        ]),
      );
    },
  );
}

class MangaTypesettingSheet extends StatefulWidget {
  const MangaTypesettingSheet({
    required this.result,
    required this.region,
    required this.typesetter,
    required this.initial,
    required this.local,
    super.key,
  });
  final MangaTranslationResult result;
  final MangaTranslationRegion region;
  final MangaTypesetter typesetter;
  final MangaLayoutOptions initial;
  final bool local;
  @override
  State<MangaTypesettingSheet> createState() => _MangaTypesettingSheetState();
}

class _MangaTypesettingSheetState extends State<MangaTypesettingSheet> {
  late MangaLayoutOptions _options = widget.initial;
  late MangaLayoutScope _scope = widget.local
      ? MangaLayoutScope.region
      : MangaLayoutScope.page;
  @override
  Widget build(BuildContext context) {
    final s = context.l10n, r = widget.region;
    final vertical = widget.typesetter.supportsVertical(
      r,
      widget.result.target,
    );
    Widget choices<T>(
      List<(T, String)> entries,
      T selected,
      ValueChanged<T> choose, {
      bool Function(T)? enabled,
    }) => Row(
      children: [
        for (final (value, label) in entries)
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 2),
              child: TextButton(
                key: ValueKey(
                  'manga-layout-${value.toString().split('.').last}',
                ),
                onPressed: enabled?.call(value) == false
                    ? null
                    : () => setState(() => choose(value)),
                style: TextButton.styleFrom(
                  minimumSize: const Size(48, 48),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 4,
                    vertical: 8,
                  ),
                  foregroundColor: selected == value
                      ? const Color(0xff2f6bff)
                      : const Color(0xff656d78),
                  backgroundColor: selected == value
                      ? const Color(0xffeaf0ff)
                      : const Color(0xfff6f7f9),
                ),
                child: Text(
                  label,
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 11),
                ),
              ),
            ),
          ),
      ],
    );
    final preview = widget.typesetter.plan(
      r,
      widget.result.target,
      const Size(90, 96),
      _options,
      minimumFontSize: MediaQuery.textScalerOf(context).scale(12),
    );
    final label = s.mangaTextPosition(
      '${widget.result.page.index + 1}',
      '${widget.result.regions.indexOf(r) + 1}',
      mangaRegionKindLabel(context, r),
    );
    final apply = switch (_scope) {
      MangaLayoutScope.region => s.mangaTextApplyRegion,
      MangaLayoutScope.page => s.mangaTextApplyPage,
      MangaLayoutScope.translatedChapter => s.mangaTextApplyChapter,
    };
    return MangaSheet(
      key: const ValueKey('manga-typesetting-sheet'),
      title: s.mangaTextLayout,
      subtitle: widget.local
          ? label
          : '${s.mangaTextPageScope} · ${widget.result.page.index + 1} · ${mangaLanguageLabel(context, widget.result.target)}',
      height: 529,
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xfff6f7f9),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Row(
                children: [
                  SizedBox(
                    key: const ValueKey('manga-layout-preview'),
                    width: 90,
                    height: 96,
                    child: preview.readable
                        ? CustomPaint(
                            painter: MangaRegionPaint(
                              preview,
                              r.backgroundRgb ?? 0xffffff,
                            ),
                          )
                        : Center(
                            child: Text(
                              s.mangaTextRetained,
                              style: mangaText(12),
                              textAlign: TextAlign.center,
                            ),
                          ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          s.mangaTextPreviewPosition(
                            '${widget.result.regions.indexOf(r) + 1}',
                          ),
                          style: mangaText(13),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          s.mangaTextPreviewHint,
                          style: mangaText(12, color: const Color(0xff656d78)),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            choices(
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
            const SizedBox(height: 8),
            if (_options.mode == MangaLayoutMode.vertical)
              choices(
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
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 14),
                child: Text(s.mangaTextHorizontalHint, style: mangaText(14)),
              ),
            Text(
              s.mangaTextDirectionHint,
              style: mangaText(12, color: const Color(0xff656d78)),
            ),
            if (!vertical)
              Text(
                s.mangaTextUnsupported,
                style: mangaText(12, color: const Color(0xff656d78)),
              ),
            const SizedBox(height: 12),
            Text(s.mangaTextScope, style: mangaText(14)),
            const SizedBox(height: 6),
            choices(
              [
                if (widget.local)
                  (MangaLayoutScope.region, s.mangaTextRegionScope),
                (MangaLayoutScope.page, s.mangaTextPageScope),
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
          onPressed: () =>
              setState(() => _options = const MangaLayoutOptions()),
        ),
        MangaAiButton(
          apply,
          key: const ValueKey('manga-layout-apply'),
          onPressed: () => Navigator.pop(
            context,
            MangaTextAction(
              MangaTextActionKind.applied,
              options: _options,
              scope: _scope,
              region: r.id,
            ),
          ),
        ),
      ]),
    );
  }
}

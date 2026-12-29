import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../../shared/theme/app_press.dart';
import '../application/manga_translation_controller.dart';
import '../domain/manga_translation.dart';
import 'manga_reader_components.dart';

enum MangaAiActionKind {
  settings,
  source,
  target,
  start,
  result,
  retry,
  recognize,
  resume,
  page,
  fresh,
  original,
  translated,
}

final class MangaAiAction {
  const MangaAiAction(this.kind, {this.request, this.language, this.page});
  final MangaAiActionKind kind;
  final MangaTranslationRequest? request;
  final MangaLanguage? language;
  final int? page;
}

final class MangaTranslationDraft {
  MangaLanguage source = MangaLanguage.automatic;
  MangaLanguage target = MangaLanguage.simplifiedChinese;
  bool wholeChapter = false;
}

String mangaLanguageLabel(BuildContext context, MangaLanguage language) =>
    switch (language) {
      MangaLanguage.automatic => context.l10n.mangaAiAutomatic,
      MangaLanguage.simplifiedChinese => context.l10n.mangaAiSimplified,
      MangaLanguage.traditionalChinese => context.l10n.mangaAiTraditional,
      MangaLanguage.english => context.l10n.english,
      MangaLanguage.japanese => context.l10n.japanese,
      MangaLanguage.korean => context.l10n.mangaAiKorean,
    };

Widget _note(BuildContext context, String text, {double size = 12}) =>
    Text(text, style: context.mangaText(size, color: context.mangaSecondary));
const _gap = SizedBox(height: 12);

class MangaAiButton extends StatelessWidget {
  const MangaAiButton(
    this.text, {
    required this.onPressed,
    this.primary = true,
    this.textStyle,
    this.detail,
    super.key,
  });
  final String text;
  final String? detail;
  final VoidCallback? onPressed;
  final bool primary;
  final TextStyle? textStyle;
  @override
  Widget build(BuildContext context) => TextButton(
    onPressed: onPressed,
    style: TextButton.styleFrom(
      minimumSize: const Size(double.infinity, 48),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
      backgroundColor: primary ? context.mangaActions.fill : context.mangaCard,
      disabledBackgroundColor: primary
          ? context.mangaDisabled
          : context.mangaCard,
      disabledForegroundColor: context.mangaSecondary,
      foregroundColor: primary ? context.mangaActions.onFill : context.mangaInk,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      textStyle: textStyle ?? context.mangaText(14, weight: FontWeight.w600),
    ).withoutPressOverlay(),
    child: detail == null
        ? Text(text, textAlign: TextAlign.center)
        : Wrap(
            alignment: WrapAlignment.center,
            children: [Text(text), Text(' · $detail')],
          ),
  );
}

Widget _body(List<Widget> children) => SingleChildScrollView(
  child: Padding(
    padding: const EdgeInsets.fromLTRB(16, 12, 16, 34),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: children,
    ),
  ),
);

class MangaTranslationPanel extends ConsumerStatefulWidget {
  const MangaTranslationPanel({
    required this.artworkId,
    required this.position,
    required this.draft,
    required this.currentPages,
    required this.allPages,
    required this.currentReady,
    required this.controller,
    super.key,
  });
  final String artworkId, position;
  final MangaTranslationDraft draft;
  final List<MangaTranslationPage> currentPages;
  final List<MangaTranslationPage>? allPages;
  final bool currentReady;
  final MangaTranslationController controller;
  @override
  ConsumerState<MangaTranslationPanel> createState() => _PanelState();
}

class _PanelState extends ConsumerState<MangaTranslationPanel> {
  void _action(MangaAiActionKind kind) =>
      Navigator.pop(context, MangaAiAction(kind));
  @override
  Widget build(BuildContext context) {
    final s = context.l10n;
    final engine = widget.controller.engine;
    final sample = engine is MangaSampleEngine ? engine : null;
    final selection = sample == null
        ? ref.watch(mangaTranslationModelProvider)
        : null;
    final vendor = selection?.asData?.value;
    final model =
        sample?.model ??
        (vendor != null && vendor.valid && vendor.tested
            ? MangaTranslationModel(
                vendor.id,
                vendor.version,
                vendor.selectedModel,
              )
            : null);
    if (model == null && selection != null) {
      return MangaSheet(
        key: const ValueKey('manga-ai-connect-sheet'),
        title: s.mangaAiConnect,
        subtitle: s.translationReaderSettings,
        height: 326,
        body: _body([
          if (selection.isLoading)
            const Center(child: CircularProgressIndicator())
          else
            _note(
              context,
              selection.hasError
                  ? s.mangaAiConfigFailed
                  : vendor != null
                  ? s.mangaAiServicePending
                  : s.mangaAiConnectNote,
              size: 14,
            ),
          _gap,
          _note(context, s.mangaAiReturn(widget.position)),
          _gap,
          MangaAiButton(
            selection.hasError ? s.mangaAiReload : s.mangaAiGoSettings,
            key: const ValueKey('manga-ai-service'),
            onPressed: selection.isLoading
                ? null
                : selection.hasError
                ? () => ref.invalidate(mangaTranslationModelProvider)
                : () => _action(MangaAiActionKind.settings),
          ),
          _gap,
          MangaAiButton(
            s.mangaAiReadOriginal,
            primary: false,
            onPressed: () => Navigator.pop(context),
          ),
        ]),
      );
    }
    final selectedPages = widget.draft.wholeChapter
        ? widget.allPages
        : widget.currentPages;
    final request = selectedPages == null || model == null
        ? null
        : MangaTranslationRequest(
            artworkId: widget.artworkId,
            model: model,
            sourceLanguage: widget.draft.source,
            targetLanguage: widget.draft.target,
            pages: selectedPages,
          );
    final canStart =
        widget.currentReady &&
        request != null &&
        widget.controller.canStart(request);
    return MangaSheet(
      key: const ValueKey('manga-ai-panel'),
      title: s.translationTitle,
      subtitle: widget.position,
      height: 545,
      body: _body([
        ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: Row(
            children: [
              Icon(
                Icons.check_circle_outline,
                color: context.mangaAccent,
                size: 16,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _note(
                  context,
                  sample == null ? s.mangaAiServiceReady : s.mangaDemoReady,
                  size: 13,
                ),
              ),
              if (sample == null)
                TextButton(
                  key: const ValueKey('manga-ai-service'),
                  style: TextButton.styleFrom(
                    foregroundColor: context.mangaAccent,
                    textStyle: context.mangaText(13),
                    padding: EdgeInsets.zero,
                  ),
                  onPressed: () => _action(MangaAiActionKind.settings),
                  child: Text(s.translationReaderSettings),
                ),
            ],
          ),
        ),
        _gap,
        _note(
          context,
          sample != null
              ? (widget.currentPages.every(
                      (p) => sample.originals(widget.artworkId, p) != null,
                    )
                    ? s.mangaDemoDisclosure
                    : s.mangaDemoUnsupported)
              : engine == null
              ? s.translationReaderNote
              : s.mangaAiDisclosure,
          size: 13,
        ),
        _gap,
        DecoratedBox(
          decoration: BoxDecoration(
            color: context.mangaCard,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Column(
            children: [
              _languageRow(
                s.mangaAiSource,
                widget.draft.source,
                MangaAiActionKind.source,
              ),
              _languageRow(
                s.mangaAiTarget,
                widget.draft.target,
                MangaAiActionKind.target,
              ),
            ],
          ),
        ),
        _gap,
        Text(
          s.mangaAiRange,
          style: context.mangaText(14, weight: FontWeight.w500),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: _range(
                false,
                widget.currentPages.length == 2
                    ? s.mangaAiSpread(
                        '${widget.currentPages.first.index + 1}',
                        '${widget.currentPages.last.index + 1}',
                      )
                    : s.mangaAiCurrent(
                        '${widget.currentPages.firstOrNull?.index == null ? '—' : widget.currentPages.first.index + 1}',
                      ),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _range(
                true,
                s.mangaAiChapter('${widget.allPages?.length ?? '—'}'),
              ),
            ),
          ],
        ),
        _gap,
        _note(
          context,
          widget.allPages == null && widget.draft.wholeChapter
              ? s.mangaAiMissingPages
              : s.mangaAiRangeNote,
        ),
        if (sample == null) _gap else const SizedBox(height: 16),
        MangaAiButton(
          widget.draft.wholeChapter
              ? s.mangaAiStartChapter
              : widget.currentPages.length == 2
              ? s.mangaAiStartSpread
              : s.mangaAiStartPage,
          key: const ValueKey('manga-ai-start'),
          detail: widget.draft.wholeChapter && widget.allPages != null
              ? s.displayPageCount(widget.allPages!.length)
              : null,
          onPressed: canStart
              ? () => Navigator.pop(
                  context,
                  MangaAiAction(MangaAiActionKind.start, request: request),
                )
              : null,
        ),
        _gap,
        _note(
          context,
          engine != null ? s.mangaDemoHint : s.mangaAiRenderingPending,
        ),
        if (widget.controller.request != null)
          TextButton(
            onPressed: () => _action(MangaAiActionKind.result),
            child: Text(s.mangaAiResult),
          ),
      ]),
    );
  }

  Widget _range(bool whole, String text) => TextButton(
    key: ValueKey(whole ? 'manga-ai-whole' : 'manga-ai-current'),
    onPressed: () => setState(() => widget.draft.wholeChapter = whole),
    style: context.mangaChoice(widget.draft.wholeChapter == whole),
    child: Text(text, textAlign: TextAlign.center),
  );
  Widget _languageRow(
    String title,
    MangaLanguage language,
    MangaAiActionKind action,
  ) => InkWell(
    key: ValueKey('manga-ai-${action.name}'),
    onTap: () => _action(action),
    child: ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 60),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            Expanded(child: _note(context, title, size: 14)),
            Expanded(
              child: Text(
                mangaLanguageLabel(context, language),
                style: context.mangaText(14),
                textAlign: TextAlign.end,
              ),
            ),
            const SizedBox(width: 8),
            Icon(Icons.chevron_right, size: 16, color: context.mangaSecondary),
          ],
        ),
      ),
    ),
  );
}

class MangaTranslationLanguageSheet extends StatefulWidget {
  const MangaTranslationLanguageSheet({
    required this.source,
    required this.draft,
    required this.engine,
    super.key,
  });
  final bool source;
  final MangaTranslationDraft draft;
  final MangaTranslationEngine? engine;
  @override
  State<MangaTranslationLanguageSheet> createState() => _LanguageState();
}

class _LanguageState extends State<MangaTranslationLanguageSheet> {
  late MangaLanguage _selected = widget.source
      ? widget.draft.source
      : widget.draft.target;
  @override
  Widget build(BuildContext context) {
    final s = context.l10n;
    final engine = widget.engine;
    final sample = engine is MangaSampleEngine ? engine : null;
    final supported = widget.source
        ? widget.engine?.sourceLanguages
        : widget.engine?.targetLanguages;
    final choices = MangaLanguage.values
        .where(
          (l) =>
              (widget.source || l != MangaLanguage.automatic) &&
              (supported?.contains(l) ?? true),
        )
        .toList();
    return MangaSheet(
      key: const ValueKey('manga-ai-language-sheet'),
      title: widget.source ? s.mangaAiSource : s.mangaAiTarget,
      subtitle: s.mangaAiLanguageSubtitle,
      height: widget.source ? (sample == null ? 536 : 328) : 484,
      body: _body([
        _note(
          context,
          s.mangaAiSourceValue(
            mangaLanguageLabel(context, widget.draft.source),
          ),
          size: 13,
        ),
        const SizedBox(height: 16),
        DecoratedBox(
          decoration: BoxDecoration(
            color: context.mangaCard,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Column(
            children: [
              for (final language in choices)
                InkWell(
                  key: ValueKey('manga-ai-language-${language.name}'),
                  onTap: () => setState(() => _selected = language),
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      minHeight: sample != null && !widget.source
                          ? 260 / choices.length
                          : 52,
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 12,
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  mangaLanguageLabel(context, language),
                                  style: context.mangaText(
                                    14,
                                    color: _selected == language
                                        ? context.mangaAccent
                                        : context.mangaInk,
                                  ),
                                ),
                                if (sample != null && !widget.source) ...[
                                  const SizedBox(height: 4),
                                  _note(context, sample.preview(language)),
                                ],
                              ],
                            ),
                          ),
                          Icon(
                            _selected == language
                                ? Icons.check_circle_outline
                                : Icons.radio_button_unchecked,
                            size: 20,
                            color: _selected == language
                                ? context.mangaAccent
                                : context.mangaSecondary,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        MangaAiButton(
          s.done,
          key: const ValueKey('manga-ai-language-done'),
          onPressed: choices.contains(_selected)
              ? () => Navigator.pop(
                  context,
                  MangaAiAction(
                    widget.source
                        ? MangaAiActionKind.source
                        : MangaAiActionKind.target,
                    language: _selected,
                  ),
                )
              : null,
        ),
      ]),
    );
  }
}

class MangaTranslationResultSheet extends StatelessWidget {
  const MangaTranslationResultSheet({required this.controller, super.key});
  final MangaTranslationController controller;
  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: controller,
    builder: (context, _) {
      final s = context.l10n, request = controller.request!;
      final single = controller.pages.length == 1;
      final page = controller.pages.first;
      final noText = single && page.phase == MangaTranslationPhase.noText;
      final failure = single && page.phase == MangaTranslationPhase.failed;
      final cancelled = controller.pages
          .where((p) => p.phase == MangaTranslationPhase.cancelled)
          .length;
      void action(MangaAiActionKind kind, {int? page}) =>
          Navigator.pop(context, MangaAiAction(kind, page: page));
      final title = noText
          ? s.mangaAiNoTextTitle
          : failure
          ? s.mangaAiFailedTitle
          : cancelled > 0
          ? s.mangaAiCancelledTitle
          : controller.failed.isNotEmpty
          ? s.mangaAiPartialTitle
          : s.mangaAiCompleteTitle;
      return MangaSheet(
        key: const ValueKey('manga-ai-result-sheet'),
        title: title,
        subtitle: noText
            ? s.mangaAiNoTextPosition('${page.page.index + 1}')
            : single
            ? '${s.mangaAiPagePosition('${page.page.index + 1}')} · ${mangaLanguageLabel(context, request.targetLanguage)}'
            : s.mangaAiTotal('${request.pages.length}'),
        height:
            48 +
            (noText
                ? 298
                : failure
                ? 320
                : 354 + math.min(controller.failed.length, 4) * 56),
        body: _body([
          if (noText) ...[
            _note(context, s.mangaAiNoTextNote, size: 13),
            _gap,
            MangaAiButton(
              s.mangaAiReadOriginal,
              key: const ValueKey('manga-ai-read-original'),
              onPressed: () => action(MangaAiActionKind.original),
            ),
            _gap,
            MangaAiButton(
              s.mangaAiRecognize,
              key: const ValueKey('manga-ai-recognize'),
              primary: false,
              onPressed: controller.running
                  ? null
                  : () => action(
                      MangaAiActionKind.recognize,
                      page: page.page.index,
                    ),
            ),
          ] else if (failure) ...[
            _note(
              context,
              page.failure == MangaTranslationFailure.timeout
                  ? s.mangaAiTimeoutNote
                  : page.failure == MangaTranslationFailure.invalidResult
                  ? s.mangaAiInvalidResultNote
                  : s.mangaAiFailureNote,
              size: 14,
            ),
            _gap,
            _note(context, s.mangaAiRetryNote('${page.page.index + 1}')),
            _gap,
            MangaAiButton(
              s.mangaAiRetryPage,
              key: const ValueKey('manga-ai-retry'),
              onPressed: controller.running
                  ? null
                  : () => action(MangaAiActionKind.retry),
            ),
            _gap,
            MangaAiButton(
              s.mangaAiReadOriginal,
              primary: false,
              key: const ValueKey('manga-ai-read-original'),
              onPressed: () => action(MangaAiActionKind.original),
            ),
          ] else ...[
            Text(
              s.mangaAiTranslatedCount('${controller.translated}'),
              style: context.mangaText(15, weight: FontWeight.w500),
            ),
            const SizedBox(height: 4),
            _note(
              context,
              s.mangaAiOtherCount(
                '${controller.noText}',
                '${controller.failed.length}',
              ),
              size: 13,
            ),
            _gap,
            if (cancelled > 0)
              _note(context, s.mangaAiCancelledCount('$cancelled')),
            if (controller.failed.isNotEmpty)
              Material(
                color: context.mangaCard,
                borderRadius: BorderRadius.circular(12),
                clipBehavior: Clip.antiAlias,
                child: Column(
                  children: [
                    for (final index in controller.failed)
                      InkWell(
                        key: ValueKey('manga-ai-failed-$index'),
                        onTap: () =>
                            action(MangaAiActionKind.page, page: index),
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(minHeight: 56),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 8,
                            ),
                            child: Row(
                              children: [
                                Icon(
                                  Icons.error_outline,
                                  size: 18,
                                  color: context.mangaSecondary,
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Text(
                                    s.mangaAiPagePosition('${index + 1}'),
                                    style: context.mangaText(14),
                                  ),
                                ),
                                Text(
                                  s.mangaAiViewOriginal,
                                  style: context.mangaText(
                                    13,
                                    color: context.mangaAccent,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Icon(
                                  Icons.chevron_right,
                                  size: 16,
                                  color: context.mangaSecondary,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            _gap,
            if (controller.failed.isNotEmpty) ...[
              MangaAiButton(
                s.mangaAiRetryFailed('${controller.failed.length}'),
                key: const ValueKey('manga-ai-retry'),
                onPressed: controller.running
                    ? null
                    : () => action(MangaAiActionKind.retry),
              ),
              _gap,
            ],
            if (cancelled > 0) ...[
              MangaAiButton(
                s.mangaAiResume('$cancelled'),
                key: const ValueKey('manga-ai-resume'),
                onPressed: controller.running
                    ? null
                    : () => action(MangaAiActionKind.resume),
              ),
              _gap,
            ],
            if (controller.engine is MangaSampleEngine &&
                controller.translated > 0)
              MangaAiButton(
                s.mangaDemoContinue,
                primary: false,
                key: const ValueKey('manga-ai-continue'),
                onPressed: () => action(MangaAiActionKind.translated),
              )
            else
              MangaAiButton(
                s.mangaAiReadOriginal,
                primary: false,
                key: const ValueKey('manga-ai-read-original'),
                onPressed: () => action(MangaAiActionKind.original),
              ),
            _gap,
            _note(context, s.mangaAiPreserve),
          ],
          TextButton(
            key: const ValueKey('manga-ai-new'),
            onPressed: () => action(MangaAiActionKind.fresh),
            style: TextButton.styleFrom(
              foregroundColor: context.mangaAccent,
              textStyle: context.mangaText(13),
            ),
            child: Text(s.mangaAiNew),
          ),
        ]),
      );
    },
  );
}

class MangaTranslationTaskBar extends StatelessWidget {
  const MangaTranslationTaskBar({
    required this.controller,
    required this.onResult,
    super.key,
  });
  final MangaTranslationController controller;
  final VoidCallback onResult;
  @override
  Widget build(BuildContext context) {
    final s = context.l10n;
    return Container(
      key: const ValueKey('manga-ai-task-bar'),
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 22),
      decoration: BoxDecoration(
        color: const Color(0xeb0b0c0e),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48),
            child: Row(
              children: [
                SizedBox(
                  width: 20,
                  height: 20,
                  child: controller.running
                      ? const CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        )
                      : const Icon(
                          Icons.info_outline,
                          size: 20,
                          color: Colors.white,
                        ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        controller.running
                            ? s.mangaAiRunning(
                                '${controller.completed}',
                                '${controller.pages.length}',
                              )
                            : s.mangaAiFinished,
                        style: context.mangaText(14, color: Colors.white),
                      ),
                      Text(
                        controller.currentPage != null
                            ? s.mangaAiProcessing(
                                '${controller.currentPage! + 1}',
                              )
                            : s.mangaAiResult,
                        style: context.mangaText(
                          12,
                          color: const Color(0xffc3c8d0),
                        ),
                      ),
                    ],
                  ),
                ),
                TextButton(
                  key: ValueKey(
                    controller.running ? 'manga-ai-cancel' : 'manga-ai-result',
                  ),
                  onPressed: controller.running ? controller.cancel : onResult,
                  style: TextButton.styleFrom(
                    minimumSize: const Size(48, 48),
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    foregroundColor: Colors.white,
                  ).withoutPressOverlay(),
                  child: Text(
                    controller.running ? s.mangaAiCancel : s.mangaAiResult,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w400,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          LinearProgressIndicator(
            value: controller.pages.length > 1
                ? controller.completed / controller.pages.length
                : controller.running
                ? null
                : controller.completed.toDouble(),
            minHeight: 4,
            borderRadius: BorderRadius.circular(2),
            backgroundColor: const Color(0x38ffffff),
            color: context.mangaActions.fill,
          ),
        ],
      ),
    );
  }
}

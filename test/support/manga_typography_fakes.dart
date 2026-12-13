import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/core/network/cancellation_signal.dart';
import 'package:pixivo/features/manga/domain/manga_translation.dart';
import 'package:pixivo/features/manga/presentation/manga_text_layout.dart';

import 'manga_reader_fakes.dart';
import 'manga_translation_fakes.dart';

class SyntheticMangaRegionEngine extends SyntheticMangaTranslationEngine
    implements MangaRegionTranslationEngine {
  SyntheticMangaRegionEngine({this.outside = false, this.longText = false}) {
    response = (r, p) => MangaTranslationResult(
      page: p,
      target: r.targetLanguage,
      noText: false,
      regions: syntheticMangaRegions(
        english: r.targetLanguage == MangaLanguage.english,
        outside: outside,
        longText: longText,
      ),
    );
  }
  final bool outside, longText;
  final regionCalls =
      <
        ({
          MangaTranslationRequest request,
          MangaTranslationPage page,
          MangaTranslationRegion region,
          CancellationSignal signal,
        })
      >[];
  Completer<MangaRegionRevision>? regionGate;
  bool failRegion = false;
  MangaRegionRevision Function(
    MangaTranslationPage,
    MangaTranslationRegion,
    MangaLanguage,
  )?
  revision;
  @override
  Future<MangaRegionRevision> translateRegion(
    MangaTranslationRequest request,
    MangaTranslationPage page,
    MangaTranslationRegion region,
    CancellationSignal cancellation,
  ) async {
    regionCalls.add((
      request: request,
      page: page,
      region: region,
      signal: cancellation,
    ));
    if (failRegion) throw StateError('Synthetic failure: must not be shown');
    if (regionGate != null) return regionGate!.future;
    return revision?.call(page, region, request.targetLanguage) ??
        MangaRegionRevision(
          page: page,
          target: request.targetLanguage,
          regionId: region.id,
          translated: '新的合成译文。',
        );
  }
}

List<MangaTranslationRegion> syntheticMangaRegions({
  bool english = false,
  bool outside = false,
  bool longText = false,
}) => [
  for (var i = 0; i < 3; i++)
    MangaTranslationRegion(
      id: 'r${i + 1}',
      original: ['え？', 'また会えた。', 'ずっと待っていた。'][i],
      translated: english
          ? [
              'Huh?',
              "It's good to see you again.",
              'I have been waiting here for you for a long time.',
            ][i]
          : longText && i == 1
          ? '这是一段必须完整阅读、不能强行裁切的合成译文。' * 30
          : ['咦？', '又见到你了。', '嗯，等你好久了。'][i],
      x: [.69, .80, .43][i],
      y: [.48, .74, .74][i],
      width: i > 0 && english ? .09 : .16,
      height: .18,
      kind: MangaRegionKind.dialogue,
      shape: MangaRegionShape.rectangle,
      insideBubble: true,
      sourceLanguage: MangaLanguage.japanese,
      cleanupVerified: true,
      backgroundRgb: 0xffffff,
    ),
  if (outside)
    MangaTranslationRegion(
      id: 'r4',
      original: 'あの日から、雨の匂いが少しだけ好きになった。',
      translated: english
          ? 'Since that day, I have grown a little fonder of the smell of rain.'
          : '从那天起，我开始有一点喜欢雨的气息。',
      x: .05,
      y: .04,
      width: .5,
      height: .13,
      kind: MangaRegionKind.narration,
      sourceLanguage: MangaLanguage.japanese,
    ),
];

Future<MangaFixture> mountTranslatedManga(
  WidgetTester t, {
  SyntheticMangaRegionEngine? engine,
  bool vertical = true,
  bool whole = false,
  MangaLanguage target = MangaLanguage.simplifiedChinese,
  MangaReaderLocal? local,
  Size size = const Size(390, 844),
  double scale = 1,
  GlobalKey? captureKey,
}) async {
  final f = MangaFixture(
    translations: engine ?? SyntheticMangaRegionEngine(),
    translationSettings: MangaTranslationMemorySettings(),
    local: local,
    typesetter: MangaTypesetter(verticalEnabled: vertical),
  );
  await f.mount(t, size: size, scale: scale, captureKey: captureKey);
  await showMangaControls(t);
  await mangaTap(t, 'manga-translation');
  if (target != MangaLanguage.simplifiedChinese) {
    await mangaTap(t, 'manga-ai-target');
    await mangaTap(t, 'manga-ai-language-${target.name}');
    await mangaTap(t, 'manga-ai-language-done');
  }
  if (whole) await mangaTap(t, 'manga-ai-whole');
  await mangaTap(t, 'manga-ai-start');
  return f;
}

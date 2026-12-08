import 'dart:async';

import 'package:pixivo/core/network/cancellation_signal.dart';
import 'package:pixivo/features/manga/domain/manga_translation.dart';
import 'package:pixivo/features/translation/domain/translation_configuration.dart';

TranslationVendor syntheticTranslationVendor({
  int version = 1,
  String model = 'synthetic-text',
}) => TranslationVendor(
  id: 'synthetic-vendor',
  name: '合成翻译服务',
  baseUrl: 'https://translator.invalid',
  requiresKey: false,
  version: version,
  models: [TranslationModel(model)],
  selectedModel: model,
  testedModels: [model],
);

class MangaTranslationMemorySettings implements TranslationRepository {
  MangaTranslationMemorySettings({bool configured = true})
    : directory = TranslationDirectory(
        vendors: configured ? [syntheticTranslationVendor()] : const [],
        active: configured ? syntheticTranslationVendor() : null,
      );
  TranslationDirectory directory;
  bool failRead = false;
  int reads = 0, credentialReads = 0;
  Completer<TranslationDirectory>? readGate;
  @override
  Future<TranslationDirectory> read() async {
    reads++;
    if (failRead) throw StateError('Synthetic settings failure');
    return readGate == null ? directory : await readGate!.future;
  }

  @override
  Future<String?> credential(String reference) async {
    credentialReads++;
    throw StateError('Reader must never request credentials');
  }

  @override
  Future<TranslationDirectory> save(
    TranslationDirectory next, {
    required int expectedRevision,
    Map<String, String> credentials = const {},
  }) async => directory = next;
}

class SyntheticMangaTranslationEngine implements MangaTranslationEngine {
  final calls =
      <
        ({
          MangaTranslationRequest request,
          MangaTranslationPage page,
          CancellationSignal signal,
        })
      >[];
  final failures = <int>{};
  final empty = <int>{};
  final gates = <int, Completer<MangaTranslationResult>>{};
  MangaTranslationResult Function(
    MangaTranslationRequest,
    MangaTranslationPage,
  )?
  response;
  @override
  Set<MangaLanguage> sourceLanguages = MangaLanguage.values.toSet();
  @override
  Set<MangaLanguage> targetLanguages = MangaLanguage.values
      .where((l) => l != MangaLanguage.automatic)
      .toSet();
  @override
  int maximumPages = 200;
  @override
  Future<MangaTranslationResult> translate(
    MangaTranslationRequest request,
    MangaTranslationPage page,
    CancellationSignal cancellation,
  ) async {
    calls.add((request: request, page: page, signal: cancellation));
    if (gates[page.index] case final gate?) return gate.future;
    if (failures.contains(page.index)) {
      throw StateError(
        'Synthetic failure with untrusted text that must not reach UI',
      );
    }
    return response?.call(request, page) ??
        result(request, page, noText: empty.contains(page.index));
  }

  static MangaTranslationResult result(
    MangaTranslationRequest request,
    MangaTranslationPage page, {
    bool noText = false,
  }) => MangaTranslationResult(
    page: page,
    target: request.targetLanguage,
    noText: noText,
    regions: noText
        ? const []
        : [
            MangaTranslationRegion(
              id: 'synthetic-region-0',
              original: 'Synthetic original.',
              translated: '合成译文。',
              x: .1,
              y: .1,
              width: .3,
              height: .2,
            ),
          ],
  );
}

MangaTranslationRequest syntheticMangaRequest({
  List<int> indexes = const [1, 0, 2],
  MangaLanguage target = MangaLanguage.simplifiedChinese,
  MangaLanguage from = MangaLanguage.automatic,
  int version = 1,
  String source = 'original',
}) => MangaTranslationRequest(
  artworkId: 'synthetic-manga',
  model: MangaTranslationModel(
    'synthetic-vendor',
    version,
    'synthetic-text-$version',
  ),
  sourceLanguage: from,
  targetLanguage: target,
  pages: [
    for (final index in indexes)
      MangaTranslationPage(
        index,
        Uri.parse('asset:synthetic/$source-$index.png'),
      ),
  ],
);

import '../../../core/network/cancellation_signal.dart';

enum MangaLanguage {
  automatic,
  simplifiedChinese,
  traditionalChinese,
  english,
  japanese,
  korean,
}

enum MangaTranslationPhase {
  queued,
  processing,
  translated,
  noText,
  failed,
  cancelled,
}

enum MangaTranslationFailure {
  unavailable,
  invalidSource,
  timeout,
  request,
  invalidResult,
}

enum MangaRegionKind {
  dialogue,
  narration,
  offscreen,
  sign,
  soundEffect,
  unknown,
}

enum MangaRegionShape { rectangle, irregular }

enum MangaTextDirection { horizontal, vertical }

final class MangaTranslationException implements Exception {
  const MangaTranslationException(this.failure);
  final MangaTranslationFailure failure;
}

/// Public identity only: no endpoint, credential value or credential reference.
final class MangaTranslationModel {
  const MangaTranslationModel(this.vendorId, this.version, this.modelId);
  final String vendorId, modelId;
  final int version;
}

final class MangaTranslationPage {
  const MangaTranslationPage(this.index, this.source);
  final int index;
  final Uri source;
}

final class MangaTranslationRegion {
  const MangaTranslationRegion({
    required this.id,
    required this.original,
    required this.translated,
    required this.x,
    required this.y,
    required this.width,
    required this.height,
    this.kind = MangaRegionKind.unknown,
    this.shape = MangaRegionShape.irregular,
    this.direction = MangaTextDirection.horizontal,
    this.insideBubble = false,
    this.sourceLanguage = MangaLanguage.automatic,
    this.cleanupVerified = false,
    this.backgroundRgb,
  });
  final String id, original, translated;
  final MangaRegionKind kind;
  final MangaRegionShape shape;
  final MangaTextDirection direction;
  final bool insideBubble;
  final MangaLanguage sourceLanguage;

  /// Only a verified adapter may assert a uniform, safely cleared rectangle.
  /// Missing or uncertain cleanup leaves the original pixels untouched.
  final bool cleanupVerified;
  final int? backgroundRgb;
  bool get canOverlay =>
      cleanupVerified &&
      backgroundRgb != null &&
      shape == MangaRegionShape.rectangle &&
      kind != MangaRegionKind.soundEffect &&
      kind != MangaRegionKind.unknown;

  MangaTranslationRegion withTranslation(String value) =>
      MangaTranslationRegion(
        id: id,
        original: original,
        translated: value,
        x: x,
        y: y,
        width: width,
        height: height,
        kind: kind,
        shape: shape,
        direction: direction,
        insideBubble: insideBubble,
        sourceLanguage: sourceLanguage,
        cleanupVerified: cleanupVerified,
        backgroundRgb: backgroundRgb,
      );

  /// Normalized source-image coordinates. Rendering is an independent capability.
  final double x, y, width, height;
  bool get valid =>
      id.isNotEmpty &&
      id.length <= 128 &&
      original.trim().isNotEmpty &&
      translated.trim().isNotEmpty &&
      original.length <= 10000 &&
      translated.length <= 10000 &&
      (backgroundRgb == null ||
          (backgroundRgb! >= 0 && backgroundRgb! <= 0xffffff)) &&
      [x, y, width, height].every((v) => v.isFinite) &&
      x >= 0 &&
      y >= 0 &&
      width > 0 &&
      height > 0 &&
      x + width <= 1 &&
      y + height <= 1;
}

final class MangaTranslationResult {
  MangaTranslationResult({
    required this.page,
    required this.target,
    required this.noText,
    Iterable<MangaTranslationRegion> regions = const [],
  }) : regions = List.unmodifiable(regions);
  final MangaTranslationPage page;
  final MangaLanguage target;
  final bool noText;
  final List<MangaTranslationRegion> regions;
  bool matches(MangaTranslationPage input, MangaLanguage language) =>
      page.index == input.index &&
      page.source == input.source &&
      target == language &&
      (noText
          ? regions.isEmpty
          : regions.isNotEmpty &&
                regions.length <= 200 &&
                regions.every((r) => r.valid) &&
                regions.map((r) => r.id).toSet().length == regions.length);
}

final class MangaTranslationRequest {
  MangaTranslationRequest({
    required this.artworkId,
    required this.model,
    required this.sourceLanguage,
    required this.targetLanguage,
    required Iterable<MangaTranslationPage> pages,
  }) : pages = List.unmodifiable(pages);
  final String artworkId;
  final MangaTranslationModel model;
  final MangaLanguage sourceLanguage, targetLanguage;

  /// Fixed when explicitly started; later reading or settings changes cannot add pages.
  final List<MangaTranslationPage> pages;
}

/// Inject only a verified OCR/translation adapter. Production has no default adapter.
abstract interface class MangaTranslationEngine {
  Set<MangaLanguage> get sourceLanguages;
  Set<MangaLanguage> get targetLanguages;
  int get maximumPages;
  Future<MangaTranslationResult> translate(
    MangaTranslationRequest request,
    MangaTranslationPage page,
    CancellationSignal cancellation,
  );
}

/// Local dialogue printed over the bundled artwork, separate from OCR output.
/// A null page is outside the sample. An empty page has no dialogue.
abstract interface class MangaSampleEngine implements MangaTranslationEngine {
  MangaTranslationModel get model;
  String preview(MangaLanguage target);
  List<MangaTranslationRegion>? originals(
    String artworkId,
    MangaTranslationPage page,
  );
}

/// Optional capability. A page-only adapter must not be used for region retry.
abstract interface class MangaRegionTranslationEngine {
  Future<MangaRegionRevision> translateRegion(
    MangaTranslationRequest request,
    MangaTranslationPage page,
    MangaTranslationRegion region,
    CancellationSignal cancellation,
  );
}

final class MangaRegionRevision {
  const MangaRegionRevision({
    required this.page,
    required this.target,
    required this.regionId,
    required this.translated,
  });
  final MangaTranslationPage page;
  final MangaLanguage target;
  final String regionId, translated;
}

final class MangaTranslationPageState {
  const MangaTranslationPageState(
    this.page,
    this.phase, {
    this.result,
    this.failure,
  });
  final MangaTranslationPage page;
  final MangaTranslationPhase phase;
  final MangaTranslationResult? result;
  final MangaTranslationFailure? failure;
  bool get complete =>
      phase == MangaTranslationPhase.translated ||
      phase == MangaTranslationPhase.noText;
}

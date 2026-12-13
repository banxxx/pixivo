import '../../../core/network/cancellation_signal.dart';
import '../../artworks/data/demo_artworks.dart';
import '../domain/manga_translation.dart';

/// No image decoding, configuration lookup or I/O. Only the white inset of
/// each synthetic speech bubble is safe to paint over.
final class DemoMangaTranslation
    implements MangaSampleEngine, MangaRegionTranslationEngine {
  @override
  final model = const MangaTranslationModel('demo', 1, 'sample-dialogue');
  @override
  final sourceLanguages = const {
    MangaLanguage.automatic,
    MangaLanguage.japanese,
  };
  @override
  final targetLanguages = const {
    MangaLanguage.simplifiedChinese,
    MangaLanguage.traditionalChinese,
    MangaLanguage.english,
  };
  @override
  int get maximumPages => 4;

  // A retry keeps the same request. New readers and tasks start independently.
  final _failed = Expando<bool>();
  static const _lines = [
    ('えっ？', '咦？', '咦？', 'Huh?', '诶？', '誒？', 'Oh?'),
    (
      'また会えたね。',
      '又见到你了。',
      '又見到你了。',
      'Hi again!',
      '又见面了。',
      '又見面了。',
      'We meet again!',
    ),
    (
      'ずっと待ってたよ。',
      '嗯，等你好久了。',
      '嗯，等你好久了。',
      'I waited for you.',
      '我一直在等你。',
      '我一直在等你。',
      'I was waiting.',
    ),
    (
      '雨がやんだね。',
      '雨停了呢。',
      '雨停了呢。',
      'It stopped.',
      '雨停了。',
      '雨停了。',
      'No more rain.',
    ),
    ('さあ、行こう。', '我们走吧。', '我們走吧。', 'Let’s go.', '走吧。', '走吧。', 'Shall we?'),
  ];
  static const _areas = [
    (274 / 390, .546, 48 / 390, .089),
    (306 / 390, .67, 60 / 390, .118),
    (166 / 390, .67, 60 / 390, .118),
  ];
  // Longer source lines on pages 3–4 need room even on square assets.
  static const _laterAreas = [(.69, .24, .22, .24), (.15, .49, .22, .24)];
  static const _pages = [
    [0, 1, 2],
    <int>[],
    [3, 4],
    [4],
  ];

  @override
  List<MangaTranslationRegion>? originals(
    String artworkId,
    MangaTranslationPage page,
  ) {
    final chapter = demoMangaDetails
        .where((d) => d.artwork.id == artworkId)
        .firstOrNull;
    final index = page.index;
    if (chapter == null ||
        index < 0 ||
        index >= _pages.length ||
        index >= chapter.pages.length ||
        chapter.pages[index].index != index ||
        page.source.scheme != 'asset' ||
        chapter.pages[index].images.original != page.source) {
      return null;
    }
    final areas = index < 2 ? _areas : _laterAreas;
    return [
      for (final (position, line) in _pages[index].indexed)
        MangaTranslationRegion(
          id: 'line-$line',
          original: _lines[line].$1,
          translated: _lines[line].$1,
          x: areas[position].$1,
          y: areas[position].$2,
          width: areas[position].$3,
          height: areas[position].$4,
          sourceLanguage: MangaLanguage.japanese,
          kind: MangaRegionKind.dialogue,
          direction: MangaTextDirection.vertical,
          shape: MangaRegionShape.rectangle,
          insideBubble: true,
          cleanupVerified: true,
          backgroundRgb: 0xffffff,
        ),
    ];
  }

  List<MangaTranslationRegion> _checked(
    MangaTranslationRequest request,
    MangaTranslationPage page,
  ) {
    final originalsForPage = originals(request.artworkId, page);
    if (originalsForPage == null ||
        request.model.vendorId != model.vendorId ||
        request.model.version != model.version ||
        request.model.modelId != model.modelId ||
        !sourceLanguages.contains(request.sourceLanguage) ||
        !targetLanguages.contains(request.targetLanguage) ||
        !request.pages.any(
          (p) => p.index == page.index && p.source == page.source,
        )) {
      throw const MangaTranslationException(
        MangaTranslationFailure.invalidSource,
      );
    }
    return originalsForPage;
  }

  @override
  String preview(MangaLanguage target) => _text(1, target);

  String _text(int line, MangaLanguage language, {String? previous}) {
    final item = _lines[line];
    final (first, alternate) = switch (language) {
      MangaLanguage.simplifiedChinese => (item.$2, item.$5),
      MangaLanguage.traditionalChinese => (item.$3, item.$6),
      MangaLanguage.english => (item.$4, item.$7),
      _ => throw const MangaTranslationException(
        MangaTranslationFailure.unavailable,
      ),
    };
    return previous == first ? alternate : first;
  }

  @override
  Future<MangaTranslationResult> translate(
    MangaTranslationRequest request,
    MangaTranslationPage page,
    CancellationSignal cancellation,
  ) async {
    cancellation.throwIfCancelled();
    final regions = _checked(request, page);
    await Future<void>.delayed(const Duration(milliseconds: 850));
    cancellation.throwIfCancelled();
    if (page.index == 2 && _failed[request] != true) {
      _failed[request] = true;
      throw const MangaTranslationException(MangaTranslationFailure.request);
    }
    return MangaTranslationResult(
      page: page,
      target: request.targetLanguage,
      noText: regions.isEmpty,
      regions: [
        for (final (i, region) in regions.indexed)
          region.withTranslation(
            _text(_pages[page.index][i], request.targetLanguage),
          ),
      ],
    );
  }

  @override
  Future<MangaRegionRevision> translateRegion(
    MangaTranslationRequest request,
    MangaTranslationPage page,
    MangaTranslationRegion region,
    CancellationSignal cancellation,
  ) async {
    cancellation.throwIfCancelled();
    final index = _checked(
      request,
      page,
    ).indexWhere((r) => r.id == region.id && r.original == region.original);
    if (index < 0) {
      throw const MangaTranslationException(
        MangaTranslationFailure.invalidSource,
      );
    }
    await Future<void>.delayed(const Duration(milliseconds: 450));
    cancellation.throwIfCancelled();
    return MangaRegionRevision(
      page: page,
      target: request.targetLanguage,
      regionId: region.id,
      translated: _text(
        _pages[page.index][index],
        request.targetLanguage,
        previous: region.translated,
      ),
    );
  }
}

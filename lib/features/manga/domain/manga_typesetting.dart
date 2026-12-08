import 'manga_translation.dart';

enum MangaLayoutMode { automatic, horizontal, vertical }

enum MangaColumnOrder { rightToLeft, leftToRight }

enum MangaLayoutScope { region, page, translatedChapter }

enum MangaLayoutFallback {
  unsafeBackground,
  unsupportedVertical,
  tooSmall,
  overlap,
}

final class MangaLayoutOptions {
  const MangaLayoutOptions({
    this.mode = MangaLayoutMode.automatic,
    this.columns = MangaColumnOrder.rightToLeft,
  });
  final MangaLayoutMode mode;
  final MangaColumnOrder columns;
}

/// Immutable content identity prevents layout/undo crossing a changed image or text.
typedef MangaRegionKey = ({
  String artwork,
  Uri source,
  int page,
  MangaLanguage from,
  MangaLanguage to,
  String id,
  String original,
  String text,
  double x,
  double y,
  double width,
  double height,
});

final class MangaLayoutTarget {
  const MangaLayoutTarget({
    required this.artwork,
    required this.from,
    required this.result,
    required this.region,
  });
  final String artwork;
  final MangaLanguage from;
  final MangaTranslationResult result;
  final MangaTranslationRegion region;
  MangaRegionKey get key => (
    artwork: artwork,
    source: result.page.source,
    page: result.page.index,
    from: from,
    to: result.target,
    id: region.id,
    original: region.original,
    text: region.translated,
    x: region.x,
    y: region.y,
    width: region.width,
    height: region.height,
  );
}

final class MangaLayoutChange {
  const MangaLayoutChange(this.applied, this.skipped);
  final int applied, skipped;
}

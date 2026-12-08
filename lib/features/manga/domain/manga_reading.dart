import 'dart:math' as math;

import '../../artworks/domain/artwork.dart';
import '../../artworks/domain/artwork_detail.dart';
import '../../artworks/domain/artwork_page.dart';

enum MangaReadingMode { leftToRight, rightToLeft, continuous }

enum MangaImageFit { screen, width }

final class MangaReadingPreferences {
  const MangaReadingPreferences({
    this.mode = MangaReadingMode.rightToLeft,
    this.doublePage = false,
    this.imageFit = MangaImageFit.screen,
    this.showPageNumber = false,
    this.rememberPosition = true,
  });
  final MangaReadingMode mode;
  final bool doublePage;
  final MangaImageFit imageFit;
  final bool showPageNumber, rememberPosition;

  MangaReadingPreferences copyWith({
    MangaReadingMode? mode,
    bool? doublePage,
    MangaImageFit? imageFit,
    bool? showPageNumber,
    bool? rememberPosition,
  }) => MangaReadingPreferences(
    mode: mode ?? this.mode,
    doublePage: doublePage ?? this.doublePage,
    imageFit: imageFit ?? this.imageFit,
    showPageNumber: showPageNumber ?? this.showPageNumber,
    rememberPosition: rememberPosition ?? this.rememberPosition,
  );
}

/// Logical indexes always follow meta_pages, independently of screen direction.
final class MangaPages {
  MangaPages(ArtworkDetail detail)
    : pages = {for (final page in detail.pages) page.index: page},
      declaredCount = detail.artwork.pageCount {
    if (pages.isEmpty && detail.artwork.pageCount == 1) {
      pages[0] = ArtworkPage(
        index: 0,
        images: detail.artwork.images,
        size: detail.artwork.size,
      );
    }
    final available = pages.isEmpty ? 1 : pages.keys.reduce(math.max) + 1;
    length = math.max(declaredCount ?? 1, available);
    // A malformed response must not build an unbounded page index.
    if (length > 10000) throw const FormatException('Too many manga pages.');
  }
  final Map<int, ArtworkPage> pages;
  final int? declaredCount;
  late final int length;
  bool get totalKnown => declaredCount != null && declaredCount! >= length;
  int restoreIndex(int index) => index.clamp(0, length - 1);
  bool contains(int index) => index >= 0 && index < length;
  List<int> spread(int index, {required bool doublePage}) => [
    index,
    if (doublePage && index + 1 < length) index + 1,
  ];
}

final class MangaReadingProgress {
  MangaReadingProgress({
    required this.artwork,
    required this.pageIndex,
    required this.updatedAt,
    this.pageCount,
    this.completed = false,
  }) {
    if (pageIndex < 0 ||
        (pageCount != null && (pageCount! < 1 || pageIndex >= pageCount!))) {
      throw const FormatException('Invalid manga progress.');
    }
  }
  final Artwork artwork;
  final int pageIndex;
  final int? pageCount;
  final bool completed;
  final DateTime updatedAt;
}

final class MangaReadingLibrary {
  MangaReadingLibrary({
    this.preferences = const MangaReadingPreferences(),
    List<MangaReadingProgress> entries = const [],
  }) : entries = List.unmodifiable(entries);
  final MangaReadingPreferences preferences;
  final List<MangaReadingProgress> entries;
  MangaReadingProgress? forArtwork(String id) =>
      entries.where((entry) => entry.artwork.id == id).firstOrNull;
  MangaReadingProgress? forSeries(String id) =>
      entries.where((entry) => entry.artwork.series?.id == id).firstOrNull;
}

abstract interface class MangaReadingRepository {
  Future<MangaReadingLibrary> read();
  Future<void> savePreferences(MangaReadingPreferences value);
  Future<void> saveProgress(MangaReadingProgress value);
  Future<void> removeProgress(String artworkId);
}

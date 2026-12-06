import 'package:flutter_test/flutter_test.dart';
import 'package:pixivo/features/artworks/data/demo_artworks.dart';
import 'package:pixivo/features/artworks/domain/artwork.dart';
import 'package:pixivo/features/artworks/domain/artwork_detail.dart';
import 'package:pixivo/features/manga/domain/manga_reading.dart';

void main() {
  test('missing pages preserve logical indexes and known total', () {
    final original = demoMangaDetails.first;
    final pages = MangaPages(
      ArtworkDetail(
        artwork: original.artwork,
        pages: [original.pages[0], original.pages[2]],
      ),
    );
    expect(pages.length, 4);
    expect(pages.pages[1], isNull);
    expect(pages.pages[2]?.index, 2);
    expect(pages.totalKnown, isTrue);
    expect(pages.restoreIndex(99), 3);
    expect(pages.restoreIndex(-1), 0);
  });
  test(
    'unknown total keeps available page range without claiming completion',
    () {
      final original = demoMangaDetails.first;
      final work = Artwork(
        id: original.artwork.id,
        title: original.artwork.title,
        artist: original.artwork.artist,
        images: original.artwork.images,
      );
      final pages = MangaPages(
        ArtworkDetail(artwork: work, pages: original.pages),
      );
      expect(pages.totalKnown, isFalse);
      expect(pages.length, 4);
    },
  );
  test('spreads keep logical order with odd final page', () {
    final pages = MangaPages(demoMangaDetails.first);
    expect(pages.spread(0, doublePage: true), [0, 1]);
    expect(pages.spread(3, doublePage: true), [3]);
    expect(pages.spread(2, doublePage: false), [2]);
  });
  for (final index in [-1, 4]) {
    test('invalid saved index $index is rejected', () {
      expect(
        () => MangaReadingProgress(
          artwork: demoMangaDetails.first.artwork,
          pageIndex: index,
          pageCount: 4,
          updatedAt: DateTime.utc(2026),
        ),
        throwsFormatException,
      );
    });
  }
}

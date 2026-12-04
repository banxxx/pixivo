import 'package:flutter_test/flutter_test.dart';
import 'package:pixivo/features/artworks/domain/image_variants.dart';
import 'package:pixivo/features/artworks/presentation/artwork_image_source.dart';

void main() {
  test(
    'list and detail use previews and original needs an explicit request',
    () {
      final medium = Uri.parse('https://images.example.invalid/medium.webp');
      final large = Uri.parse('https://images.example.invalid/large.webp');
      final original = Uri.parse('https://images.example.invalid/original.png');
      final images = ImageVariants(
        medium: medium,
        large: large,
        original: original,
      );
      expect(selectArtworkImage(images), medium);
      expect(
        selectArtworkImage(images, usage: ArtworkImageUsage.detail),
        large,
      );
      expect(
        selectArtworkImage(images, usage: ArtworkImageUsage.original),
        original,
      );
    },
  );

  test('original-only metadata has no automatically selected preview', () {
    final original = Uri.parse('https://images.example.invalid/original.png');
    final images = ImageVariants(original: original);
    expect(selectArtworkImage(images), isNull);
    expect(selectArtworkImage(images, usage: ArtworkImageUsage.detail), isNull);
    expect(
      selectArtworkImage(images, usage: ArtworkImageUsage.original),
      original,
    );
  });

  test('missing original falls back to an actual returned preview', () {
    final preview = Uri.parse('asset:///assets/demo/synthetic.webp');
    final images = ImageVariants(medium: preview);
    for (final usage in ArtworkImageUsage.values) {
      expect(selectArtworkImage(images, usage: usage), preview);
    }
    final square = Uri.parse('https://images.example.invalid/square.jpg');
    expect(selectArtworkImage(ImageVariants(squareMedium: square)), square);
    for (final usage in ArtworkImageUsage.values) {
      expect(selectArtworkImage(const ImageVariants(), usage: usage), isNull);
    }
  });
}

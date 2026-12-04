import 'image_size.dart';
import 'image_variants.dart';

final class ArtworkPage {
  ArtworkPage({required this.index, required this.images, this.size}) {
    if (index < 0) {
      throw ArgumentError.value(
        index,
        'index',
        'A page index must be non-negative.',
      );
    }
  }

  final int index;
  final ImageVariants images;
  final ImageSize? size;
}

import 'artwork.dart';
import 'artwork_page.dart';

final class ArtworkDetail {
  ArtworkDetail({
    required this.artwork,
    List<ArtworkPage> pages = const [],
    this.caption = '',
    this.snapshotSavedAt,
  }) : pages = List<ArtworkPage>.unmodifiable(pages);

  final Artwork artwork;
  final List<ArtworkPage> pages;
  final String caption;
  final DateTime? snapshotSavedAt;
}

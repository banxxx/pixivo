import '../../artworks/domain/artwork.dart';

final class TrendingTag {
  const TrendingTag({required this.name, this.translatedName, this.artwork});

  final String name;
  final String? translatedName;
  final Artwork? artwork;
}

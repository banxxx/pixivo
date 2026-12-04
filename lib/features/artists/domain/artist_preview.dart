import '../../artworks/domain/artist.dart';
import '../../artworks/domain/artwork.dart';

final class ArtistPreview {
  ArtistPreview({required this.artist, List<Artwork> artworks = const []})
    : artworks = List.unmodifiable(artworks);

  final Artist artist;
  final List<Artwork> artworks;
}

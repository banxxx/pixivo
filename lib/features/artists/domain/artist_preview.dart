import '../../artworks/domain/artist.dart';
import '../../artworks/domain/artwork.dart';

final class ArtistPreview {
  ArtistPreview({
    required this.artist,
    this.accountName,
    List<Artwork> artworks = const [],
  }) : artworks = List.unmodifiable(artworks);

  final Artist artist;
  final String? accountName;
  final List<Artwork> artworks;
}

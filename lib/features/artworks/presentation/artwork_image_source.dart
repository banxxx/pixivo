import '../domain/image_variants.dart';

enum ArtworkImageUsage { thumbnail, detail, original }

/// Uses only resource URLs present in metadata. Originals require an explicit
/// request, including when the server supplies no preview variant.
Uri? selectArtworkImage(
  ImageVariants images, {
  ArtworkImageUsage usage = ArtworkImageUsage.thumbnail,
}) => switch (usage) {
  ArtworkImageUsage.thumbnail =>
    images.medium ?? images.large ?? images.squareMedium,
  ArtworkImageUsage.detail =>
    images.large ?? images.medium ?? images.squareMedium,
  ArtworkImageUsage.original =>
    images.original ?? images.large ?? images.medium ?? images.squareMedium,
};

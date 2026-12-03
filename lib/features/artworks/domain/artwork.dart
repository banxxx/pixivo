class Artwork {
  const Artwork({
    required this.id,
    required this.title,
    required this.author,
    required this.assetPath,
    required this.width,
    required this.height,
    required this.tags,
  });

  final String id;
  final String title;
  final String author;
  final String assetPath;
  final int width;
  final int height;
  final List<String> tags;

  double get aspectRatio => width / height;
}

abstract interface class ArtworkRepository {
  Future<List<Artwork>> fetchFeed();
  Future<Artwork?> findById(String id);
}

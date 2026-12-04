final class ImageSize {
  ImageSize({required this.width, required this.height}) {
    if (width <= 0 || height <= 0) {
      throw ArgumentError('Image dimensions must both be positive.');
    }
  }

  final int width;
  final int height;

  double get aspectRatio => width / height;

  @override
  bool operator ==(Object other) =>
      other is ImageSize && width == other.width && height == other.height;

  @override
  int get hashCode => Object.hash(width, height);
}

import 'dart:typed_data';

enum ArtworkImageShareResult { shared, dismissed, unavailable }

final class ArtworkShareOrigin {
  const ArtworkShareOrigin({
    required this.left,
    required this.top,
    required this.width,
    required this.height,
  });

  final double left;
  final double top;
  final double width;
  final double height;
}

abstract interface class ArtworkShareImageActions {
  Future<ArtworkImageShareResult> sharePng({
    required String artworkId,
    required String title,
    required Uint8List bytes,
    ArtworkShareOrigin? origin,
  });
}

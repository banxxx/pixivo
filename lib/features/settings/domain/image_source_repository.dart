import '../../../core/images/image_source.dart';

/// Persists only selection and fallback policy. No addresses or credentials.
abstract interface class ImageSourceSelectionRepository {
  Future<ImageSourceSelection> read();
  Future<void> write(ImageSourceSelection selection);
}

/// One versioned public record owns the directory and selection together.
/// Implementations must reject stale revisions before writing any replacement.
abstract interface class ImageSourceConfigurationRepository
    implements ImageSourceSelectionRepository {
  Future<ImageSourceConfiguration> readConfiguration();
  Future<void> commit(
    ImageSourceConfiguration next, {
    required int expectedRevision,
  });
}

final class ImageSourceConfiguration {
  ImageSourceConfiguration({
    this.revision = 0,
    this.selection = const ImageSourceSelection(),
    List<ImageSource> sources = const [],
  }) : sources = List.unmodifiable(sources) {
    if (revision < 0 || sources.any((s) => s.kind != ImageSourceKind.custom)) {
      throw const FormatException('Invalid public source configuration');
    }
    ImageSourceRegistry(revision: '$revision', sources: sources);
  }
  final int revision;
  final ImageSourceSelection selection;
  final List<ImageSource> sources;
}

enum ImageSourceWriteFailure {
  capacity,
  duplicate,
  conflict,
  storage,
  unavailable,
}

final class ImageSourceWriteException implements Exception {
  const ImageSourceWriteException(this.kind);
  final ImageSourceWriteFailure kind;
  @override
  String toString() => 'ImageSourceWriteException(${kind.name})';
}

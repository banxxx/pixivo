import 'dart:typed_data';

import '../../../core/network/cancellation_signal.dart';

enum UgoiraFailureKind {
  invalidMetadata,
  invalidArchive,
  invalidFrame,
  budget,
  network,
  storage,
  unsupported,
  authenticationRequired,
  permissionDenied,
}

final class UgoiraFailure implements Exception {
  const UgoiraFailure(this.kind);
  final UgoiraFailureKind kind;
  @override
  String toString() => 'UgoiraFailure(${kind.name})';
}

/// Budgets apply before allocating decoded pixels or expanding an entry.
abstract final class UgoiraLimits {
  static const maxFrames = 500;
  static const maxDurationMs = 120000;
  static const maxArchiveBytes = 24 * 1024 * 1024;
  static const maxFrameBytes = 8 * 1024 * 1024;
  static const maxExpandedBytes = 48 * 1024 * 1024;
  static const maxFramePixels = 4 * 1024 * 1024;
  static const maxTotalPixels = 120 * 1024 * 1024;
  static const maxExportBytes = 24 * 1024 * 1024;
  static const previewDimension = 1024;
}

final class UgoiraFrame {
  const UgoiraFrame({required this.file, required this.delayMs});
  final String file;
  final int delayMs;
}

final class UgoiraMetadata {
  UgoiraMetadata({required this.archive, required List<UgoiraFrame> frames})
    : frames = List.unmodifiable(frames) {
    if (frames.isEmpty || frames.length > UgoiraLimits.maxFrames) {
      throw const UgoiraFailure(UgoiraFailureKind.budget);
    }
    final names = <String>{};
    var duration = 0;
    for (final frame in frames) {
      if (!validUgoiraFrameName(frame.file) ||
          !names.add(frame.file.toLowerCase()) ||
          frame.delayMs < 10 ||
          frame.delayMs > 10000) {
        throw const UgoiraFailure(UgoiraFailureKind.invalidMetadata);
      }
      duration += frame.delayMs;
    }
    if (duration > UgoiraLimits.maxDurationMs) {
      throw const UgoiraFailure(UgoiraFailureKind.budget);
    }
  }
  final Uri archive;
  final List<UgoiraFrame> frames;
  int get durationMs => frames.fold(0, (sum, frame) => sum + frame.delayMs);

  /// Metadata order, rather than archive order or filename sorting, is binding.
  int frameAt(int elapsedMs) {
    var position = elapsedMs % durationMs;
    for (var i = 0; i < frames.length; i++) {
      if (position < frames[i].delayMs) return i;
      position -= frames[i].delayMs;
    }
    return frames.length - 1;
  }

  int startOf(int index) =>
      frames.take(index).fold(0, (sum, f) => sum + f.delayMs);
}

bool validUgoiraFrameName(String value) =>
    value.length <= 100 &&
    RegExp(
      r'^[A-Za-z0-9_-][A-Za-z0-9_.-]*\.(jpg|jpeg|png)$',
      caseSensitive: false,
    ).hasMatch(value);

final class UgoiraClip {
  UgoiraClip({
    required this.metadata,
    required List<Uint8List> frames,
    required this.width,
    required this.height,
  }) : frames = List.unmodifiable(frames);
  final UgoiraMetadata metadata;
  final List<Uint8List> frames;
  final int width;
  final int height;
}

enum UgoiraPhase { metadata, downloading, unpacking, ready, exporting, saving }

final class UgoiraProgress {
  const UgoiraProgress(this.phase, this.completed, this.total);
  final UgoiraPhase phase;
  final int completed;
  final int? total;
  double? get fraction =>
      total == null || total! <= 0 ? null : (completed / total!).clamp(0, 1);
}

abstract interface class UgoiraRepository {
  Future<UgoiraMetadata> fetchMetadata(
    String artworkId, {
    CancellationSignal? cancellation,
  });
  Future<Uint8List> fetchArchive(
    Uri source, {
    required CancellationSignal cancellation,
    required void Function(UgoiraProgress) onProgress,
  });
}

abstract interface class UgoiraProcessor {
  Future<UgoiraClip> unpack(
    UgoiraMetadata metadata,
    Uint8List archive, {
    required CancellationSignal cancellation,
    required void Function(UgoiraProgress) onProgress,
  });
  Future<Uint8List> encodeGif(
    UgoiraClip clip, {
    required CancellationSignal cancellation,
    required void Function(UgoiraProgress) onProgress,
  });
}

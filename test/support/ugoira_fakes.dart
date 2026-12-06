import 'dart:async';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:image/image.dart' as img;
import 'package:pixivo/core/network/cancellation_signal.dart';
import 'package:pixivo/features/downloads/domain/download_models.dart';
import 'package:pixivo/features/ugoira/data/isolate_ugoira_processor.dart';
import 'package:pixivo/features/ugoira/domain/ugoira.dart';

Uint8List syntheticFrame(int red, {int width = 8, int height = 8}) {
  final image = img.Image(width: width, height: height, numChannels: 3);
  img.fill(image, color: img.ColorRgb8(red, 40, 80));
  return img.encodePng(image);
}

UgoiraMetadata syntheticUgoiraMetadata({
  List<int> delays = const [40, 70, 110],
}) => UgoiraMetadata(
  archive: Uri.https('i.pximg.net', '/img-zip-ugoira/synthetic-ugoira.zip'),
  frames: [
    for (var i = 0; i < delays.length; i++)
      UgoiraFrame(file: '$i.png', delayMs: delays[i]),
  ],
);

Uint8List syntheticZip(Map<String, Uint8List> files) {
  final archive = Archive();
  for (final entry in files.entries) {
    archive.add(ArchiveFile(entry.key, entry.value.length, entry.value));
  }
  return Uint8List.fromList(ZipEncoder().encode(archive));
}

Uint8List syntheticUgoiraZip() => syntheticZip({
  '2.png': syntheticFrame(240),
  '0.png': syntheticFrame(10),
  '1.png': syntheticFrame(120),
});

final class FakeUgoiraRepository implements UgoiraRepository {
  UgoiraMetadata metadata = syntheticUgoiraMetadata();
  Uint8List archive = syntheticUgoiraZip();
  Completer<void>? gate;
  Object? failure;
  CancellationSignal? lastCancellation;
  int calls = 0;
  @override
  Future<UgoiraMetadata> fetchMetadata(
    String artworkId, {
    CancellationSignal? cancellation,
  }) async {
    calls++;
    lastCancellation = cancellation;
    await gate?.future;
    cancellation?.throwIfCancelled();
    if (failure case final error?) throw error;
    return metadata;
  }

  @override
  Future<Uint8List> fetchArchive(
    Uri source, {
    required CancellationSignal cancellation,
    required void Function(UgoiraProgress) onProgress,
  }) async {
    cancellation.throwIfCancelled();
    onProgress(
      UgoiraProgress(UgoiraPhase.downloading, archive.length, archive.length),
    );
    return archive;
  }
}

final class FakeUgoiraProcessor implements UgoiraProcessor {
  Completer<void>? exportGate;
  CancellationSignal? exportCancellation;
  int exports = 0;
  @override
  Future<UgoiraClip> unpack(
    UgoiraMetadata metadata,
    Uint8List archive, {
    required CancellationSignal cancellation,
    required void Function(UgoiraProgress) onProgress,
  }) async {
    cancellation.throwIfCancelled();
    return unpackUgoira(metadata, archive, onProgress: onProgress);
  }

  @override
  Future<Uint8List> encodeGif(
    UgoiraClip clip, {
    required CancellationSignal cancellation,
    required void Function(UgoiraProgress) onProgress,
  }) async {
    exports++;
    exportCancellation = cancellation;
    await exportGate?.future;
    cancellation.throwIfCancelled();
    return encodeUgoiraGif(clip, onProgress: onProgress);
  }
}

final class NoNetworkDownloadTransport implements DownloadTransport {
  final _events = StreamController<TransferUpdate>.broadcast();
  int starts = 0;
  @override
  Stream<TransferUpdate> get updates => _events.stream;
  @override
  Future<void> initialize() async {}
  @override
  Future<void> configure(DownloadPreferences preferences) async {}
  @override
  Future<bool> start(TransferRequest request) async {
    starts++;
    return false;
  }

  @override
  Future<bool> pause(String id) async => false;
  @override
  Future<bool> resume(String id) async => false;
  @override
  Future<void> cancel(String id) async {}
  @override
  Future<void> forget(Set<String> ids) async {}
  @override
  Future<Map<String, TransferUpdate>> recover(Set<String> ids) async => {};
  @override
  Future<void> close() async {
    if (!_events.isClosed) await _events.close();
  }
}

final class FakeUgoiraFiles implements DownloadFiles, GeneratedDownloadFiles {
  final existing = <String, Uint8List>{};
  Completer<void>? writeGate;
  CancellationSignal? writing;
  bool failWrite = false;
  @override
  Future<DownloadedFile> writeGif({
    required String partPath,
    required String destinationStem,
    required Uint8List bytes,
    required CancellationSignal cancellation,
  }) async {
    writing = cancellation;
    existing[partPath] = bytes;
    await writeGate?.future;
    cancellation.throwIfCancelled();
    if (failWrite) throw const DownloadFailure(DownloadFailureKind.storage);
    final path = '$destinationStem.gif';
    existing[path] = bytes;
    existing.remove(partPath);
    return DownloadedFile(relativePath: path, byteCount: bytes.length);
  }

  @override
  Future<void> prepare(String path) async {}
  @override
  Future<void> copyAsset(
    Uri uri,
    String path, {
    CancellationSignal? cancellation,
  }) async => throw UnimplementedError();
  @override
  Future<DownloadedFile> finish({
    required String partPath,
    required String destinationStem,
    required DownloadFormat format,
    CancellationSignal? cancellation,
  }) async => throw UnimplementedError();
  @override
  Future<DownloadedFile?> inspect(String path) async =>
      existing.containsKey(path)
      ? DownloadedFile(relativePath: path, byteCount: existing[path]!.length)
      : null;
  @override
  Future<Uri?> fileUri(String path) async =>
      existing.containsKey(path) ? Uri.file('/synthetic/$path') : null;
  @override
  Future<void> deleteFiles(List<String> paths) async {
    for (final path in paths) {
      existing.remove(path);
    }
  }

  @override
  Future<void> deleteJob(String directory) async {
    existing.removeWhere((path, _) => path.startsWith('$directory/'));
  }

  @override
  Future<DownloadStorageUsage> usage(String scope) async =>
      DownloadStorageUsage(
        usedBytes: existing.values.fold(0, (sum, bytes) => sum + bytes.length),
      );
}

final class FakeUgoiraMedia implements DownloadMediaActions {
  int albums = 0;
  bool fail = false;
  @override
  Future<void> exportImage(Uri file) async {
    if (fail) throw const DownloadFailure(DownloadFailureKind.permissionDenied);
    albums++;
  }

  @override
  Future<DownloadShareOutcome> shareArtwork({
    required String artworkId,
    required String title,
    ShareOrigin? origin,
  }) async => DownloadShareOutcome.dismissed;
}

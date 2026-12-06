import 'dart:async';
import 'dart:isolate';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:image/image.dart' as img;

import '../../../core/network/cancellation_signal.dart';
import '../domain/ugoira.dart';

/// Workers own all decoded pixels. Cancel/timeout kills even a busy codec.
final class IsolateUgoiraProcessor implements UgoiraProcessor {
  const IsolateUgoiraProcessor();
  @override
  Future<UgoiraClip> unpack(
    UgoiraMetadata metadata,
    Uint8List archive, {
    required CancellationSignal cancellation,
    required void Function(UgoiraProgress) onProgress,
  }) => _run<UgoiraClip>(
    _Work(null, metadata, archive, null),
    cancellation,
    onProgress,
  );

  @override
  Future<Uint8List> encodeGif(
    UgoiraClip clip, {
    required CancellationSignal cancellation,
    required void Function(UgoiraProgress) onProgress,
  }) =>
      _run<Uint8List>(_Work(null, null, null, clip), cancellation, onProgress);

  Future<T> _run<T>(
    _Work work,
    CancellationSignal cancellation,
    void Function(UgoiraProgress) onProgress,
  ) async {
    cancellation.throwIfCancelled();
    final port = ReceivePort();
    final result = Completer<T>();
    Isolate? worker;
    final subscription = port.listen((message) {
      if (result.isCompleted) return;
      if (message is List && message.length == 2 && message[0] == 'done') {
        result.complete(message[1] as T);
      } else if (message is UgoiraProgress) {
        onProgress(message);
      } else if (message is UgoiraFailure) {
        result.completeError(message);
      } else {
        result.completeError(
          const UgoiraFailure(UgoiraFailureKind.invalidFrame),
        );
      }
    });
    final detach = cancellation.onCancel(() {
      worker?.kill(priority: Isolate.immediate);
      if (!result.isCompleted) result.completeError(const RequestCancelled());
    });
    final timeout = Timer(const Duration(minutes: 2), () {
      worker?.kill(priority: Isolate.immediate);
      if (!result.isCompleted) {
        result.completeError(const UgoiraFailure(UgoiraFailureKind.budget));
      }
    });
    // Attach the error handler before spawn can be interrupted.
    final observed = result.future.then<T>((value) => value);
    unawaited(
      observed.then<void>((_) {}, onError: (Object _, StackTrace _) {}),
    );
    try {
      worker = await Isolate.spawn(
        _worker,
        _Work(port.sendPort, work.metadata, work.archive, work.clip),
        onError: port.sendPort,
        onExit: port.sendPort,
      );
      if (cancellation.isCancelled) worker.kill(priority: Isolate.immediate);
      return await observed;
    } finally {
      detach();
      timeout.cancel();
      worker?.kill(priority: Isolate.immediate);
      await subscription.cancel();
      port.close();
    }
  }
}

final class _Work {
  const _Work(this.port, this.metadata, this.archive, this.clip);
  final SendPort? port;
  final UgoiraMetadata? metadata;
  final Uint8List? archive;
  final UgoiraClip? clip;
}

void _worker(_Work work) {
  final port = work.port!;
  try {
    final Object result = work.clip == null
        ? unpackUgoira(work.metadata!, work.archive!, onProgress: port.send)
        : encodeUgoiraGif(work.clip!, onProgress: port.send);
    Isolate.exit(port, ['done', result]);
  } on UgoiraFailure catch (failure) {
    Isolate.exit(port, failure);
  } catch (_) {
    Isolate.exit(
      port,
      UgoiraFailure(
        work.clip == null
            ? UgoiraFailureKind.invalidArchive
            : UgoiraFailureKind.invalidFrame,
      ),
    );
  }
}

UgoiraClip unpackUgoira(
  UgoiraMetadata metadata,
  Uint8List bytes, {
  void Function(UgoiraProgress)? onProgress,
}) {
  if (bytes.isEmpty || bytes.length > UgoiraLimits.maxArchiveBytes) {
    throw const UgoiraFailure(UgoiraFailureKind.budget);
  }
  final input = InputMemoryStream(bytes);
  final directory = ZipDirectory();
  final headers = <String, ZipFileHeader>{};
  var expanded = 0;
  // Lazy central directory traversal prevents allocating an unbounded entry list.
  for (final entry in directory.headers(input, verify: true)) {
    if (headers.length >= metadata.frames.length ||
        !validUgoiraFrameName(entry.filename) ||
        headers.containsKey(entry.filename) ||
        (entry.externalFileAttributes >> 16 & 0xf000) == 0xa000 ||
        entry.externalFileAttributes & 0x10 != 0 ||
        entry.generalPurposeBitFlag & 0x41 != 0 ||
        !const {0, 8}.contains(entry.compressionMethod) ||
        entry.diskNumberStart != 0) {
      throw const UgoiraFailure(UgoiraFailureKind.invalidArchive);
    }
    if (entry.uncompressedSize <= 0 ||
        entry.uncompressedSize > UgoiraLimits.maxFrameBytes ||
        entry.compressedSize <= 0 ||
        entry.compressedSize > bytes.length) {
      throw const UgoiraFailure(UgoiraFailureKind.budget);
    }
    expanded += entry.uncompressedSize;
    if (expanded > UgoiraLimits.maxExpandedBytes) {
      throw const UgoiraFailure(UgoiraFailureKind.budget);
    }
    headers[entry.filename] = entry;
  }
  if (directory.filePosition < 0 ||
      headers.length != metadata.frames.length ||
      directory.totalCentralDirectoryEntries != metadata.frames.length ||
      directory.numberOfThisDisk != 0 ||
      directory.diskWithTheStartOfTheCentralDirectory != 0) {
    throw const UgoiraFailure(UgoiraFailureKind.invalidArchive);
  }
  var width = 0;
  var height = 0;
  var totalPixels = 0;
  final frames = <Uint8List>[];
  for (final frame in metadata.frames) {
    final header = headers[frame.file];
    if (header == null) {
      throw const UgoiraFailure(UgoiraFailureKind.invalidArchive);
    }
    final file = header.file;
    if (file == null ||
        file.flags & 0x41 != 0 ||
        !const {
          CompressionType.none,
          CompressionType.deflate,
        }.contains(file.compressionMethod)) {
      throw const UgoiraFailure(UgoiraFailureKind.invalidArchive);
    }
    file.verify = true;
    file.throwOnError = true;
    // archive 4.7.1 caps actual inflation at the already checked declared size.
    final data = file.getStream().toUint8List();
    if (data.length != header.uncompressedSize || !file.verifyCrc32()) {
      throw const UgoiraFailure(UgoiraFailureKind.invalidArchive);
    }
    final decoder = _decoder(frame.file);
    final info = decoder.startDecode(data);
    if (info == null || info.numFrames != 1) {
      throw const UgoiraFailure(UgoiraFailureKind.invalidFrame);
    }
    _checkDimensions(info.width, info.height);
    totalPixels += info.width * info.height;
    if (totalPixels > UgoiraLimits.maxTotalPixels) {
      throw const UgoiraFailure(UgoiraFailureKind.budget);
    }
    if (width == 0) {
      width = info.width;
      height = info.height;
    } else if (width != info.width || height != info.height) {
      throw const UgoiraFailure(UgoiraFailureKind.invalidFrame);
    }
    // Decode now to reject corrupt frames before reporting playback ready.
    if (decoder.decodeFrame(0) == null) {
      throw const UgoiraFailure(UgoiraFailureKind.invalidFrame);
    }
    frames.add(Uint8List.fromList(data));
    onProgress?.call(
      UgoiraProgress(
        UgoiraPhase.unpacking,
        frames.length,
        metadata.frames.length,
      ),
    );
  }
  return UgoiraClip(
    metadata: metadata,
    frames: frames,
    width: width,
    height: height,
  );
}

Uint8List encodeUgoiraGif(
  UgoiraClip clip, {
  void Function(UgoiraProgress)? onProgress,
}) {
  if (clip.frames.length != clip.metadata.frames.length) {
    throw const UgoiraFailure(UgoiraFailureKind.invalidFrame);
  }
  _checkDimensions(clip.width, clip.height);
  if (clip.width * clip.height * clip.frames.length >
          UgoiraLimits.maxTotalPixels ||
      clip.frames.fold<int>(0, (sum, f) => sum + f.length) >
          UgoiraLimits.maxExpandedBytes) {
    throw const UgoiraFailure(UgoiraFailureKind.budget);
  }
  final ratio = math.min(
    1.0,
    UgoiraLimits.previewDimension / math.max(clip.width, clip.height),
  );
  final width = math.max(1, (clip.width * ratio).round());
  final height = math.max(1, (clip.height * ratio).round());
  final encoder = img.GifEncoder(
    repeat: 0,
    quantizerType: img.QuantizerType.octree,
    dither: img.DitherKernel.none,
  );
  var elapsed = 0;
  var encodedTicks = 0;
  for (var index = 0; index < clip.frames.length; index++) {
    final bytes = clip.frames[index];
    if (bytes.length > UgoiraLimits.maxFrameBytes) {
      throw const UgoiraFailure(UgoiraFailureKind.budget);
    }
    final decoder = _decoder(clip.metadata.frames[index].file);
    final info = decoder.startDecode(bytes);
    if (info == null ||
        info.numFrames != 1 ||
        info.width != clip.width ||
        info.height != clip.height) {
      throw const UgoiraFailure(UgoiraFailureKind.invalidFrame);
    }
    final decoded = decoder.decodeFrame(0);
    if (decoded == null) {
      throw const UgoiraFailure(UgoiraFailureKind.invalidFrame);
    }
    final frame = ratio < 1
        ? img.copyResize(decoded, width: width, height: height)
        : decoded;
    // Round cumulative time to GIF's 10 ms ticks, avoiding per-frame drift.
    elapsed += clip.metadata.frames[index].delayMs;
    final ticks = (elapsed / 10).round();
    encoder.addFrame(frame, duration: ticks - encodedTicks);
    encodedTicks = ticks;
    if ((encoder.output?.length ?? 0) > UgoiraLimits.maxExportBytes) {
      throw const UgoiraFailure(UgoiraFailureKind.budget);
    }
    onProgress?.call(
      UgoiraProgress(UgoiraPhase.exporting, index + 1, clip.frames.length),
    );
  }
  final result = encoder.finish();
  if (result == null ||
      result.isEmpty ||
      result.length > UgoiraLimits.maxExportBytes) {
    throw const UgoiraFailure(UgoiraFailureKind.budget);
  }
  return result;
}

img.Decoder _decoder(String file) => file.toLowerCase().endsWith('.png')
    ? img.PngDecoder(maxPixels: UgoiraLimits.maxFramePixels)
    : img.JpegDecoder(maxPixels: UgoiraLimits.maxFramePixels);

void _checkDimensions(int width, int height) {
  if (width < 1 ||
      height < 1 ||
      width > 4096 ||
      height > 4096 ||
      width * height > UgoiraLimits.maxFramePixels) {
    throw const UgoiraFailure(UgoiraFailureKind.budget);
  }
}

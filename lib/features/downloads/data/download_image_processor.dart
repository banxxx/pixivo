import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter_image_compress/flutter_image_compress.dart';

import '../../../core/network/cancellation_signal.dart';
import '../domain/download_models.dart';

final class DownloadImageInfo {
  const DownloadImageInfo({
    required this.extension,
    required this.width,
    required this.height,
  });

  final String extension;
  final int width;
  final int height;
}

abstract interface class DownloadImageProcessor {
  Future<DownloadImageInfo> inspect(File source);
  Future<void> convert(
    File source,
    File destination,
    DownloadFormat format, {
    CancellationSignal? cancellation,
  });
}

typedef NativeImageEncoder = Future<void> Function(
  String source,
  String destination,
  DownloadFormat format,
  int dimension,
);

/// Processes one page at a time and never resizes the requested source.
final class PlatformDownloadImageProcessor implements DownloadImageProcessor {
  PlatformDownloadImageProcessor({NativeImageEncoder? encode})
    : _encode = encode ?? _nativeEncode;

  final NativeImageEncoder _encode;

  @override
  Future<DownloadImageInfo> inspect(File source) async {
    final handle = await source.open();
    late Uint8List header;
    late Uint8List footer;
    late int length;
    try {
      length = await handle.length();
      header = await handle.read(32);
      await handle.setPosition(math.max(0, length - 12));
      footer = await handle.read(12);
    } finally {
      await handle.close();
    }
    final extension = _extension(header);
    if (extension == null ||
        !_completeContainer(extension, header, footer, length)) {
      throw const DownloadFailure(DownloadFailureKind.invalidFile);
    }
    final frame = await _readFrame(source);
    try {
      return DownloadImageInfo(
        extension: extension,
        width: frame.width,
        height: frame.height,
      );
    } finally {
      frame.dispose();
    }
  }

  @override
  Future<void> convert(
    File source,
    File destination,
    DownloadFormat format, {
    CancellationSignal? cancellation,
  }) async {
    cancellation?.throwIfCancelled();
    final sourceInfo = await inspect(source);
    cancellation?.throwIfCancelled();
    final flattened = File('${destination.path}.white.png');
    var input = source;
    try {
      if (format == DownloadFormat.jpeg) {
        await _flattenWhite(source, flattened);
        input = flattened;
      }
      cancellation?.throwIfCancelled();
      await _encode(
        input.path,
        destination.path,
        format,
        math.max(sourceInfo.width, sourceInfo.height),
      );
      cancellation?.throwIfCancelled();
      if (!await destination.exists()) {
        throw const DownloadFailure(DownloadFailureKind.conversion);
      }
      final result = await inspect(destination);
      if (result.extension != extensionForFormat(format) ||
          result.width != sourceInfo.width ||
          result.height != sourceInfo.height) {
        throw const DownloadFailure(DownloadFailureKind.conversion);
      }
    } on RequestCancelled {
      rethrow;
    } catch (_) {
      throw const DownloadFailure(DownloadFailureKind.conversion);
    } finally {
      if (await flattened.exists()) await flattened.delete();
    }
  }
}

String extensionForFormat(DownloadFormat format) => switch (format) {
  DownloadFormat.jpeg => 'jpg',
  DownloadFormat.png => 'png',
  DownloadFormat.webp => 'webp',
  DownloadFormat.original => throw const DownloadFailure(
    DownloadFailureKind.unsupported,
  ),
};

Future<ui.Image> _readFrame(File source) async {
  ui.ImmutableBuffer? buffer;
  ui.ImageDescriptor? descriptor;
  ui.Codec? codec;
  try {
    buffer = await ui.ImmutableBuffer.fromFilePath(source.path);
    descriptor = await ui.ImageDescriptor.encoded(buffer);
    codec = await descriptor.instantiateCodec();
    return (await codec.getNextFrame()).image;
  } catch (_) {
    throw const DownloadFailure(DownloadFailureKind.invalidFile);
  } finally {
    codec?.dispose();
    descriptor?.dispose();
    buffer?.dispose();
  }
}

Future<void> _flattenWhite(File source, File target) async {
  final image = await _readFrame(source);
  final recorder = ui.PictureRecorder();
  final canvas = ui.Canvas(recorder);
  canvas.drawColor(const ui.Color(0xffffffff), ui.BlendMode.src);
  canvas.drawImage(image, ui.Offset.zero, ui.Paint());
  final picture = recorder.endRecording();
  ui.Image? flattened;
  try {
    flattened = await picture.toImage(image.width, image.height);
    final bytes = await flattened.toByteData(format: ui.ImageByteFormat.png);
    if (bytes == null) {
      throw const DownloadFailure(DownloadFailureKind.conversion);
    }
    await target.writeAsBytes(bytes.buffer.asUint8List(), flush: true);
  } finally {
    flattened?.dispose();
    picture.dispose();
    image.dispose();
  }
}

Future<void> _nativeEncode(
  String source,
  String destination,
  DownloadFormat format,
  int dimension,
) async {
  final result = await FlutterImageCompress.compressAndGetFile(
    source,
    destination,
    minWidth: dimension,
    minHeight: dimension,
    inSampleSize: 1,
    numberOfRetries: 1,
    quality: 95,
    format: switch (format) {
      DownloadFormat.jpeg => CompressFormat.jpeg,
      DownloadFormat.png => CompressFormat.png,
      DownloadFormat.webp => CompressFormat.webp,
      DownloadFormat.original => throw const DownloadFailure(
        DownloadFailureKind.unsupported,
      ),
    },
  );
  if (result == null) {
    throw const DownloadFailure(DownloadFailureKind.conversion);
  }
}

String? _extension(Uint8List header) {
  bool starts(List<int> signature) =>
      header.length >= signature.length &&
      List.generate(
        signature.length,
        (index) => index,
      ).every((index) => header[index] == signature[index]);
  if (starts([0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a])) return 'png';
  if (starts([0xff, 0xd8, 0xff])) return 'jpg';
  if (starts([0x47, 0x49, 0x46, 0x38, 0x37, 0x61]) ||
      starts([0x47, 0x49, 0x46, 0x38, 0x39, 0x61])) {
    return 'gif';
  }
  if (header.length >= 12 &&
      starts([0x52, 0x49, 0x46, 0x46]) &&
      header[8] == 0x57 &&
      header[9] == 0x45 &&
      header[10] == 0x42 &&
      header[11] == 0x50) {
    return 'webp';
  }
  return null;
}

bool _completeContainer(
  String extension,
  Uint8List header,
  Uint8List footer,
  int length,
) => switch (extension) {
  'jpg' =>
    footer.length >= 2 &&
        footer[footer.length - 2] == 0xff &&
        footer.last == 0xd9,
  'png' =>
    footer.length == 12 &&
        const [
          0,
          0,
          0,
          0,
          0x49,
          0x45,
          0x4e,
          0x44,
          0xae,
          0x42,
          0x60,
          0x82,
        ].asMap().entries.every((entry) => footer[entry.key] == entry.value),
  'gif' => footer.isNotEmpty && footer.last == 0x3b,
  'webp' =>
    header.length >= 12 &&
        ByteData.sublistView(header).getUint32(4, Endian.little) + 8 == length,
  _ => false,
};

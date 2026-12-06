import 'package:flutter/services.dart';

import '../../../core/network/cancellation_signal.dart';
import '../domain/ugoira.dart';

final class DemoUgoiraRepository implements UgoiraRepository {
  static final metadata = UgoiraMetadata(
    archive: Uri.parse('asset:///assets/demo/ugoira.zip'),
    frames: [
      for (var i = 0; i < 12; i++)
        UgoiraFrame(file: '$i.png', delayMs: 90 + (i % 3) * 30),
    ],
  );
  @override
  Future<UgoiraMetadata> fetchMetadata(
    String artworkId, {
    CancellationSignal? cancellation,
  }) async {
    cancellation?.throwIfCancelled();
    if (artworkId != 'demo-ugoira') {
      throw const UgoiraFailure(UgoiraFailureKind.invalidMetadata);
    }
    return metadata;
  }

  @override
  Future<Uint8List> fetchArchive(
    Uri source, {
    required CancellationSignal cancellation,
    required void Function(UgoiraProgress) onProgress,
  }) async {
    cancellation.throwIfCancelled();
    if (source != metadata.archive) {
      throw const UgoiraFailure(UgoiraFailureKind.invalidMetadata);
    }
    final data = await rootBundle.load('assets/demo/ugoira.zip');
    cancellation.throwIfCancelled();
    onProgress(
      UgoiraProgress(
        UgoiraPhase.downloading,
        data.lengthInBytes,
        data.lengthInBytes,
      ),
    );
    return data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes);
  }
}

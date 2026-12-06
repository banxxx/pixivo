import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:pixivo/features/downloads/data/download_image_processor.dart';
import 'package:pixivo/features/downloads/domain/download_models.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'JPEG preparation preserves dimensions and flattens alpha to white',
    () async {
      final directory = await Directory.systemTemp.createTemp(
        'pixivo-transcode-test-',
      );
      try {
        final source = File('${directory.path}/source.png');
        final destination = File('${directory.path}/output.jpg');
        final recorder = ui.PictureRecorder();
        ui.Canvas(recorder)
            .drawColor(const ui.Color(0x00000000), ui.BlendMode.src);
        final picture = recorder.endRecording();
        final transparent = await picture.toImage(3, 2);
        try {
          final png = await transparent.toByteData(
            format: ui.ImageByteFormat.png,
          );
          await source.writeAsBytes(png!.buffer.asUint8List(), flush: true);
        } finally {
          transparent.dispose();
          picture.dispose();
        }
        var inspected = false;
        final processor = PlatformDownloadImageProcessor(
          encode: (path, target, format, dimension) async {
            expect(format, DownloadFormat.jpeg);
            expect(dimension, 3);
            expect(path, '${destination.path}.white.png');
            final buffer = await ui.ImmutableBuffer.fromFilePath(path);
            final descriptor = await ui.ImageDescriptor.encoded(buffer);
            final codec = await descriptor.instantiateCodec();
            final frame = (await codec.getNextFrame()).image;
            try {
              expect(frame.width, 3);
              expect(frame.height, 2);
              final rgba = await frame.toByteData(
                format: ui.ImageByteFormat.rawRgba,
              );
              expect(
                rgba!.buffer.asUint8List().every((byte) => byte == 255),
                isTrue,
              );
              inspected = true;
            } finally {
              frame.dispose();
              codec.dispose();
              descriptor.dispose();
              buffer.dispose();
            }
            throw UnsupportedError('synthetic encoder failure');
          },
        );
        await expectLater(
          processor.convert(source, destination, DownloadFormat.jpeg),
          throwsA(
            isA<DownloadFailure>().having(
              (failure) => failure.kind,
              'kind',
              DownloadFailureKind.conversion,
            ),
          ),
        );
        expect(inspected, isTrue);
        expect(await source.exists(), isTrue);
        expect(await File('${destination.path}.white.png').exists(), isFalse);
      } finally {
        await directory.delete(recursive: true);
      }
    },
  );
}

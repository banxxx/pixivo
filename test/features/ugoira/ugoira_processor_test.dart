import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:pixivo/core/network/cancellation_signal.dart';
import 'package:pixivo/features/ugoira/data/isolate_ugoira_processor.dart';
import 'package:pixivo/features/ugoira/domain/ugoira.dart';

import '../../support/ugoira_fakes.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const processor = IsolateUgoiraProcessor();
  Future<UgoiraClip> unpack(Uint8List zip, {UgoiraMetadata? metadata}) =>
      processor.unpack(
        metadata ?? syntheticUgoiraMetadata(),
        zip,
        cancellation: CancellationSignal(),
        onProgress: (_) {},
      );

  test('uses metadata order and original cumulative frame delays', () async {
    final clip = await unpack(syntheticUgoiraZip());
    expect(clip.frames.map((bytes) => img.decodePng(bytes)!.getPixel(0, 0).r), [
      10,
      120,
      240,
    ]);
    expect([0, 39, 40, 109, 110, 219, 220, 440].map(clip.metadata.frameAt), [
      0,
      0,
      1,
      1,
      2,
      2,
      0,
      0,
    ]);
    expect(clip.metadata.startOf(2), 110);
    expect((clip.width, clip.height), (8, 8));
  });

  for (final delay in [0, -1, 9, 10001]) {
    test('rejects illegal frame delay $delay', () {
      expect(
        () => syntheticUgoiraMetadata(delays: [delay]),
        throwsA(isA<UgoiraFailure>()),
      );
    });
  }
  for (final path in [
    '../0.png',
    '/0.png',
    'C:/0.png',
    r'a\0.png',
    'dir/0.png',
    '%2e%2e.png',
  ]) {
    test('rejects metadata path $path', () {
      expect(
        () => UgoiraMetadata(
          archive: Uri(),
          frames: [UgoiraFrame(file: path, delayMs: 50)],
        ),
        throwsA(isA<UgoiraFailure>()),
      );
    });
  }
  test('rejects duplicate names, too many frames and excessive duration', () {
    expect(
      () => UgoiraMetadata(
        archive: Uri(),
        frames: const [
          UgoiraFrame(file: 'a.png', delayMs: 40),
          UgoiraFrame(file: 'A.png', delayMs: 50),
        ],
      ),
      throwsA(isA<UgoiraFailure>()),
    );
    expect(
      () => syntheticUgoiraMetadata(delays: []),
      throwsA(isA<UgoiraFailure>()),
    );
    expect(
      () => syntheticUgoiraMetadata(delays: List.filled(501, 40)),
      throwsA(isA<UgoiraFailure>()),
    );
    expect(
      () => syntheticUgoiraMetadata(delays: List.filled(13, 10000)),
      throwsA(isA<UgoiraFailure>()),
    );
  });
  test('missing and extra frames fail before playback', () async {
    await expectLater(
      unpack(syntheticZip({'0.png': syntheticFrame(1)})),
      throwsA(isA<UgoiraFailure>()),
    );
    await expectLater(
      unpack(
        syntheticZip({
          '0.png': syntheticFrame(1),
          '1.png': syntheticFrame(2),
          '2.png': syntheticFrame(3),
          '3.png': syntheticFrame(4),
        }),
      ),
      throwsA(isA<UgoiraFailure>()),
    );
  });
  test('rejects ZIP traversal even when metadata is valid', () async {
    await expectLater(
      unpack(syntheticZip({'../0.png': syntheticFrame(1)})),
      throwsA(isA<UgoiraFailure>()),
    );
  });
  test('rejects damaged and truncated archives', () async {
    await expectLater(
      unpack(Uint8List.fromList([1, 2, 3, 4])),
      throwsA(isA<UgoiraFailure>()),
    );
    final zip = syntheticUgoiraZip();
    await expectLater(
      unpack(Uint8List.sublistView(zip, 0, zip.length - 25)),
      throwsA(isA<UgoiraFailure>()),
    );
    final corrupt = Uint8List.fromList(zip);
    corrupt[50] ^= 0xff;
    await expectLater(unpack(corrupt), throwsA(isA<UgoiraFailure>()));
  });
  test('rejects corrupt frame and inconsistent frame dimensions', () async {
    await expectLater(
      unpack(
        syntheticZip({
          '0.png': Uint8List.fromList([1, 2, 3]),
          '1.png': syntheticFrame(2),
          '2.png': syntheticFrame(3),
        }),
      ),
      throwsA(isA<UgoiraFailure>()),
    );
    await expectLater(
      unpack(
        syntheticZip({
          '0.png': syntheticFrame(1),
          '1.png': syntheticFrame(2, width: 9),
          '2.png': syntheticFrame(3),
        }),
      ),
      throwsA(isA<UgoiraFailure>()),
    );
  });
  test('rejects oversized declared entry before decompression', () async {
    final zip = Uint8List.fromList(syntheticUgoiraZip());
    final data = ByteData.sublistView(zip);
    for (var i = 0; i + 46 < zip.length; i++) {
      if (data.getUint32(i, Endian.little) == 0x02014b50) {
        data.setUint32(i + 24, UgoiraLimits.maxFrameBytes + 1, Endian.little);
        break;
      }
    }
    await expectLater(
      unpack(zip),
      throwsA(
        isA<UgoiraFailure>().having(
          (f) => f.kind,
          'kind',
          UgoiraFailureKind.budget,
        ),
      ),
    );
  });
  test('GIF preserves frame order, timing and infinite loop and replays in Flutter', () async {
    final clip = await unpack(syntheticUgoiraZip());
    final progress = <UgoiraProgress>[];
    final gif = await processor.encodeGif(
      clip,
      cancellation: CancellationSignal(),
      onProgress: progress.add,
    );
    final decoded = img.decodeGif(gif)!;
    expect(decoded.frames.length, 3);
    expect(decoded.frames.map((f) => f.frameDuration), [40, 70, 110]);
    expect(decoded.frames.map((f) => f.getPixel(0, 0).r), [10, 120, 240]);
    expect(decoded.loopCount, 0);
    expect(progress.last.completed, 3);
    final codec = await ui.instantiateImageCodec(gif);
    expect(codec.frameCount, 3);
    final first = await codec.getNextFrame();
    final second = await codec.getNextFrame();
    expect(first.duration, const Duration(milliseconds: 40));
    expect(second.duration, const Duration(milliseconds: 70));
    first.image.dispose();
    second.image.dispose();
    codec.dispose();
  });
  test('GIF rounds cumulative timing instead of accumulating error', () async {
    final metadata = syntheticUgoiraMetadata(delays: [35, 35, 35]);
    final clip = await unpack(syntheticUgoiraZip(), metadata: metadata);
    final gif = await processor.encodeGif(
      clip,
      cancellation: CancellationSignal(),
      onProgress: (_) {},
    );
    expect(
      img.decodeGif(gif)!.frames.fold(0, (sum, f) => sum + f.frameDuration),
      110,
    );
  });
  test('JPEG archives use the same order and timing contract', () async {
    final metadata = UgoiraMetadata(
      archive: Uri.https('i.pximg.net', '/synthetic.zip'),
      frames: const [
        UgoiraFrame(file: '0.jpg', delayMs: 60),
        UgoiraFrame(file: '1.jpg', delayMs: 90),
      ],
    );
    final jpeg = img.encodeJpg(img.decodePng(syntheticFrame(50))!);
    final clip = await unpack(
      syntheticZip({'0.jpg': jpeg, '1.jpg': jpeg}),
      metadata: metadata,
    );
    final gif = await processor.encodeGif(
      clip,
      cancellation: CancellationSignal(),
      onProgress: (_) {},
    );
    expect(img.decodeGif(gif)!.frames.map((frame) => frame.frameDuration), [
      60,
      90,
    ]);
  });
  test('rejects declared symbolic links before reading contents', () async {
    final zip = Uint8List.fromList(syntheticUgoiraZip());
    final data = ByteData.sublistView(zip);
    for (var i = 0; i + 46 < zip.length; i++) {
      if (data.getUint32(i, Endian.little) == 0x02014b50) {
        data.setUint32(i + 38, 0xa1ff << 16, Endian.little);
        break;
      }
    }
    await expectLater(unpack(zip), throwsA(isA<UgoiraFailure>()));
  });
  test(
    'rejects duplicate central names instead of choosing the last',
    () async {
      final zip = Uint8List.fromList(syntheticUgoiraZip());
      final data = ByteData.sublistView(zip);
      for (var i = 0; i + 51 < zip.length; i++) {
        if (data.getUint32(i, Endian.little) == 0x02014b50) {
          zip[i + 46] = '0'.codeUnitAt(0);
        }
      }
      await expectLater(unpack(zip), throwsA(isA<UgoiraFailure>()));
    },
  );
  test(
    'oversized pixel dimensions fail before allocating decoded pixels',
    () async {
      final metadata = syntheticUgoiraMetadata(delays: [50]);
      await expectLater(
        unpack(
          syntheticZip({'0.png': syntheticFrame(40, width: 4097, height: 1)}),
          metadata: metadata,
        ),
        throwsA(
          isA<UgoiraFailure>().having(
            (f) => f.kind,
            'kind',
            UgoiraFailureKind.budget,
          ),
        ),
      );
    },
  );
  test('export longest edge is 1024 and retains aspect ratio', () async {
    final metadata = syntheticUgoiraMetadata(delays: [50]);
    final clip = await unpack(
      syntheticZip({'0.png': syntheticFrame(40, width: 1536, height: 48)}),
      metadata: metadata,
    );
    final gif = await processor.encodeGif(
      clip,
      cancellation: CancellationSignal(),
      onProgress: (_) {},
    );
    final decoded = img.decodeGif(gif)!;
    expect((decoded.width, decoded.height), (1024, 32));
  });
  test('cancel before starting does not launch work', () async {
    final signal = CancellationSignal()..cancel();
    await expectLater(
      processor.unpack(
        syntheticUgoiraMetadata(),
        syntheticUgoiraZip(),
        cancellation: signal,
        onProgress: (_) {},
      ),
      throwsA(isA<RequestCancelled>()),
    );
  });
  test('cancel a running export worker on its first progress event', () async {
    final clip = await unpack(syntheticUgoiraZip());
    final signal = CancellationSignal();
    await expectLater(
      processor.encodeGif(
        clip,
        cancellation: signal,
        onProgress: (_) => signal.cancel(),
      ),
      throwsA(isA<RequestCancelled>()),
    );
  });
}

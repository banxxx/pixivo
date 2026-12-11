import 'dart:typed_data';

import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pixivo/features/artworks/data/platform_artwork_share_image_actions.dart';
import 'package:pixivo/features/artworks/domain/artwork_share_image_actions.dart';
import 'package:share_plus/share_plus.dart';

void main() {
  test('shares the generated PNG and validated official work link', () async {
    final bytes = Uint8List.fromList([137, 80, 78, 71, 13, 10, 26, 10]);
    ShareParams? received;
    final actions = PlatformArtworkShareImageActions(
      share: (params) async {
        received = params;
        return const ShareResult('synthetic', ShareResultStatus.success);
      },
    );

    final result = await actions.sharePng(
      artworkId: '123456',
      title: 'Synthetic title',
      bytes: bytes,
      origin: const ArtworkShareOrigin(
        left: 12,
        top: 34,
        width: 48,
        height: 48,
      ),
    );

    expect(result, ArtworkImageShareResult.shared);
    expect(
      received!.text,
      'Synthetic title\nhttps://www.pixiv.net/artworks/123456',
    );
    expect(received!.sharePositionOrigin, const Rect.fromLTWH(12, 34, 48, 48));
    final file = received!.files!.single;
    expect(received!.fileNameOverrides, ['pixivo-artwork-123456.png']);
    expect(file.mimeType, 'image/png');
    expect(await file.readAsBytes(), bytes);
  });

  test(
    'maps a dismissed native share without treating it as success',
    () async {
      final actions = PlatformArtworkShareImageActions(
        share: (_) async => const ShareResult('', ShareResultStatus.dismissed),
      );

      expect(
        await actions.sharePng(
          artworkId: '123456',
          title: 'Synthetic title',
          bytes: Uint8List.fromList([1]),
        ),
        ArtworkImageShareResult.dismissed,
      );
    },
  );

  test('preserves the unavailable native share outcome', () async {
    final actions = PlatformArtworkShareImageActions(
      share: (_) async => const ShareResult('', ShareResultStatus.unavailable),
    );

    expect(
      await actions.sharePng(
        artworkId: '123456',
        title: 'Synthetic title',
        bytes: Uint8List.fromList([1]),
      ),
      ArtworkImageShareResult.unavailable,
    );
  });

  test('rejects invalid IDs, empty PNGs and invalid share anchors', () async {
    var calls = 0;
    final actions = PlatformArtworkShareImageActions(
      share: (_) async {
        calls++;
        return const ShareResult('', ShareResultStatus.success);
      },
    );

    Future<ArtworkImageShareResult> send({
      String id = '123456',
      Uint8List? bytes,
      ArtworkShareOrigin? origin,
    }) => actions.sharePng(
      artworkId: id,
      title: 'Synthetic title',
      bytes: bytes ?? Uint8List.fromList([1]),
      origin: origin,
    );

    await expectLater(send(id: '0'), throwsArgumentError);
    await expectLater(send(bytes: Uint8List(0)), throwsArgumentError);
    await expectLater(
      send(
        origin: const ArtworkShareOrigin(left: 0, top: 0, width: 0, height: 48),
      ),
      throwsArgumentError,
    );
    expect(calls, 0);
  });
}

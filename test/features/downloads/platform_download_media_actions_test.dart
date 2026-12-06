import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gal/gal.dart';
import 'package:share_plus/share_plus.dart';
import 'package:pixivo/features/downloads/data/file_download_files.dart';
import 'package:pixivo/features/downloads/data/platform_download_media_actions.dart';
import 'package:pixivo/features/downloads/domain/download_models.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Directory directory;
  late FileDownloadFiles files;
  late File image;

  setUp(() async {
    directory = await Directory.systemTemp.createTemp('pixivo-media-test-');
    files = FileDownloadFiles(
      rootDirectory: () async => directory,
      scopeDirectory: 'pixivo_downloads/synthetic',
    );
    image = File.fromUri(
      directory.uri.resolve('pixivo_downloads/synthetic/job/0.png'),
    );
    await image.parent.create(recursive: true);
    await image.writeAsBytes(
      base64Decode(
        'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNk+A8AAQUBAScY42YAAAAASUVORK5CYII=',
      ),
    );
  });
  tearDown(() async {
    if (await directory.exists()) await directory.delete(recursive: true);
  });

  test('export passes verified file path and preserves private copy', () async {
    String? received;
    final actions = PlatformDownloadMediaActions(
      files: files,
      exportImage: (path) async => received = path,
    );
    await actions.exportImage(image.uri);
    expect(received, image.path);
    expect(await image.exists(), isTrue);
  });

  for (final failure in {
    GalExceptionType.permissionDenied: DownloadFailureKind.permissionDenied,
    GalExceptionType.notEnoughSpace: DownloadFailureKind.storage,
    GalExceptionType.notSupportedFormat: DownloadFailureKind.unsupported,
  }.entries) {
    test('gallery ${failure.key.name} becomes safe download error', () async {
      final actions = PlatformDownloadMediaActions(
        files: files,
        exportImage: (_) async {
          throw GalException(
            type: failure.key,
            platformException: PlatformException(code: 'synthetic'),
            stackTrace: StackTrace.current,
          );
        },
      );
      await expectLater(
        actions.exportImage(image.uri),
        throwsA(
          isA<DownloadFailure>().having(
            (value) => value.kind,
            'kind',
            failure.value,
          ),
        ),
      );
    });
  }

  test(
    'share builds canonical artwork link with supplied iPad anchor',
    () async {
      ShareParams? received;
      final actions = PlatformDownloadMediaActions(
        files: files,
        share: (params) async {
          received = params;
          return const ShareResult(
            'synthetic-selected',
            ShareResultStatus.success,
          );
        },
      );
      final result = await actions.shareArtwork(
        artworkId: 'synthetic work',
        title: '合成作品',
        origin: const ShareOrigin(left: 10, top: 20, width: 30, height: 40),
      );
      expect(result, DownloadShareOutcome.shared);
      expect(
        received!.text,
        '合成作品\nhttps://www.pixiv.net/artworks/synthetic%20work',
      );
      expect(received!.sharePositionOrigin!.width, 30);
    },
  );

  test('dismissed share sheet is not reported as shared', () async {
    final actions = PlatformDownloadMediaActions(
      files: files,
      share: (_) async => const ShareResult('', ShareResultStatus.dismissed),
    );
    expect(
      await actions.shareArtwork(artworkId: '100', title: ''),
      DownloadShareOutcome.dismissed,
    );
  });

  test('invalid anchor is rejected without opening native sheet', () async {
    var called = false;
    final actions = PlatformDownloadMediaActions(
      files: files,
      share: (_) async {
        called = true;
        return const ShareResult('', ShareResultStatus.unavailable);
      },
    );
    await expectLater(
      actions.shareArtwork(
        artworkId: '100',
        title: '',
        origin: const ShareOrigin(left: 0, top: 0, width: 0, height: 20),
      ),
      throwsA(isA<DownloadFailure>()),
    );
    expect(called, isFalse);
  });
}

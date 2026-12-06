import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pixivo/core/network/cancellation_signal.dart';
import 'package:pixivo/features/downloads/data/download_image_processor.dart';
import 'package:pixivo/features/downloads/data/file_download_files.dart';
import 'package:pixivo/features/downloads/domain/download_models.dart';

const _scope = 'pixivo_downloads/synthetic-account';
const _part = '$_scope/job/0-1.part';
const _stem = '$_scope/job/0';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Directory directory;
  late FileDownloadFiles files;

  setUp(() async {
    directory = await Directory.systemTemp.createTemp('pixivo-download-test-');
    files = FileDownloadFiles(
      rootDirectory: () async => directory,
      scopeDirectory: _scope,
      availableBytes: () async => 4096,
    );
  });
  tearDown(() async {
    if (await directory.exists()) await directory.delete(recursive: true);
  });

  Future<File> writeSource([List<int>? bytes]) async {
    await files.prepare(_part);
    return File.fromUri(directory.uri.resolve(_part))
        .writeAsBytes(bytes ?? _pngBytes(), flush: true);
  }

  test(
    'original commits with detected extension and exact source bytes',
    () async {
      final source = await writeSource();
      final result = await files.finish(
        partPath: _part,
        destinationStem: _stem,
        format: DownloadFormat.original,
      );
      expect(result.relativePath, '$_stem.png');
      expect(result.byteCount, _pngBytes().length);
      expect(await source.exists(), isFalse);
      final uri = await files.fileUri(result.relativePath);
      expect(await File.fromUri(uri!).readAsBytes(), _pngBytes());
    },
  );

  test('same output format bypasses conversion', () async {
    final processor = _Processor()..rejectConversion = true;
    files = FileDownloadFiles(
      rootDirectory: () async => directory,
      scopeDirectory: _scope,
      imageProcessor: processor,
    );
    await writeSource();
    await files.finish(
      partPath: _part,
      destinationStem: _stem,
      format: DownloadFormat.png,
    );
    expect(processor.conversions, 0);
  });

  test(
    'finalization recovers a rename completed before status persistence',
    () async {
      await writeSource();
      final first = await files.finish(
        partPath: _part,
        destinationStem: _stem,
        format: DownloadFormat.original,
      );
      final recovered = await files.finish(
        partPath: _part,
        destinationStem: _stem,
        format: DownloadFormat.original,
      );
      expect(recovered.relativePath, first.relativePath);
      expect(recovered.byteCount, first.byteCount);
    },
  );

  test('recovery rejects a mismatched finalized extension', () async {
    await files.prepare(_part);
    await File.fromUri(directory.uri.resolve('$_stem.jpg'))
        .writeAsBytes(_pngBytes());
    await expectLater(
      files.finish(
        partPath: _part,
        destinationStem: _stem,
        format: DownloadFormat.jpeg,
      ),
      throwsA(
        isA<DownloadFailure>().having(
          (failure) => failure.kind,
          'kind',
          DownloadFailureKind.invalidFile,
        ),
      ),
    );
  });

  test(
    'conversion failure retains original and removes partial output',
    () async {
      final processor = _Processor()..rejectConversion = true;
      files = FileDownloadFiles(
        rootDirectory: () async => directory,
        scopeDirectory: _scope,
        imageProcessor: processor,
      );
      final source = await writeSource();
      await expectLater(
        files.finish(
          partPath: _part,
          destinationStem: _stem,
          format: DownloadFormat.jpeg,
        ),
        throwsA(
          isA<DownloadFailure>().having(
            (failure) => failure.kind,
            'kind',
            DownloadFailureKind.conversion,
          ),
        ),
      );
      expect(await source.readAsBytes(), _pngBytes());
      expect(
        await File.fromUri(directory.uri.resolve('$_part.converted.jpg'))
            .exists(),
        isFalse,
      );
      expect(
        await File.fromUri(directory.uri.resolve('$_stem.jpg')).exists(),
        isFalse,
      );
    },
  );

  test(
    'retry can convert retained original without another transfer',
    () async {
      final processor = _Processor()..rejectConversion = true;
      files = FileDownloadFiles(
        rootDirectory: () async => directory,
        scopeDirectory: _scope,
        imageProcessor: processor,
      );
      await writeSource();
      await expectLater(
        files.finish(
          partPath: _part,
          destinationStem: _stem,
          format: DownloadFormat.jpeg,
        ),
        throwsA(isA<DownloadFailure>()),
      );
      processor.rejectConversion = false;
      final result = await files.finish(
        partPath: _part,
        destinationStem: _stem,
        format: DownloadFormat.jpeg,
      );
      expect(result.originalRelativePath, _part);
      expect(result.relativePath, '$_stem.jpg');
      expect(await File.fromUri(directory.uri.resolve(_part)).exists(), isTrue);
    },
  );

  test(
    'cancellation preserves source and does not publish completed output',
    () async {
      final source = await writeSource();
      final cancellation = CancellationSignal()..cancel();
      await expectLater(
        files.finish(
          partPath: _part,
          destinationStem: _stem,
          format: DownloadFormat.original,
          cancellation: cancellation,
        ),
        throwsA(isA<RequestCancelled>()),
      );
      expect(await source.exists(), isTrue);
      expect(
        await File.fromUri(directory.uri.resolve('$_stem.png')).exists(),
        isFalse,
      );
    },
  );

  test(
    'HTML and truncated image files never become completed downloads',
    () async {
      await writeSource(utf8.encode('<html>synthetic failure</html>'));
      await expectLater(
        files.finish(
          partPath: _part,
          destinationStem: _stem,
          format: DownloadFormat.original,
        ),
        throwsA(
          isA<DownloadFailure>().having(
            (failure) => failure.kind,
            'kind',
            DownloadFailureKind.invalidFile,
          ),
        ),
      );
      await writeSource([0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a]);
      await expectLater(files.inspect(_part), throwsA(isA<DownloadFailure>()));
    },
  );

  test('missing files return no local URI', () async {
    expect(await files.fileUri('$_stem.png'), isNull);
  });

  test(
    'decodable image missing its terminal container marker is rejected',
    () async {
      final complete = _pngBytes();
      await writeSource(complete.sublist(0, complete.length - 12));
      await expectLater(
        files.finish(
          partPath: _part,
          destinationStem: _stem,
          format: DownloadFormat.original,
        ),
        throwsA(
          isA<DownloadFailure>().having(
            (failure) => failure.kind,
            'kind',
            DownloadFailureKind.invalidFile,
          ),
        ),
      );
    },
  );

  test(
    'paths cannot cross accounts or traverse outside private scope',
    () async {
      for (final path in [
        '/absolute/file.png',
        '$_scope/../other/image.png',
        'pixivo_downloads/another/job/image.png',
        '$_scope/job\\image.png',
        '$_scope/job/file:stream',
      ]) {
        await expectLater(files.prepare(path), throwsA(isA<DownloadFailure>()));
      }
      await expectLater(
        files.deleteJob(_scope),
        throwsA(isA<DownloadFailure>()),
      );
    },
  );

  test('usage and cleanup only count and delete this account', () async {
    await writeSource();
    final other = File.fromUri(
      directory.uri.resolve('pixivo_downloads/other/job/image.png'),
    );
    await other.parent.create(recursive: true);
    await other.writeAsBytes(_pngBytes());
    final usage = await files.usage(_scope);
    expect(usage.usedBytes, _pngBytes().length);
    expect(usage.availableBytes, 4096);
    await files.deleteJob('$_scope/job');
    expect(await File.fromUri(directory.uri.resolve(_part)).exists(), isFalse);
    expect(await other.exists(), isTrue);
  });

  test('unsupported space query leaves local usage available', () async {
    files = FileDownloadFiles(
      rootDirectory: () async => directory,
      scopeDirectory: _scope,
      availableBytes: () async => throw MissingPluginException(),
    );
    await writeSource();
    final usage = await files.usage(_scope);
    expect(usage.usedBytes, _pngBytes().length);
    expect(usage.availableBytes, isNull);
  });

  test('asset copies use only bundled demo resources', () async {
    files = FileDownloadFiles(
      rootDirectory: () async => directory,
      scopeDirectory: _scope,
      assetBundle: _Assets(),
    );
    await files.copyAsset(
      Uri.parse('asset:///assets/demo/synthetic.png'),
      _part,
    );
    expect(
      await File.fromUri(directory.uri.resolve(_part)).readAsBytes(),
      _pngBytes(),
    );
    await expectLater(
      files.copyAsset(Uri.parse('asset:///outside/image.png'), _part),
      throwsA(isA<DownloadFailure>()),
    );
  });

  test('external files are rejected before gallery access', () async {
    final external = File.fromUri(directory.uri.resolve('outside.png'));
    await external.writeAsBytes(_pngBytes());
    await expectLater(
      files.validateFileUri(external.uri),
      throwsA(isA<DownloadFailure>()),
    );
  });
}

Uint8List _pngBytes() => base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNk+A8AAQUBAScY42YAAAAASUVORK5CYII=',
);

class _Processor implements DownloadImageProcessor {
  var rejectConversion = false;
  var conversions = 0;

  @override
  Future<DownloadImageInfo> inspect(File source) async => DownloadImageInfo(
    extension: source.path.endsWith('.jpg') ? 'jpg' : 'png',
    width: 1,
    height: 1,
  );

  @override
  Future<void> convert(
    File source,
    File destination,
    DownloadFormat format, {
    CancellationSignal? cancellation,
  }) async {
    conversions++;
    await destination.writeAsBytes([1, 2, 3]);
    if (rejectConversion) {
      throw const DownloadFailure(DownloadFailureKind.conversion);
    }
  }
}

class _Assets extends CachingAssetBundle {
  @override
  Future<ByteData> load(String key) async => ByteData.sublistView(_pngBytes());
}

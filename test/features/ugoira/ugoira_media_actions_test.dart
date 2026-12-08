import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pixivo/core/network/cancellation_signal.dart';
import 'package:pixivo/features/downloads/data/file_download_files.dart';
import 'package:pixivo/features/downloads/data/platform_download_media_actions.dart';
import 'package:pixivo/features/downloads/domain/download_models.dart';
import 'package:share_plus/share_plus.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final files = FileDownloadFiles(
    rootDirectory: () => throw StateError('No filesystem allowed'),
    scopeDirectory: 'pixivo_downloads/synthetic',
  );
  final uri = Uri.file('/synthetic/animation.gif');
  test('generated GIF share uses validator result MIME and actual origin without reading file', () async {
    ShareParams? received;
    final actions = PlatformDownloadMediaActions(
      files: files,
      validateFile: (value) async {
        expect(value, uri);
        return uri;
      },
      share: (value) async {
        received = value;
        return const ShareResult('synthetic', ShareResultStatus.success);
      },
    );
    expect(
      await actions.shareFile(
        uri,
        isCurrent: () => true,
        origin: const ShareOrigin(left: 1, top: 2, width: 30, height: 40),
      ),
      DownloadShareOutcome.shared,
    );
    expect(received!.files!.single.path, uri.toFilePath());
    expect(received!.files!.single.mimeType, 'image/gif');
    expect(received!.sharePositionOrigin, const Rect.fromLTWH(1, 2, 30, 40));
    expect(received!.text, isNull);
  });
  test(
    'scope loss during platform validation prevents native share invocation',
    () async {
      final gate = Completer<Uri>();
      var current = true, called = false;
      final actions = PlatformDownloadMediaActions(
        files: files,
        validateFile: (_) => gate.future,
        share: (_) async {
          called = true;
          return const ShareResult('', ShareResultStatus.success);
        },
      );
      final pending = actions.shareFile(uri, isCurrent: () => current);
      final expected = expectLater(pending, throwsA(isA<RequestCancelled>()));
      current = false;
      gate.complete(uri);
      await expected;
      expect(called, false);
    },
  );
  test('invalid native share origin rejects before platform call', () async {
    var called = false;
    final actions = PlatformDownloadMediaActions(
      files: files,
      validateFile: (_) async => uri,
      share: (_) async {
        called = true;
        return const ShareResult('', ShareResultStatus.success);
      },
    );
    await expectLater(
      actions.shareFile(
        uri,
        isCurrent: () => true,
        origin: const ShareOrigin(left: 0, top: 0, width: 0, height: 10),
      ),
      throwsA(isA<DownloadFailure>()),
    );
    expect(called, false);
  });
  test('album settings channel reports result without checking or requesting permissions', () async {
    const channel = MethodChannel('com.poso.pixivo/album_settings');
    final calls = <MethodCall>[];
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(channel, (call) async {
      calls.add(call);
      return false;
    });
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
    final actions = PlatformDownloadMediaActions(files: files);
    expect(await actions.openAlbumSettings(), false);
    expect(calls.single.method, 'open');
    expect(calls.single.arguments, isNull);
  });
}

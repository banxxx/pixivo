import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:pixivo/core/network/cancellation_signal.dart';
import 'package:pixivo/features/artworks/data/demo_artworks.dart';
import 'package:pixivo/features/downloads/application/download_manager.dart';
import 'package:pixivo/features/downloads/data/download_codec.dart';
import 'package:pixivo/features/downloads/data/file_download_files.dart';
import 'package:pixivo/features/downloads/data/memory_download_store.dart';
import 'package:pixivo/features/downloads/domain/download_models.dart';
import 'package:pixivo/features/ugoira/data/isolate_ugoira_processor.dart';

import '../../support/ugoira_fakes.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late MemoryDownloadStore store;
  late FakeUgoiraFiles files;
  late NoNetworkDownloadTransport transport;
  late FakeUgoiraMedia media;
  late DownloadManager manager;
  final clip = unpackUgoira(syntheticUgoiraMetadata(), syntheticUgoiraZip());
  final gif = encodeUgoiraGif(clip);
  setUp(() {
    store = MemoryDownloadStore();
    files = FakeUgoiraFiles();
    transport = NoNetworkDownloadTransport();
    media = FakeUgoiraMedia();
    manager = DownloadManager(
      scope: 'synthetic-animation',
      store: store,
      transport: transport,
      files: files,
      mediaActions: media,
    );
  });
  tearDown(() async => manager.close());
  Future<String?> generate({CancellationSignal? signal}) => manager.generateGif(
    demoUgoiraDetail,
    source: clip.metadata.archive,
    cancellation: signal ?? CancellationSignal(),
    encode: (cancellation, report) async {
      report(1, 3);
      report(3, 3);
      cancellation.throwIfCancelled();
      return gif;
    },
  );

  test('commits a generated GIF in the existing account download queue and exports it', () async {
    final id = (await generate())!;
    final job = manager.state.jobs.single;
    expect(job.kind, DownloadKind.animationGif);
    expect(job.isCompleted, isTrue);
    expect(job.byteCount, gif.length);
    expect(job.pages.single.relativePath, endsWith('/animation.gif'));
    expect(transport.starts, 0);
    expect(
      (await manager.openJob(id)).single.uri.path,
      endsWith('/animation.gif'),
    );
    expect((await manager.exportJobs({id})).succeeded, {id});
    expect(media.albums, 1);
    expect(img.decodeGif(files.existing.values.single)!.numFrames, 3);
    final codec = DownloadCodec();
    final restored = codec.decode(codec.encode(job));
    expect(restored.kind, DownloadKind.animationGif);
    final legacy = jsonDecode(codec.encode(job)) as Map<String, dynamic>;
    legacy.remove('kind');
    expect(codec.decode(jsonEncode(legacy)).kind, DownloadKind.images);
  });
  test('duplicate completed export reuses the verified file', () async {
    final id = await generate();
    var encoded = false;
    final duplicate = await manager.generateGif(
      demoUgoiraDetail,
      source: clip.metadata.archive,
      cancellation: CancellationSignal(),
      encode: (_, _) async {
        encoded = true;
        return gif;
      },
    );
    expect(duplicate, id);
    expect(encoded, isFalse);
    expect(files.existing.length, 1);
  });
  test('cancel while writing cleans temporary and final files and keeps canceled task', () async {
    files.writeGate = Completer<void>();
    final signal = CancellationSignal();
    final pending = generate(signal: signal);
    final expected = expectLater(pending, throwsA(isA<RequestCancelled>()));
    await _until(() => files.writing != null);
    signal.cancel();
    files.writeGate!.complete();
    await expected;
    expect(files.existing, isEmpty);
    expect(
      manager.state.jobs.single.pages.single.status,
      DownloadPageStatus.canceled,
    );
  });
  test(
    'cancel from download management terminates the encoder signal',
    () async {
      final gate = Completer<void>();
      CancellationSignal? running;
      final pending = manager.generateGif(
        demoUgoiraDetail,
        source: clip.metadata.archive,
        cancellation: CancellationSignal(),
        encode: (signal, _) async {
          running = signal;
          await gate.future;
          signal.throwIfCancelled();
          return gif;
        },
      );
      final expected = expectLater(pending, throwsA(isA<RequestCancelled>()));
      await _until(() => running != null);
      await manager.cancel(manager.state.jobs.single.id);
      expect(running!.isCancelled, isTrue);
      gate.complete();
      await expected;
      expect(files.existing, isEmpty);
    },
  );
  test(
    'storage failure leaves a retryable record and no partial file',
    () async {
      files.failWrite = true;
      await expectLater(generate(), throwsA(isA<DownloadFailure>()));
      expect(manager.state.jobs.single.hasFailures, isTrue);
      expect(files.existing, isEmpty);
      files.failWrite = false;
      expect(await generate(), isNotNull);
      expect(manager.state.jobs.single.isCompleted, isTrue);
    },
  );
  test(
    'missing GIF never sends its ZIP to the image download transport',
    () async {
      final id = (await generate())!;
      files.existing.clear();
      await manager.refresh();
      await manager.retry(id);
      expect(
        manager.state.jobs.single.pages.single.status,
        DownloadPageStatus.missing,
      );
      expect(transport.starts, 0);
      expect(await generate(), id);
      expect(manager.state.jobs.single.isCompleted, isTrue);
    },
  );
  test('restarting a task interrupted during local encoding exposes explicit restart', () async {
    await generate();
    final job = manager.state.jobs.single;
    await manager.close();
    await store.saveJob(
      'synthetic-animation',
      job.copyWith(
        pages: [
          DownloadPage(
            index: 0,
            source: clip.metadata.archive,
            status: DownloadPageStatus.transcoding,
          ),
        ],
      ),
    );
    manager = DownloadManager(
      scope: 'synthetic-animation',
      store: store,
      transport: NoNetworkDownloadTransport(),
      files: files,
      mediaActions: media,
    );
    await manager.initialize();
    expect(manager.state.jobs.single.isPaused, isTrue);
    await manager.resume(job.id);
    expect(manager.state.jobs.single.isPaused, isTrue);
  });
  test('account shutdown waits for cancellation cleanup', () async {
    files.writeGate = Completer<void>();
    final pending = generate();
    final expected = expectLater(pending, throwsA(isA<RequestCancelled>()));
    await _until(() => files.writing != null);
    final closing = manager.close();
    expect(files.writing!.isCancelled, isTrue);
    files.writeGate!.complete();
    await expected;
    await closing;
    expect(files.existing, isEmpty);
    expect(
      (await store.readJobs('synthetic-animation')).single.isPaused,
      isTrue,
    );
  });
  test('real file commit verifies GIF and refuses paths outside its synthetic scope', () async {
    final temporary = await Directory.systemTemp.createTemp(
      'pixivo-s17-synthetic-',
    );
    addTearDown(() => temporary.delete(recursive: true));
    final actual = FileDownloadFiles(
      rootDirectory: () async => temporary,
      scopeDirectory: 'pixivo_downloads/synthetic',
      availableBytes: () async => 1024 * 1024,
    );
    final result = await actual.writeGif(
      partPath: 'pixivo_downloads/synthetic/generated/out.part',
      destinationStem: 'pixivo_downloads/synthetic/generated/animation',
      bytes: gif,
      cancellation: CancellationSignal(),
    );
    expect(result.relativePath, endsWith('.gif'));
    final uri = (await actual.fileUri(result.relativePath))!;
    expect(img.decodeGif(await File.fromUri(uri).readAsBytes())!.numFrames, 3);
    expect(
      await File.fromUri(
        temporary.uri.resolve('pixivo_downloads/synthetic/generated/out.part'),
      ).exists(),
      isFalse,
    );
    await expectLater(
      actual.writeGif(
        partPath: '../escape.part',
        destinationStem: '../escape',
        bytes: gif,
        cancellation: CancellationSignal(),
      ),
      throwsA(isA<DownloadFailure>()),
    );
  });
}

Future<void> _until(bool Function() ready) async {
  for (var attempt = 0; attempt < 300 && !ready(); attempt++) {
    await Future<void>.delayed(const Duration(milliseconds: 2));
  }
  expect(ready(), isTrue);
}

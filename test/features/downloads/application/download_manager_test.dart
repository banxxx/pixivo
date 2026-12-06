import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:pixivo/app/download_providers.dart';
import 'package:pixivo/core/network/cancellation_signal.dart';
import 'package:pixivo/features/artworks/domain/artist.dart';
import 'package:pixivo/features/artworks/domain/artwork.dart';
import 'package:pixivo/features/artworks/domain/artwork_detail.dart';
import 'package:pixivo/features/artworks/domain/artwork_page.dart';
import 'package:pixivo/features/artworks/domain/image_variants.dart';
import 'package:pixivo/features/downloads/application/download_manager.dart';
import 'package:pixivo/features/downloads/domain/download_models.dart';

void main() {
  late _Store store;
  late _Transport transport;
  late _Files files;
  late _Media media;
  late DownloadManager manager;

  setUp(() async {
    store = _Store();
    transport = _Transport();
    files = _Files();
    media = _Media();
    manager = DownloadManager(
      scope: 'synthetic-alice',
      store: store,
      transport: transport,
      files: files,
      mediaActions: media,
      clock: () => DateTime.utc(2026, 12, 4),
    );
    await manager.initialize();
  });
  tearDown(() => manager.close());

  test(
    'records selected pages before starting transfers and merges duplicates',
    () async {
      transport.beforeStart = (request) {
        expect(
          store.jobs.values.single.pages.any(
            (page) => page.transferId == request.id,
          ),
          isTrue,
        );
      };
      final first = await manager.enqueue(_detail(), fromPage: 0, toPage: 0);
      expect(first, isNotNull);
      expect(transport.started, hasLength(1));
      expect(await manager.enqueue(_detail(), fromPage: 0, toPage: 0), first);
      expect(transport.started, hasLength(1));
      expect(await manager.enqueue(_detail(), fromPage: 1, toPage: 1), first);
      expect(manager.state.jobs.single.pages.map((page) => page.index), [0, 1]);
      expect(transport.started, hasLength(2));
      expect(
        transport.started.first.relativePath,
        startsWith('pixivo_downloads/synthetic-alice/'),
      );
    },
  );

  test('database failure prevents any untracked transfer', () async {
    store.failWrites = true;
    expect(await manager.enqueue(_detail()), isNull);
    expect(transport.started, isEmpty);
    expect(manager.state.error?.kind, DownloadFailureKind.storage);
  });

  test('single tap saves only current original page', () async {
    await manager.saveOriginal(_detail(), currentPage: 1);
    final job = manager.state.jobs.single;
    expect(job.quality, DownloadQuality.original);
    expect(job.format, DownloadFormat.original);
    expect(job.pages.single.index, 1);
    expect(transport.started.single.url.path, '/1.png');
  });

  test('invalid or unavailable page ranges do not partially enqueue', () async {
    expect(await manager.enqueue(_detail(), fromPage: 2, toPage: 3), isNull);
    expect(transport.started, isEmpty);
    expect(await manager.enqueue(_detail(missingPage: 1)), isNull);
    expect(manager.state.error?.kind, DownloadFailureKind.notFound);
    expect(transport.started, isEmpty);
  });

  test(
    'tracks network progress and waits for local validation before complete',
    () async {
      await manager.enqueue(_detail(), toPage: 0);
      final request = transport.started.single;
      final gate = Completer<void>();
      files.finishGate = gate.future;
      transport.emit(
        TransferUpdate(
          id: request.id,
          status: DownloadPageStatus.downloading,
          receivedBytes: 20,
          totalBytes: 100,
          speedBytesPerSecond: 10,
          remainingSeconds: 8,
        ),
      );
      await _until(() => manager.state.jobs.single.receivedBytes == 20);
      expect(manager.state.jobs.single.progress, 0.2);
      files.existing.add(request.relativePath);
      transport.emit(
        TransferUpdate(
          id: request.id,
          status: DownloadPageStatus.completed,
          totalBytes: 100,
          receivedBytes: 100,
        ),
      );
      await _until(
        () =>
            manager.state.jobs.single.pages.single.status ==
            DownloadPageStatus.transcoding,
      );
      expect(manager.state.jobs.single.isCompleted, isFalse);
      gate.complete();
      await _until(() => manager.state.jobs.single.isCompleted);
      expect(manager.state.jobs.single.byteCount, 100);
      expect(
        manager.state.jobs.single.pages.single.relativePath,
        endsWith('/0.png'),
      );
    },
  );

  test('failed image validation never promotes a network response', () async {
    await manager.enqueue(_detail(), toPage: 0);
    files.failure = const DownloadFailure(DownloadFailureKind.invalidFile);
    transport.emit(
      TransferUpdate(
        id: transport.started.single.id,
        status: DownloadPageStatus.completed,
      ),
    );
    await _until(() => manager.state.jobs.single.hasFailures);
    expect(
      manager.state.jobs.single.pages.single.failure?.kind,
      DownloadFailureKind.invalidFile,
    );
    expect(manager.state.jobs.single.isCompleted, isFalse);
  });

  test('cancel rejects a late native completion', () async {
    final id = (await manager.enqueue(_detail(), toPage: 0))!;
    final request = transport.started.single;
    await manager.cancel(id);
    transport.emit(
      TransferUpdate(id: request.id, status: DownloadPageStatus.completed),
    );
    await _turns();
    expect(
      manager.state.jobs.single.pages.single.status,
      DownloadPageStatus.canceled,
    );
    expect(files.finished, isEmpty);
  });

  test('cancel after completed keeps the committed image', () async {
    final id = (await manager.enqueue(_detail(), toPage: 0))!;
    await _complete(manager, transport, files, transport.started.single);
    final path = manager.state.jobs.single.pages.single.relativePath;
    await manager.cancel(id);
    expect(manager.state.jobs.single.isCompleted, isTrue);
    expect(files.existing, contains(path));
  });

  test('retry uses a new attempt and ignores older completion', () async {
    final id = (await manager.enqueue(_detail(), toPage: 0))!;
    final old = transport.started.single;
    transport.emit(
      TransferUpdate(
        id: old.id,
        status: DownloadPageStatus.failed,
        failure: const DownloadFailure(DownloadFailureKind.network),
      ),
    );
    await _until(() => manager.state.jobs.single.hasFailures);
    await manager.retry(id);
    final current = transport.started.last;
    expect(current.id, isNot(old.id));
    expect(manager.state.jobs.single.pages.single.attempt, 2);
    transport.emit(
      TransferUpdate(id: old.id, status: DownloadPageStatus.completed),
    );
    await _turns();
    expect(
      manager.state.jobs.single.pages.single.status,
      DownloadPageStatus.queued,
    );
    await _complete(manager, transport, files, current);
  });

  test(
    'partial retry preserves completed pages and only retries failures',
    () async {
      final id = (await manager.enqueue(_detail()))!;
      final first = transport.started[0];
      final second = transport.started[1];
      files.existing.add(first.relativePath);
      transport.emit(
        TransferUpdate(id: first.id, status: DownloadPageStatus.completed),
      );
      transport.emit(
        TransferUpdate(
          id: second.id,
          status: DownloadPageStatus.failed,
          failure: const DownloadFailure(DownloadFailureKind.network),
        ),
      );
      await _until(
        () =>
            manager.state.jobs.single.completedPages == 1 &&
            manager.state.jobs.single.hasFailures,
      );
      await manager.retry(id);
      expect(transport.started, hasLength(3));
      expect(transport.started.last.url, second.url);
      expect(manager.state.jobs.single.completedPages, 1);
    },
  );

  test('unsupported pause resumes from a fresh transfer attempt', () async {
    final id = (await manager.enqueue(_detail(), toPage: 0))!;
    final old = transport.started.single.id;
    await manager.pause(id);
    expect(manager.state.jobs.single.isPaused, isTrue);
    expect(transport.canceled, contains(old));
    await manager.resume(id);
    expect(transport.started, hasLength(2));
    expect(transport.started.last.id, isNot(old));
  });

  test('successful native resume keeps the stable attempt id', () async {
    transport.canPause = true;
    transport.canResume = true;
    final id = (await manager.enqueue(_detail(), toPage: 0))!;
    final old = transport.started.single.id;
    await manager.pause(id);
    await manager.resume(id);
    expect(transport.started, hasLength(1));
    expect(transport.resumed, [old]);
    expect(manager.state.jobs.single.pages.single.transferId, old);
  });

  test(
    'conversion failure retains source and retries without network',
    () async {
      final id = (await manager.enqueue(
        _detail(),
        toPage: 0,
        format: DownloadFormat.jpeg,
      ))!;
      final request = transport.started.single;
      files.existing.add(request.relativePath);
      files.failure = const DownloadFailure(DownloadFailureKind.conversion);
      transport.emit(
        TransferUpdate(id: request.id, status: DownloadPageStatus.completed),
      );
      await _until(() => manager.state.jobs.single.hasFailures);
      expect(
        manager.state.jobs.single.pages.single.originalRelativePath,
        request.relativePath,
      );
      files.failure = null;
      await manager.retry(id);
      await _until(() => manager.state.jobs.single.isCompleted);
      expect(transport.started, hasLength(1));
      expect(
        manager.state.jobs.single.pages.single.relativePath,
        endsWith('.jpeg'),
      );
    },
  );

  test('conversion runs one page at a time', () async {
    await manager.enqueue(_detail(), format: DownloadFormat.png);
    final gate = Completer<void>();
    files.finishGate = gate.future;
    for (final request in transport.started) {
      files.existing.add(request.relativePath);
      transport.emit(
        TransferUpdate(id: request.id, status: DownloadPageStatus.completed),
      );
    }
    await _until(() => files.finishing == 1);
    await _turns();
    expect(files.maxFinishing, 1);
    gate.complete();
    await _until(() => manager.state.jobs.single.isCompleted);
    expect(files.maxFinishing, 1);
  });

  test(
    'pause during conversion prevents completion then resumes retained source',
    () async {
      final id = (await manager.enqueue(
        _detail(),
        toPage: 0,
        format: DownloadFormat.jpeg,
      ))!;
      final gate = Completer<void>();
      files.finishGate = gate.future;
      final request = transport.started.single;
      files.existing.add(request.relativePath);
      transport.emit(
        TransferUpdate(id: request.id, status: DownloadPageStatus.completed),
      );
      await _until(() => files.finishing == 1);
      await manager.pause(id);
      gate.complete();
      await _turns();
      expect(manager.state.jobs.single.isPaused, isTrue);
      files.finishGate = null;
      await manager.resume(id);
      await _until(() => manager.state.jobs.single.isCompleted);
      expect(transport.started, hasLength(1));
    },
  );

  test('recovery finds a completed native transfer and commits it', () async {
    await manager.enqueue(_detail(), toPage: 0);
    final request = transport.started.single;
    final snapshot = store.jobs.values.single;
    await manager.close();
    store.jobs[snapshot.id] = snapshot;
    transport = _Transport()
      ..recovered[request.id] = TransferUpdate(
        id: request.id,
        status: DownloadPageStatus.completed,
      );
    files.existing.add(request.relativePath);
    manager = _newManager(store, transport, files, media);
    await manager.initialize();
    await _until(() => manager.state.jobs.single.isCompleted);
    expect(transport.started, isEmpty);
  });

  test('recovery turns lost committed files into missing records', () async {
    await manager.enqueue(_detail(), toPage: 0);
    await _complete(manager, transport, files, transport.started.single);
    await manager.close();
    files.existing.clear();
    transport = _Transport();
    manager = _newManager(store, transport, files, media);
    await manager.initialize();
    expect(
      manager.state.jobs.single.pages.single.status,
      DownloadPageStatus.missing,
    );
    expect(await manager.openJob(manager.state.jobs.single.id), isEmpty);
  });

  test(
    'recovery pauses interrupted native tasks until explicit resume',
    () async {
      await manager.enqueue(_detail(), toPage: 0);
      final snapshot = store.jobs.values.single;
      await manager.close();
      store.jobs[snapshot.id] = snapshot;
      transport = _Transport();
      manager = _newManager(store, transport, files, media);
      await manager.initialize();
      expect(manager.state.jobs.single.isPaused, isTrue);
      expect(transport.started, isEmpty);
    },
  );

  test('native completion during startup waits for persisted jobs', () async {
    await manager.enqueue(_detail(), toPage: 0);
    final snapshot = store.jobs.values.single;
    final request = transport.started.single;
    await manager.close();
    store.jobs[snapshot.id] = snapshot;
    transport = _Transport();
    transport.onInitialize = () => transport.emit(
      TransferUpdate(id: request.id, status: DownloadPageStatus.completed),
    );
    files.existing.add(request.relativePath);
    manager = _newManager(store, transport, files, media);
    await manager.initialize();
    await _until(() => manager.state.jobs.single.isCompleted);
    expect(transport.started, isEmpty);
  });

  test(
    'late queue notifications cannot regress active network progress',
    () async {
      await manager.enqueue(_detail(), toPage: 0);
      final id = transport.started.single.id;
      transport.emit(
        TransferUpdate(
          id: id,
          status: DownloadPageStatus.downloading,
          receivedBytes: 50,
          totalBytes: 100,
        ),
      );
      await _until(() => manager.state.jobs.single.receivedBytes == 50);
      transport.emit(TransferUpdate(id: id, status: DownloadPageStatus.queued));
      transport.emit(
        TransferUpdate(id: id, status: DownloadPageStatus.waitingForNetwork),
      );
      await _turns();
      expect(
        manager.state.jobs.single.pages.single.status,
        DownloadPageStatus.downloading,
      );
      expect(manager.state.jobs.single.receivedBytes, 50);
    },
  );

  test(
    'ready barrier prevents transport access before previous scope closes',
    () async {
      await manager.close();
      transport = _Transport();
      final ready = Completer<void>();
      manager = DownloadManager(
        scope: 'synthetic-alice',
        store: store,
        transport: transport,
        files: files,
        mediaActions: media,
        ready: ready.future,
      );
      final loading = manager.initialize();
      await _turns();
      expect(transport.initializations, 0);
      ready.complete();
      await loading;
      expect(transport.initializations, 1);
    },
  );

  test(
    'wifi preference applies to queued tasks and concurrency configuration',
    () async {
      await manager.setPreferences(
        const DownloadPreferences(wifiOnly: true, maxConcurrent: 4),
      );
      await manager.enqueue(_detail(), toPage: 0);
      expect(transport.started.single.wifiOnly, isTrue);
      expect(transport.preferences.maxConcurrent, 4);
      transport.emit(
        TransferUpdate(
          id: transport.started.single.id,
          status: DownloadPageStatus.waitingForNetwork,
        ),
      );
      await _until(
        () =>
            manager.state.jobs.single.pages.single.status ==
            DownloadPageStatus.waitingForNetwork,
      );
    },
  );

  test('preference persistence failure rolls back executor settings', () async {
    store.failWrites = true;
    await manager.setPreferences(
      const DownloadPreferences(wifiOnly: true, maxConcurrent: 4),
    );
    expect(manager.state.preferences.maxConcurrent, 2);
    expect(transport.preferences.maxConcurrent, 2);
    expect(manager.state.error?.kind, DownloadFailureKind.storage);
  });

  test(
    'export uses existing files and returns per-job permission failures',
    () async {
      final id = (await manager.enqueue(_detail(), toPage: 0))!;
      await _complete(manager, transport, files, transport.started.single);
      media.failExport = true;
      final failed = await manager.exportJobs({id});
      expect(failed.failures[id]?.kind, DownloadFailureKind.permissionDenied);
      expect(transport.started, hasLength(1));
      media.failExport = false;
      final succeeded = await manager.exportJobs({id});
      expect(succeeded.succeeded, {id});
      expect(media.exported.single.scheme, 'file');
      expect(manager.state.jobs.single.isCompleted, isTrue);
    },
  );

  test(
    'delete failure retains a recoverable record and success removes it',
    () async {
      final id = (await manager.enqueue(_detail(), toPage: 0))!;
      await _complete(manager, transport, files, transport.started.single);
      files.failDelete = true;
      final failed = await manager.deleteJobs({id});
      expect(failed.failures[id]?.kind, DownloadFailureKind.storage);
      expect(manager.state.jobs, hasLength(1));
      files.failDelete = false;
      final done = await manager.deleteJobs({id});
      expect(done.succeeded, {id});
      expect(manager.state.jobs, isEmpty);
      expect(store.jobs, isEmpty);
    },
  );

  test(
    'account deactivation rejects late events and saves paused intent',
    () async {
      final id = (await manager.enqueue(_detail(), toPage: 0))!;
      final request = transport.started.single;
      manager.deactivate();
      transport.emit(
        TransferUpdate(id: request.id, status: DownloadPageStatus.completed),
      );
      await manager.close();
      expect(files.finished, isEmpty);
      expect(store.jobs[id]!.isPaused, isTrue);
      expect(transport.canceled, contains(request.id));
    },
  );

  test(
    'missing source files are reflected while opening a completed job',
    () async {
      final id = (await manager.enqueue(_detail(), toPage: 0))!;
      await _complete(manager, transport, files, transport.started.single);
      files.existing.clear();
      expect(await manager.openJob(id), isEmpty);
      expect(
        manager.state.jobs.single.pages.single.status,
        DownloadPageStatus.missing,
      );
      expect(manager.state.error?.kind, DownloadFailureKind.notFound);
    },
  );

  test('failed native cleanup keeps its identity and can be retried', () async {
    final id = (await manager.enqueue(_detail(), toPage: 0))!;
    final request = transport.started.single;
    transport.failCancel = true;
    await expectLater(manager.close(), throwsA(isA<DownloadFailure>()));
    expect(store.jobs[id]!.pages.single.transferId, request.id);
    expect(store.jobs[id]!.pages.single.isActive, isTrue);
    expect(transport.closed, isFalse);
    transport.failCancel = false;
    await manager.close();
    expect(store.jobs[id]!.isPaused, isTrue);
    expect(transport.closed, isTrue);
  });

  test(
    'close retries cancellation for a desired pause that failed natively',
    () async {
      final id = (await manager.enqueue(_detail(), toPage: 0))!;
      transport.failCancel = true;
      await manager.pause(id);
      expect(manager.state.jobs.single.isPaused, isTrue);
      transport.failCancel = false;
      await manager.close();
      expect(transport.canceled, hasLength(2));
      expect(transport.closed, isTrue);
    },
  );

  test('demo assets use local copying and complete through the same files contract', () async {
    await manager.enqueue(_detail(asset: true), toPage: 0);
    await _until(() => manager.state.jobs.single.isCompleted);
    expect(transport.started, isEmpty);
    expect(files.copiedAssets, hasLength(1));
  });

  test('rapid account replacement waits for only preceding managers', () async {
    await manager.close();
    final lifecycle = DownloadLifecycle();
    DownloadManager create(
      String scope,
      _Transport native,
      Future<void> Function() before,
    ) => DownloadManager(
      scope: scope,
      store: _Store(),
      transport: native,
      files: _Files(),
      mediaActions: _Media(),
      beforeInitialize: before,
    );
    final firstTransport = _Transport();
    final first = lifecycle.activate(
      (before) => create('first', firstTransport, before),
    );
    await first.initialize();
    await first.enqueue(_detail(), toPage: 0);
    final cancelGate = Completer<void>();
    firstTransport.cancelGate = cancelGate.future;
    final secondTransport = _Transport();
    final second = lifecycle.activate(
      (before) => create('second', secondTransport, before),
    );
    final secondInitialization = second.initialize();
    final thirdTransport = _Transport();
    manager = lifecycle.activate(
      (before) => create('third', thirdTransport, before),
    );
    final thirdInitialization = manager.initialize();
    await _until(() => firstTransport.canceled.isNotEmpty);
    expect(secondTransport.initializations, 0);
    expect(thirdTransport.initializations, 0);
    cancelGate.complete();
    await Future.wait([secondInitialization, thirdInitialization]);
    expect(secondTransport.initializations, 0);
    expect(thirdTransport.initializations, 1);
    expect(manager.state.error, isNull);
    await lifecycle.close();
  });

  test(
    'account cleanup failure blocks new work and refresh retries cleanup',
    () async {
      await manager.close();
      final lifecycle = DownloadLifecycle();
      final firstTransport = _Transport();
      final first = lifecycle.activate(
        (before) => DownloadManager(
          scope: 'first',
          store: _Store(),
          transport: firstTransport,
          files: _Files(),
          mediaActions: _Media(),
          beforeInitialize: before,
        ),
      );
      await first.initialize();
      await first.enqueue(_detail(), toPage: 0);
      firstTransport.failCancel = true;
      final secondTransport = _Transport();
      manager = lifecycle.activate(
        (before) => DownloadManager(
          scope: 'second',
          store: _Store(),
          transport: secondTransport,
          files: _Files(),
          mediaActions: _Media(),
          beforeInitialize: before,
        ),
      );
      await manager.initialize();
      expect(manager.state.error?.kind, DownloadFailureKind.network);
      expect(await manager.enqueue(_detail()), isNull);
      expect(secondTransport.initializations, 0);
      firstTransport.failCancel = false;
      await manager.refresh();
      expect(secondTransport.initializations, 1);
      expect(await manager.enqueue(_detail(), toPage: 0), isNotNull);
      await lifecycle.close();
    },
  );

  test(
    'share returns cancellation and passes only public artwork context',
    () async {
      media.outcome = DownloadShareOutcome.dismissed;
      expect(
        await manager.shareArtwork(_detail()),
        DownloadShareOutcome.dismissed,
      );
      expect(media.shared, ['synthetic-artwork']);
    },
  );
}

Future<void> _complete(
  DownloadManager manager,
  _Transport transport,
  _Files files,
  TransferRequest request,
) async {
  files.existing.add(request.relativePath);
  transport.emit(
    TransferUpdate(id: request.id, status: DownloadPageStatus.completed),
  );
  await _until(() => manager.state.jobs.single.isCompleted);
}

Future<void> _until(bool Function() predicate) async {
  for (var attempt = 0; attempt < 100; attempt++) {
    if (predicate()) return;
    await Future<void>.delayed(Duration.zero);
  }
  fail('Synthetic operation did not reach the expected state.');
}

Future<void> _turns() async {
  for (var index = 0; index < 8; index++) {
    await Future<void>.delayed(Duration.zero);
  }
}

DownloadManager _newManager(
  _Store store,
  _Transport transport,
  _Files files,
  _Media media,
) => DownloadManager(
  scope: 'synthetic-alice',
  store: store,
  transport: transport,
  files: files,
  mediaActions: media,
  clock: () => DateTime.utc(2026, 12, 4),
);

ArtworkDetail _detail({int? missingPage, bool asset = false}) {
  ImageVariants images(int index) => ImageVariants(
    original: Uri.parse(
      asset
          ? 'asset:///assets/demo/night.webp'
          : 'https://images.example.invalid/$index.png',
    ),
    large: Uri.parse(
      asset
          ? 'asset:///assets/demo/night.webp'
          : 'https://images.example.invalid/$index-large.png',
    ),
    medium: Uri.parse(
      asset
          ? 'asset:///assets/demo/night.webp'
          : 'https://images.example.invalid/$index-medium.png',
    ),
  );
  return ArtworkDetail(
    artwork: Artwork(
      id: 'synthetic-artwork',
      title: '合成下载作品',
      artist: const Artist(name: '合成作者'),
      images: images(0),
      pageCount: 2,
    ),
    pages: [
      for (var index = 0; index < 2; index++)
        if (index != missingPage)
          ArtworkPage(index: index, images: images(index)),
    ],
  );
}

class _Store implements DownloadStore {
  final jobs = <String, DownloadJob>{};
  DownloadPreferences preferences = const DownloadPreferences();
  bool failWrites = false;
  @override
  Future<List<DownloadJob>> readJobs(String scope) async =>
      jobs.values.toList();
  @override
  Future<void> saveJob(String scope, DownloadJob job) async {
    if (failWrites) throw const DownloadFailure(DownloadFailureKind.storage);
    jobs[job.id] = job;
  }

  @override
  Future<void> deleteJob(String scope, String id) async => jobs.remove(id);
  @override
  Future<DownloadPreferences> readPreferences(String scope) async =>
      preferences;
  @override
  Future<void> writePreferences(String scope, DownloadPreferences value) async {
    if (failWrites) throw const DownloadFailure(DownloadFailureKind.storage);
    preferences = value;
  }
}

class _Transport implements DownloadTransport {
  final _updates = StreamController<TransferUpdate>.broadcast();
  final started = <TransferRequest>[];
  final canceled = <String>[];
  final resumed = <String>[];
  final recovered = <String, TransferUpdate>{};
  DownloadPreferences preferences = const DownloadPreferences();
  bool canPause = false;
  bool canResume = false;
  bool failCancel = false;
  Future<void>? cancelGate;
  bool closed = false;
  void Function(TransferRequest)? beforeStart;
  void Function()? onInitialize;
  int initializations = 0;
  void emit(TransferUpdate update) => _updates.add(update);
  @override
  Stream<TransferUpdate> get updates => _updates.stream;
  @override
  Future<void> initialize() async {
    initializations++;
    onInitialize?.call();
  }

  @override
  Future<void> configure(DownloadPreferences value) async {
    preferences = value;
  }

  @override
  Future<bool> start(TransferRequest request) async {
    beforeStart?.call(request);
    started.add(request);
    return true;
  }

  @override
  Future<bool> pause(String id) async => canPause;
  @override
  Future<bool> resume(String id) async {
    resumed.add(id);
    return canResume;
  }

  @override
  Future<void> cancel(String id) async {
    canceled.add(id);
    await cancelGate;
    if (failCancel) throw const DownloadFailure(DownloadFailureKind.network);
  }

  @override
  Future<void> forget(Set<String> ids) async {}

  @override
  Future<Map<String, TransferUpdate>> recover(Set<String> ids) async => {
    for (final id in ids)
      if (recovered.containsKey(id)) id: recovered[id]!,
  };
  @override
  Future<void> close() async {
    closed = true;
    await _updates.close();
  }
}

class _Files implements DownloadFiles {
  final existing = <String>{};
  final finished = <String>[];
  final copiedAssets = <Uri>[];
  Future<void>? finishGate;
  DownloadFailure? failure;
  bool failDelete = false;
  int finishing = 0;
  int maxFinishing = 0;
  @override
  Future<void> prepare(String path) async {}
  @override
  Future<void> copyAsset(
    Uri asset,
    String path, {
    CancellationSignal? cancellation,
  }) async {
    copiedAssets.add(asset);
    existing.add(path);
  }

  @override
  Future<DownloadedFile> finish({
    required String partPath,
    required String destinationStem,
    required DownloadFormat format,
    CancellationSignal? cancellation,
  }) async {
    finishing++;
    if (finishing > maxFinishing) maxFinishing = finishing;
    try {
      await finishGate;
      cancellation?.throwIfCancelled();
      if (failure != null) throw failure!;
      if (!existing.contains(partPath)) {
        throw const DownloadFailure(DownloadFailureKind.notFound);
      }
      final path =
          '$destinationStem.${format == DownloadFormat.original ? 'png' : format.name}';
      existing.add(path);
      existing.remove(partPath);
      finished.add(path);
      return DownloadedFile(relativePath: path, byteCount: 100);
    } finally {
      finishing--;
    }
  }

  @override
  Future<DownloadedFile?> inspect(String path) async => existing.contains(path)
      ? DownloadedFile(relativePath: path, byteCount: 100)
      : null;
  @override
  Future<Uri?> fileUri(String path) async =>
      existing.contains(path) ? Uri.file('/synthetic/$path') : null;
  @override
  Future<void> deleteFiles(List<String> paths) async {
    existing.removeAll(paths);
  }

  @override
  Future<void> deleteJob(String directory) async {
    if (failDelete) throw const DownloadFailure(DownloadFailureKind.storage);
    existing.removeWhere((path) => path.startsWith('$directory/'));
  }

  @override
  Future<DownloadStorageUsage> usage(String directory) async =>
      DownloadStorageUsage(
        usedBytes: existing.length * 100,
        availableBytes: 1000000,
      );
}

class _Media implements DownloadMediaActions {
  final exported = <Uri>[];
  final shared = <String>[];
  bool failExport = false;
  DownloadShareOutcome outcome = DownloadShareOutcome.shared;
  @override
  Future<void> exportImage(Uri file) async {
    if (failExport) {
      throw const DownloadFailure(DownloadFailureKind.permissionDenied);
    }
    exported.add(file);
  }

  @override
  Future<DownloadShareOutcome> shareArtwork({
    required String artworkId,
    required String title,
    ShareOrigin? origin,
  }) async {
    shared.add(artworkId);
    return outcome;
  }
}

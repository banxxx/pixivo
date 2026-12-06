import 'dart:async';

import 'package:background_downloader/background_downloader.dart' as native;
import 'package:flutter_test/flutter_test.dart';
import 'package:pixivo/core/network/cancellation_signal.dart';
import 'package:pixivo/features/downloads/data/background_download_transport.dart';
import 'package:pixivo/features/downloads/domain/download_models.dart';

void main() {
  late _Downloader client;
  late BackgroundDownloadTransport transport;
  late List<TransferUpdate> events;
  late StreamSubscription<TransferUpdate> subscription;

  setUp(() {
    client = _Downloader();
    transport = BackgroundDownloadTransport(
      scope: 'synthetic',
      downloader: client,
    );
    events = [];
    subscription = transport.updates.listen(events.add);
  });

  tearDown(() async {
    await subscription.cancel();
    await transport.close();
  });

  test(
    'initialization registers scoped callbacks before background recovery',
    () async {
      await transport.initialize();
      await transport.initialize();
      expect(client.operations, [
        'callbacks',
        'ready',
        'track:pages:false',
        'recover',
      ]);
    },
  );

  test('failed native initialization can retry', () async {
    client.failReady = true;
    await expectLater(
      transport.initialize(),
      throwsA(_failure(DownloadFailureKind.storage)),
    );
    client.failReady = false;
    await transport.initialize();
    expect(
      client.operations.where((value) => value == 'recover'),
      hasLength(1),
    );
    expect(await transport.start(_request()), isTrue);
  });

  test(
    'settings configure native concurrency and leave running tasks intact',
    () async {
      await transport.configure(
        const DownloadPreferences(wifiOnly: true, maxConcurrent: 4),
      );
      expect(
        client.configuration,
        contains((native.Config.holdingQueue, (4, 4, 4))),
      );
      expect(
        client.configuration,
        contains((native.Config.skipExistingFiles, false)),
      );
      expect(client.wifiRequirement, native.RequireWiFi.forAllTasks);
      expect(client.rescheduleRunning, isFalse);
    },
  );

  test('unsupported native configuration is reported safely', () async {
    client.configurationReply = [
      (native.Config.holdingQueue, 'not implemented'),
    ];
    await expectLater(
      transport.configure(const DownloadPreferences()),
      throwsA(_failure(DownloadFailureKind.unsupported)),
    );
  });

  test(
    'enqueue uses a stable attempt id and private relative staging path',
    () async {
      expect(await transport.start(_request()), isTrue);
      final task = client.enqueued.single;
      expect(task.taskId, 'synthetic-job-0-1');
      expect(task.url, 'https://i.pximg.net/synthetic/image.png');
      expect(task.headers, {'Referer': 'https://www.pixiv.net/'});
      expect(task.baseDirectory, native.BaseDirectory.applicationSupport);
      expect(task.directory, 'pixivo_downloads/synthetic/job');
      expect(task.filename, '0-1.part');
      expect(task.group, 'pages');
      expect(task.retries, 0);
      expect(task.allowPause, isTrue);
      expect(task.updates, native.Updates.statusAndProgress);
    },
  );

  for (final uri in [
    'http://i.pximg.net/synthetic.png',
    'https://other.invalid/synthetic.png',
    'https://i.pximg.net:8443/synthetic.png',
    'https://name@i.pximg.net/synthetic.png',
    'https://i.pximg.net/synthetic.png#fragment',
    'asset:///assets/demo/night.webp',
  ]) {
    test('rejects unsupported download source $uri', () async {
      await expectLater(
        transport.start(_request(url: Uri.parse(uri))),
        throwsA(_failure(DownloadFailureKind.invalidFile)),
      );
      expect(client.enqueued, isEmpty);
      expect(client.operations, isEmpty);
    });
  }

  test(
    'rejects foreign account and escaping output paths before native access',
    () async {
      for (final path in [
        'pixivo_downloads/other/job/0-1.part',
        'pixivo_downloads/synthetic/../0-1.part',
        'pixivo_downloads/synthetic/job/../0-1.part',
        'C:/outside/0-1.part',
        'pixivo_downloads/synthetic/job/image.jpg',
      ]) {
        await expectLater(
          transport.start(_request(path: path)),
          throwsA(_failure(DownloadFailureKind.invalidFile)),
        );
      }
      expect(client.operations, isEmpty);
    },
  );

  test(
    'queued native task reports waiting when its WiFi condition is unmet',
    () async {
      client.isWiFi = false;
      await transport.start(_request(wifiOnly: true));
      client.status(
        native.TaskStatusUpdate(
          client.enqueued.single,
          native.TaskStatus.enqueued,
        ),
      );
      await _flush();
      expect(events.single.status, DownloadPageStatus.waitingForNetwork);
      client.status(
        native.TaskStatusUpdate(
          client.enqueued.single,
          native.TaskStatus.running,
        ),
      );
      await _flush();
      expect(events.last.status, DownloadPageStatus.downloading);
    },
  );

  test(
    'progress preserves unknown sizes and converts native speed units',
    () async {
      await transport.start(_request());
      final task = client.enqueued.single;
      client.progress(native.TaskProgressUpdate(task, 0.2));
      await _flush();
      expect(events.single.totalBytes, isNull);
      expect(events.single.speedBytesPerSecond, isNull);
      client.progress(
        native.TaskProgressUpdate(
          task,
          0.5,
          1000,
          1.5,
          const Duration(seconds: 8),
        ),
      );
      await _flush();
      expect(events.last.receivedBytes, 500);
      expect(events.last.totalBytes, 1000);
      expect(events.last.speedBytesPerSecond, 1500000);
      expect(events.last.remainingSeconds, 8);
      client.progress(native.TaskProgressUpdate(task, double.nan, 1000));
      client.progress(native.TaskProgressUpdate(task, -1, 1000));
      await _flush();
      expect(events, hasLength(2));
    },
  );

  test(
    'completion waits for native status and rejects late progress',
    () async {
      await transport.start(_request());
      final task = client.enqueued.single;
      client.progress(native.TaskProgressUpdate(task, 1, 999));
      await _flush();
      expect(events, isEmpty);
      client.status(
        native.TaskStatusUpdate(
          task,
          native.TaskStatus.complete,
          null,
          null,
          {'content-length': '640'},
          200,
          'image/png',
        ),
      );
      client.progress(native.TaskProgressUpdate(task, 0.8, 1000));
      await _flush();
      expect(events.single.status, DownloadPageStatus.completed);
      expect(events.single.receivedBytes, 640);
    },
  );

  test('resumed response size uses full Content-Range size', () async {
    await transport.start(_request());
    client.status(
      native.TaskStatusUpdate(
        client.enqueued.single,
        native.TaskStatus.complete,
        null,
        null,
        {'content-length': '60', 'content-range': 'bytes 40-99/100'},
        206,
        'image/png',
      ),
    );
    await _flush();
    expect(events.single.totalBytes, 100);
    expect(events.single.receivedBytes, 100);
  });

  test('nonimage successful response becomes invalid file', () async {
    await transport.start(_request());
    client.status(
      native.TaskStatusUpdate(
        client.enqueued.single,
        native.TaskStatus.complete,
        null,
        null,
        null,
        200,
        'text/html',
      ),
    );
    await _flush();
    expect(events.single.status, DownloadPageStatus.failed);
    expect(events.single.failure?.kind, DownloadFailureKind.invalidFile);
  });

  test('native exceptions map to safe errors without response text', () async {
    await transport.start(_request());
    final task = client.enqueued.single;
    final cases = <native.TaskException, DownloadFailureKind>{
      native.TaskHttpException('synthetic', 403):
          DownloadFailureKind.permissionDenied,
      native.TaskHttpException('synthetic', 404): DownloadFailureKind.notFound,
      native.TaskHttpException('synthetic', 408): DownloadFailureKind.timeout,
      native.TaskConnectionException('synthetic'): DownloadFailureKind.network,
      native.TaskFileSystemException('synthetic'): DownloadFailureKind.storage,
      native.TaskResumeException('synthetic'): DownloadFailureKind.invalidFile,
    };
    for (final entry in cases.entries) {
      client.status(
        native.TaskStatusUpdate(
          task,
          native.TaskStatus.failed,
          entry.key,
          'synthetic response body',
        ),
      );
      await _flush();
      expect(events.last.failure?.kind, entry.value);
      expect(events.last.failure.toString(), isNot(contains('synthetic')));
    }
  });

  test('pause and resume confirmations follow native acceptance', () async {
    await transport.start(_request());
    final task = client.enqueued.single;
    client.pauseAccepted = false;
    expect(await transport.pause(task.taskId), isFalse);
    client.pauseAccepted = true;
    expect(await transport.pause(task.taskId), isTrue);
    expect(events, isEmpty);
    client.status(native.TaskStatusUpdate(task, native.TaskStatus.paused));
    await _flush();
    expect(events.single.status, DownloadPageStatus.paused);
    client.resumeAccepted = false;
    expect(await transport.resume(task.taskId), isFalse);
    client.resumeAccepted = true;
    expect(await transport.resume(task.taskId), isTrue);
    client.progress(native.TaskProgressUpdate(task, 0.5, 100));
    await _flush();
    expect(events.last.status, DownloadPageStatus.downloading);
  });

  test(
    'recovery combines native active tasks with only requested records',
    () async {
      final running = _nativeTask('running');
      final complete = _nativeTask('complete');
      final paused = _nativeTask('paused');
      final killed = _nativeTask('killed');
      client.active[running.taskId] = running;
      client.records.entries.addAll({
        running.taskId: native.TaskRecord(
          running,
          native.TaskStatus.running,
          0.5,
          200,
        ),
        complete.taskId: native.TaskRecord(
          complete,
          native.TaskStatus.complete,
          1,
          300,
        ),
        paused.taskId: native.TaskRecord(
          paused,
          native.TaskStatus.paused,
          0.4,
          400,
        ),
        killed.taskId: native.TaskRecord(
          killed,
          native.TaskStatus.running,
          0.4,
          500,
        ),
      });
      final result = await transport.recover({
        running.taskId,
        complete.taskId,
        paused.taskId,
        killed.taskId,
        'other-job-0-1',
      });
      expect(
        result.keys,
        unorderedEquals([running.taskId, complete.taskId, paused.taskId]),
      );
      expect(result[running.taskId]?.receivedBytes, 100);
      expect(result[complete.taskId]?.status, DownloadPageStatus.completed);
      expect(result[paused.taskId]?.status, DownloadPageStatus.paused);
      expect(client.records.readIds, isNot(contains('other-job-0-1')));
      expect(await transport.resume(paused.taskId), isTrue);
    },
  );

  test(
    'background callback before recovery remains available to manager',
    () async {
      final task = _nativeTask('early');
      client.onRecover = () => client.status(
        native.TaskStatusUpdate(task, native.TaskStatus.complete),
      );
      await transport.initialize();
      final result = await transport.recover({task.taskId});
      expect(result[task.taskId]?.status, DownloadPageStatus.completed);
    },
  );

  test(
    'foreign callbacks and unknown cancellation cannot reach another scope',
    () async {
      await transport.initialize();
      final task = _nativeTask('foreign').copyWith(taskId: 'other-job-0-1');
      client.status(native.TaskStatusUpdate(task, native.TaskStatus.running));
      await transport.cancel(task.taskId);
      await _flush();
      expect(events, isEmpty);
      expect(client.canceled, isEmpty);
      expect(client.records.readIds, isEmpty);
    },
  );

  test(
    'closing unregisters only its callbacks and rejects late operations',
    () async {
      await transport.start(_request());
      final status = client.status;
      final task = client.enqueued.single;
      await transport.close();
      status(native.TaskStatusUpdate(task, native.TaskStatus.complete));
      await _flush();
      expect(events, isEmpty);
      expect(client.unregistered, 2);
      expect(client.destroyCalls, 0);
      await expectLater(
        transport.start(_request()),
        throwsA(isA<RequestCancelled>()),
      );
    },
  );

  test('forget deletes only owned native metadata', () async {
    final task = _nativeTask('complete');
    client.records.entries[task.taskId] = native.TaskRecord(
      task,
      native.TaskStatus.complete,
      1,
      100,
    );
    final other = _nativeTask('other').copyWith(taskId: 'other-job-0-1');
    client.records.entries[other.taskId] = native.TaskRecord(
      other,
      native.TaskStatus.complete,
      1,
      100,
    );
    await transport.forget({task.taskId, other.taskId});
    expect(client.records.entries.containsKey(task.taskId), isFalse);
    expect(client.records.entries.containsKey(other.taskId), isTrue);
    expect(client.records.deleted, [task.taskId]);
    expect(client.canceled, isEmpty);
  });

  test(
    'cancel accepts absent native work and reports a still active task',
    () async {
      await transport.start(_request());
      client.cancelAccepted = false;
      await expectLater(
        transport.cancel(_request().id),
        throwsA(_failure(DownloadFailureKind.unknown)),
      );
      client.active.clear();
      await transport.cancel(_request().id);
      expect(client.canceled, [_request().id, _request().id]);
    },
  );
}

TransferRequest _request({Uri? url, String? path, bool wifiOnly = false}) =>
    TransferRequest(
      id: 'synthetic-job-0-1',
      url: url ?? Uri.parse('https://i.pximg.net/synthetic/image.png'),
      relativePath: path ?? 'pixivo_downloads/synthetic/job/0-1.part',
      wifiOnly: wifiOnly,
    );

native.DownloadTask _nativeTask(String job) => native.DownloadTask(
  taskId: 'synthetic-$job-0-1',
  url: 'https://i.pximg.net/synthetic/image.png',
  directory: 'pixivo_downloads/synthetic/$job',
  filename: '0-1.part',
  baseDirectory: native.BaseDirectory.applicationSupport,
  group: 'pages',
  allowPause: true,
);

Matcher _failure(DownloadFailureKind kind) =>
    isA<DownloadFailure>().having((failure) => failure.kind, 'kind', kind);
Future<void> _flush() => Future<void>.delayed(Duration.zero);

final class _Downloader implements native.FileDownloader {
  final operations = <String>[];
  final enqueued = <native.DownloadTask>[];
  final active = <String, native.Task>{};
  final records = _Records();
  final canceled = <String>[];
  List<(String, String)> configurationReply = [];
  List<Object?> configuration = [];
  native.RequireWiFi? wifiRequirement;
  bool? rescheduleRunning;
  bool pauseAccepted = true;
  bool resumeAccepted = true;
  bool cancelAccepted = true;
  bool failReady = false;
  int unregistered = 0;
  int destroyCalls = 0;
  void Function()? onRecover;
  late native.TaskStatusCallback status;
  late native.TaskProgressCallback progress;

  @override
  bool isConnected = true;
  @override
  bool isWiFi = true;
  @override
  native.Database get database => records;
  @override
  Future<bool> get ready async {
    operations.add('ready');
    if (failReady) throw StateError('synthetic unavailable native storage');
    return true;
  }

  @override
  native.FileDownloader registerCallbacks({
    String group = native.FileDownloader.defaultGroup,
    native.TaskStatusCallback? taskStatusCallback,
    native.TaskProgressCallback? taskProgressCallback,
    native.TaskNotificationTapCallback? taskNotificationTapCallback,
  }) {
    operations.add('callbacks');
    status = taskStatusCallback!;
    progress = taskProgressCallback!;
    return this;
  }

  @override
  native.FileDownloader unregisterCallbacks({
    String group = native.FileDownloader.defaultGroup,
    Function? callback,
  }) {
    unregistered++;
    return this;
  }

  @override
  Future<native.FileDownloader> trackTasksInGroup(
    String group, {
    bool markDownloadedComplete = true,
  }) async {
    operations.add('track:$group:$markDownloadedComplete');
    return this;
  }

  @override
  Future<void> resumeFromBackground() async {
    operations.add('recover');
    onRecover?.call();
  }

  @override
  Future<List<(String, String)>> configure({
    dynamic globalConfig,
    dynamic androidConfig,
    dynamic iOSConfig,
    dynamic desktopConfig,
  }) async {
    configuration = List<Object?>.from(globalConfig as List);
    return configurationReply;
  }

  @override
  Future<bool> requireWiFi(
    native.RequireWiFi requirement, {
    dynamic rescheduleRunningTasks = true,
    dynamic alsoRestartUploads = false,
  }) async {
    wifiRequirement = requirement;
    rescheduleRunning = rescheduleRunningTasks as bool;
    return true;
  }

  @override
  Future<bool> enqueue(native.Task task) async {
    enqueued.add(task as native.DownloadTask);
    active[task.taskId] = task;
    return true;
  }

  @override
  Future<bool> pause(native.DownloadTask task) async => pauseAccepted;
  @override
  Future<bool> resume(native.DownloadTask task) async => resumeAccepted;
  @override
  Future<bool> cancel(native.Task task) async {
    canceled.add(task.taskId);
    return cancelAccepted;
  }

  @override
  Future<native.Task?> taskForId(String taskId) async => active[taskId];
  @override
  Future<List<native.Task>> allTasks({
    String group = native.FileDownloader.defaultGroup,
    bool includeTasksWaitingToRetry = true,
    bool allGroups = false,
  }) async => active.values.toList();
  @override
  void destroy() {
    destroyCalls++;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

final class _Records implements native.Database {
  final entries = <String, native.TaskRecord>{};
  final readIds = <String>[];
  final deleted = <String>[];
  @override
  Future<native.TaskRecord?> recordForId(String taskId) async {
    readIds.add(taskId);
    return entries[taskId];
  }

  @override
  Future<void> deleteRecordWithId(String taskId) async {
    deleted.add(taskId);
    entries.remove(taskId);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

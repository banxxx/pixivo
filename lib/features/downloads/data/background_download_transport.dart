import 'dart:async';

import 'package:background_downloader/background_downloader.dart' as native;

import '../../../core/network/cancellation_signal.dart';
import '../domain/download_models.dart';

/// Maps the native transfer queue to account-owned application download pages.
final class BackgroundDownloadTransport implements DownloadTransport {
  BackgroundDownloadTransport({
    required this.scope,
    this._downloader,
    Set<String> allowedHosts = const {'i.pximg.net'},
  }) : _allowedHosts = Set.unmodifiable(allowedHosts) {
    if (!RegExp(r'^[a-zA-Z0-9_-]+$').hasMatch(scope)) {
      throw ArgumentError('Download scope must be a directory component.');
    }
  }

  static const _group = 'pages';
  final String scope;
  final Set<String> _allowedHosts;
  final _updates = StreamController<TransferUpdate>.broadcast();
  final _tasks = <String, native.DownloadTask>{};
  final _latest = <String, TransferUpdate>{};
  native.FileDownloader? _downloader;
  Future<void>? _initialization;
  bool _closed = false;
  bool _callbacksRegistered = false;
  bool? _requireWiFi;

  native.FileDownloader get _client =>
      _downloader ??= native.FileDownloader.scoped('pixivo_downloads_$scope');

  @override
  Stream<TransferUpdate> get updates => _updates.stream;

  @override
  Future<void> initialize() {
    final pending = _initialization;
    if (pending != null) return pending;
    final attempt = _initialize();
    _initialization = attempt;
    return attempt.onError((Object error, StackTrace stack) {
      if (identical(_initialization, attempt)) _initialization = null;
      Error.throwWithStackTrace(error, stack);
    });
  }

  Future<void> _initialize() async {
    _checkOpen();
    try {
      _client.registerCallbacks(
        group: _group,
        taskStatusCallback: _onStatus,
        taskProgressCallback: _onProgress,
      );
      _callbacksRegistered = true;
      await _client.ready;
      _checkOpen();
      await _client.trackTasksInGroup(_group, markDownloadedComplete: false);
      _checkOpen();
      await _client.resumeFromBackground();
      _checkOpen();
    } on RequestCancelled {
      rethrow;
    } catch (_) {
      throw const DownloadFailure(DownloadFailureKind.storage);
    }
  }

  @override
  Future<void> configure(DownloadPreferences preferences) async {
    await initialize();
    _checkOpen();
    if (preferences.maxConcurrent < 1 || preferences.maxConcurrent > 4) {
      throw const DownloadFailure(DownloadFailureKind.unsupported);
    }
    try {
      final concurrency = preferences.maxConcurrent;
      final results = await _client.configure(
        globalConfig: [
          (native.Config.holdingQueue, (concurrency, concurrency, concurrency)),
          (native.Config.requestTimeout, const Duration(seconds: 30)),
          (native.Config.skipExistingFiles, false),
        ],
      );
      _checkOpen();
      if (results.any((result) => result.$2.isNotEmpty)) {
        throw const DownloadFailure(DownloadFailureKind.unsupported);
      }
      final applied = await _client.requireWiFi(
        preferences.wifiOnly
            ? native.RequireWiFi.forAllTasks
            : native.RequireWiFi.forNoTasks,
        rescheduleRunningTasks: false,
      );
      _checkOpen();
      if (!applied) throw const DownloadFailure(DownloadFailureKind.unknown);
      _requireWiFi = preferences.wifiOnly;
    } on RequestCancelled {
      rethrow;
    } on DownloadFailure {
      rethrow;
    } catch (_) {
      throw const DownloadFailure(DownloadFailureKind.unknown);
    }
  }

  @override
  Future<bool> start(TransferRequest request) async {
    _validateRequest(request);
    await initialize();
    _checkOpen();
    final components = request.relativePath.split('/');
    final task = native.DownloadTask(
      taskId: request.id,
      url: request.url.toString(),
      filename: components.last,
      directory: components.take(components.length - 1).join('/'),
      baseDirectory: native.BaseDirectory.applicationSupport,
      headers: const {'Referer': 'https://www.pixiv.net/'},
      group: _group,
      updates: native.Updates.statusAndProgress,
      requiresWiFi: request.wifiOnly,
      retries: 0,
      allowPause: true,
    );
    _tasks[request.id] = task;
    _latest.remove(request.id);
    try {
      final accepted = await _client.enqueue(task);
      _checkOpen();
      if (!accepted) _tasks.remove(request.id);
      return accepted;
    } on RequestCancelled {
      rethrow;
    } catch (_) {
      _tasks.remove(request.id);
      throw const DownloadFailure(DownloadFailureKind.network);
    }
  }

  @override
  Future<bool> pause(String transferId) async {
    final task = await _taskForId(transferId);
    if (task == null) return false;
    try {
      final accepted = await _client.pause(task);
      _checkOpen();
      return accepted;
    } on RequestCancelled {
      rethrow;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<bool> resume(String transferId) async {
    final task = await _taskForId(transferId);
    if (task == null) return false;
    try {
      final accepted = await _client.resume(task);
      _checkOpen();
      if (accepted &&
          _latest[transferId]?.status == DownloadPageStatus.paused) {
        _latest.remove(transferId);
      }
      return accepted;
    } on RequestCancelled {
      rethrow;
    } catch (_) {
      // The manager starts a new attempt when native resume data is unavailable.
      return false;
    }
  }

  @override
  Future<void> cancel(String transferId) async {
    final task = await _taskForId(transferId);
    if (task == null) return;
    try {
      final canceled = await _client.cancel(task);
      _checkOpen();
      if (!canceled) {
        final active = await _client.allTasks(group: _group);
        _checkOpen();
        if (active.any((item) => item.taskId == transferId)) {
          throw const DownloadFailure(DownloadFailureKind.unknown);
        }
      }
    } on RequestCancelled {
      rethrow;
    } on DownloadFailure {
      rethrow;
    } catch (_) {
      throw const DownloadFailure(DownloadFailureKind.unknown);
    }
  }

  @override
  Future<void> forget(Set<String> transferIds) async {
    await initialize();
    _checkOpen();
    for (final id in transferIds) {
      final task = await _taskForId(id);
      if (task == null) continue;
      try {
        await _client.database.deleteRecordWithId(id);
        _checkOpen();
        _tasks.remove(id);
        _latest.remove(id);
      } on RequestCancelled {
        rethrow;
      } catch (_) {
        throw const DownloadFailure(DownloadFailureKind.storage);
      }
    }
  }

  Future<native.DownloadTask?> _taskForId(String id) async {
    if (!id.startsWith('$scope-')) return null;
    await initialize();
    _checkOpen();
    final known = _tasks[id];
    if (known != null) return known;
    try {
      final active = await _client.taskForId(id);
      _checkOpen();
      final record = active == null
          ? await _client.database.recordForId(id)
          : null;
      _checkOpen();
      final task = _ownedTask(active ?? record?.task);
      if (task != null) _tasks[id] = task;
      return task;
    } on RequestCancelled {
      rethrow;
    } catch (_) {
      throw const DownloadFailure(DownloadFailureKind.storage);
    }
  }

  @override
  Future<Map<String, TransferUpdate>> recover(Set<String> transferIds) async {
    await initialize();
    _checkOpen();
    try {
      final activeTasks = await _client.allTasks(group: _group);
      _checkOpen();
      final active = <String, native.DownloadTask>{};
      for (final task in activeTasks) {
        final owned = _ownedTask(task);
        if (owned != null) active[owned.taskId] = owned;
      }
      final restored = <String, TransferUpdate>{};
      for (final id in transferIds) {
        if (!id.startsWith('$scope-')) continue;
        final record = await _client.database.recordForId(id);
        _checkOpen();
        final task = active[id] ?? _ownedTask(record?.task) ?? _tasks[id];
        if (task == null) continue;
        _tasks[id] = task;
        final latest = _latest[id];
        if (latest != null) {
          restored[id] = latest;
        } else if (record != null &&
            (active.containsKey(id) ||
                record.status.isFinalState ||
                record.status == native.TaskStatus.paused)) {
          restored[id] = _statusUpdate(
            native.TaskStatusUpdate(task, record.status, record.exception),
            totalBytes: record.expectedFileSize >= 0
                ? record.expectedFileSize
                : null,
            progress: record.progress,
          );
        } else if (active.containsKey(id)) {
          restored[id] = TransferUpdate(
            id: id,
            status: DownloadPageStatus.queued,
          );
        }
      }
      return restored;
    } on RequestCancelled {
      rethrow;
    } catch (_) {
      throw const DownloadFailure(DownloadFailureKind.storage);
    }
  }

  void _onStatus(native.TaskStatusUpdate update) {
    if (_closed) return;
    final task = _ownedTask(update.task);
    if (task == null) return;
    _tasks[task.taskId] = task;
    _emit(_statusUpdate(update));
  }

  TransferUpdate _statusUpdate(
    native.TaskStatusUpdate update, {
    int? totalBytes,
    double? progress,
  }) {
    final previous = _latest[update.task.taskId];
    final headers = update.responseHeaders ?? const <String, String>{};
    final contentLength = int.tryParse(
      update.responseStatusCode == 206
          ? (headers['content-range']?.split('/').last ?? '')
          : (headers['content-length'] ?? ''),
    );
    final total = contentLength != null && contentLength >= 0
        ? contentLength
        : totalBytes ?? previous?.totalBytes;
    var status = switch (update.status) {
      native.TaskStatus.enqueued =>
        !_client.isConnected ||
                ((_requireWiFi ?? update.task.requiresWiFi) && !_client.isWiFi)
            ? DownloadPageStatus.waitingForNetwork
            : DownloadPageStatus.queued,
      native.TaskStatus.waitingToRetry => DownloadPageStatus.queued,
      native.TaskStatus.running => DownloadPageStatus.downloading,
      native.TaskStatus.complete => DownloadPageStatus.completed,
      native.TaskStatus.failed ||
      native.TaskStatus.notFound => DownloadPageStatus.failed,
      native.TaskStatus.canceled => DownloadPageStatus.canceled,
      native.TaskStatus.paused => DownloadPageStatus.paused,
    };
    DownloadFailure? failure;
    if (status == DownloadPageStatus.failed) {
      failure = _mapFailure(
        update.exception,
        update.responseStatusCode,
        notFound: update.status == native.TaskStatus.notFound,
      );
    }
    final mime = update.mimeType?.split(';').first.trim().toLowerCase();
    if (status == DownloadPageStatus.completed &&
        mime != null &&
        mime.isNotEmpty &&
        !mime.startsWith('image/') &&
        mime != 'application/octet-stream') {
      status = DownloadPageStatus.failed;
      failure = const DownloadFailure(DownloadFailureKind.invalidFile);
    }
    final received = status == DownloadPageStatus.completed
        ? total ?? previous?.receivedBytes ?? 0
        : progress != null &&
              progress.isFinite &&
              progress >= 0 &&
              total != null
        ? (progress.clamp(0, 1) * total).round()
        : previous?.receivedBytes ?? 0;
    return TransferUpdate(
      id: update.task.taskId,
      status: status,
      receivedBytes: received,
      totalBytes: total,
      failure: failure,
    );
  }

  void _onProgress(native.TaskProgressUpdate update) {
    if (_closed ||
        _ownedTask(update.task) == null ||
        !update.progress.isFinite ||
        update.progress < 0 ||
        update.progress >= 1) {
      return;
    }
    final previous = _latest[update.task.taskId];
    if (previous != null &&
        const {
          DownloadPageStatus.completed,
          DownloadPageStatus.failed,
          DownloadPageStatus.canceled,
          DownloadPageStatus.paused,
        }.contains(previous.status)) {
      return;
    }
    final total = update.expectedFileSize >= 0
        ? update.expectedFileSize
        : previous?.totalBytes;
    _emit(
      TransferUpdate(
        id: update.task.taskId,
        status: DownloadPageStatus.downloading,
        receivedBytes: total == null
            ? previous?.receivedBytes ?? 0
            : (update.progress * total).round(),
        totalBytes: total,
        speedBytesPerSecond:
            update.networkSpeed.isFinite && update.networkSpeed >= 0
            ? update.networkSpeed * 1000000
            : null,
        remainingSeconds: update.timeRemaining.isNegative
            ? null
            : update.timeRemaining.inSeconds,
      ),
    );
  }

  void _emit(TransferUpdate update) {
    if (_closed) return;
    _latest[update.id] = update;
    _updates.add(update);
  }

  native.DownloadTask? _ownedTask(native.Task? task) {
    if (task is! native.DownloadTask ||
        task.baseDirectory != native.BaseDirectory.applicationSupport ||
        task.httpRequestMethod != 'GET' ||
        task.post != null ||
        task.headers.entries.any(
          (header) =>
              header.key.toLowerCase() != 'referer' ||
              header.value != 'https://www.pixiv.net/',
        ) ||
        !task.taskId.startsWith('$scope-') ||
        !{_group, 'pixivo_downloads_$scope.$_group'}.contains(task.group)) {
      return null;
    }
    try {
      _validateRequest(
        TransferRequest(
          id: task.taskId,
          url: Uri.parse(task.url),
          relativePath: '${task.directory}/${task.filename}',
          wifiOnly: task.requiresWiFi,
        ),
      );
      return task.copyWith(group: _group);
    } catch (_) {
      return null;
    }
  }

  void _validateRequest(TransferRequest request) {
    final uri = request.url;
    final parts = request.relativePath.split('/');
    if (!request.id.startsWith('$scope-') ||
        !RegExp(r'^[a-zA-Z0-9_-]+$').hasMatch(request.id) ||
        uri.scheme != 'https' ||
        !_allowedHosts.contains(uri.host) ||
        uri.port != 443 ||
        uri.userInfo.isNotEmpty ||
        uri.hasFragment ||
        uri.path.isEmpty ||
        parts.length != 4 ||
        parts[0] != 'pixivo_downloads' ||
        parts[1] != scope ||
        !RegExp(r'^[a-zA-Z0-9_-]+$').hasMatch(parts[2]) ||
        !RegExp(r'^\d+-\d+\.part$').hasMatch(parts[3])) {
      throw const DownloadFailure(DownloadFailureKind.invalidFile);
    }
    if (request.id !=
        '$scope-${parts[2]}-${parts[3].replaceFirst('.part', '')}') {
      throw const DownloadFailure(DownloadFailureKind.invalidFile);
    }
  }

  void _checkOpen() {
    if (_closed) throw const RequestCancelled();
  }

  @override
  Future<void> close() async {
    if (_closed) return;
    _closed = true;
    if (_callbacksRegistered) {
      _client.unregisterCallbacks(group: _group, callback: _onStatus);
      _client.unregisterCallbacks(group: _group, callback: _onProgress);
    }
    _tasks.clear();
    _latest.clear();
    await _updates.close();
  }
}

DownloadFailure _mapFailure(
  native.TaskException? error,
  int? status, {
  bool notFound = false,
}) {
  final code =
      status ??
      (error is native.TaskHttpException ? error.httpResponseCode : null);
  if (notFound || code == 404) {
    return const DownloadFailure(DownloadFailureKind.notFound);
  }
  return DownloadFailure(switch (code) {
    401 || 403 => DownloadFailureKind.permissionDenied,
    408 || 504 => DownloadFailureKind.timeout,
    429 || != null && >= 500 => DownloadFailureKind.network,
    _ => switch (error) {
      native.TaskConnectionException() => DownloadFailureKind.network,
      native.TaskFileSystemException() => DownloadFailureKind.storage,
      native.TaskUrlException() => DownloadFailureKind.invalidFile,
      native.TaskResumeException() => DownloadFailureKind.invalidFile,
      _ => DownloadFailureKind.unknown,
    },
  });
}

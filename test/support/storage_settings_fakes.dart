import 'dart:async';

import 'package:pixivo/core/network/cancellation_signal.dart';
import 'package:pixivo/features/downloads/application/download_manager.dart';
import 'package:pixivo/features/downloads/domain/download_models.dart';

/// All storage, transfer and system interfaces remain in memory.
class SyntheticStorageFixture {
  final store = SyntheticDownloadStore();
  final files = SyntheticStorageFiles();
  final transport = SyntheticStorageTransport();
  late final manager = DownloadManager(
    scope: 'synthetic-storage',
    store: store,
    files: files,
    transport: transport,
    mediaActions: _Media(),
  );
}

class SyntheticDownloadStore implements DownloadStore {
  final jobs = <String, DownloadJob>{};
  DownloadPreferences preferences = const DownloadPreferences();
  bool failRead = false, failWrite = false;
  Completer<void>? writeGate;
  int writes = 0;
  @override
  Future<List<DownloadJob>> readJobs(String scope) async =>
      jobs.values.toList();
  @override
  Future<void> saveJob(String scope, DownloadJob job) async =>
      jobs[job.id] = job;
  @override
  Future<void> deleteJob(String scope, String id) async => jobs.remove(id);
  @override
  Future<DownloadPreferences> readPreferences(String scope) async {
    if (failRead) throw const DownloadFailure(DownloadFailureKind.storage);
    return preferences;
  }

  @override
  Future<void> writePreferences(String scope, DownloadPreferences value) async {
    writes++;
    await writeGate?.future;
    if (failWrite) throw const DownloadFailure(DownloadFailureKind.storage);
    preferences = value;
  }
}

class SyntheticStorageTransport implements DownloadTransport {
  final events = StreamController<TransferUpdate>.broadcast();
  final started = <TransferRequest>[];
  DownloadPreferences preferences = const DownloadPreferences();
  @override
  Stream<TransferUpdate> get updates => events.stream;
  @override
  Future<void> initialize() async {}
  @override
  Future<void> configure(DownloadPreferences value) async =>
      preferences = value;
  @override
  Future<bool> start(TransferRequest request) async {
    started.add(request);
    return true;
  }

  @override
  Future<bool> pause(String id) async => true;
  @override
  Future<bool> resume(String id) async => true;
  @override
  Future<void> cancel(String id) async {}
  @override
  Future<void> forget(Set<String> ids) async {}
  @override
  Future<Map<String, TransferUpdate>> recover(Set<String> ids) async => {};
  @override
  Future<void> close() => events.close();
}

class SyntheticStorageFiles implements DownloadFiles {
  int usedBytes = 0;
  int? availableBytes = 1024 * 1024 * 1024;
  bool failUsage = false, failDelete = false;
  final deleted = <String>[];
  @override
  Future<void> prepare(String path) async {}
  @override
  Future<void> copyAsset(
    Uri asset,
    String path, {
    CancellationSignal? cancellation,
  }) async {}
  @override
  Future<DownloadedFile> finish({
    required String partPath,
    required String destinationStem,
    required DownloadFormat format,
    CancellationSignal? cancellation,
  }) async =>
      DownloadedFile(relativePath: '$destinationStem.png', byteCount: 100);
  @override
  Future<DownloadedFile?> inspect(String path) async =>
      DownloadedFile(relativePath: path, byteCount: 100);
  @override
  Future<Uri?> fileUri(String path) async => Uri.file('/synthetic/$path');
  @override
  Future<void> deleteFiles(List<String> paths) async {}
  @override
  Future<void> deleteJob(String directory) async {
    if (failDelete) throw const DownloadFailure(DownloadFailureKind.storage);
    deleted.add(directory);
    usedBytes = 0;
  }

  @override
  Future<DownloadStorageUsage> usage(String directory) async {
    if (failUsage) throw const DownloadFailure(DownloadFailureKind.storage);
    return DownloadStorageUsage(
      usedBytes: usedBytes,
      availableBytes: availableBytes,
    );
  }
}

class _Media implements DownloadMediaActions {
  @override
  Future<void> exportImage(Uri file) async {}
  @override
  Future<DownloadShareOutcome> shareArtwork({
    required String artworkId,
    required String title,
    ShareOrigin? origin,
  }) async => DownloadShareOutcome.unavailable;
}

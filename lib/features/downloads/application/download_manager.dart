import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';

import '../../../core/errors/app_failure.dart';
import '../../../core/network/cancellation_signal.dart';
import '../../artworks/domain/artwork_detail.dart';
import '../../artworks/domain/artwork_page.dart';
import '../../artworks/domain/image_variants.dart';
import '../domain/download_models.dart';

final class DownloadState {
  DownloadState({
    List<DownloadJob> jobs = const [],
    this.preferences = const DownloadPreferences(),
    this.isLoading = false,
    this.isBusy = false,
    this.isReady = false,
    this.usageKnown = false,
    this.error,
    this.usage = const DownloadStorageUsage(),
    this.exportCompleted = 0,
    this.exportTotal = 0,
  }) : jobs = List.unmodifiable(jobs);

  final List<DownloadJob> jobs;
  final DownloadPreferences preferences;
  final bool isLoading;
  final bool isBusy;
  final bool isReady;
  final bool usageKnown;
  final DownloadFailure? error;
  final DownloadStorageUsage usage;
  final int exportCompleted;
  final int exportTotal;
}

/// Coordinates durable download intent, native transfer events and local files.
final class DownloadManager {
  DownloadManager({
    required this.scope,
    required this._store,
    required this._transport,
    required this._files,
    required this._mediaActions,
    DateTime Function()? clock,
    Future<void>? ready,
    this._beforeInitialize,
  }) : _clock = clock ?? DateTime.now,
       _ready = ready ?? Future.value() {
    if (!RegExp(r'^[a-zA-Z0-9_-]+$').hasMatch(scope)) {
      throw ArgumentError('Download scope must be a safe directory component.');
    }
  }

  final String scope;
  final DownloadStore _store;
  final DownloadTransport _transport;
  final DownloadFiles _files;
  final DownloadMediaActions _mediaActions;
  final DateTime Function() _clock;
  final Future<void> _ready;
  final Future<void> Function()? _beforeInitialize;
  final _changes = StreamController<DownloadState>.broadcast();
  final Map<String, DownloadJob> _jobs = {};
  final Map<String, CancellationSignal> _processing = {};
  final Set<Completer<void>> _generatedDone = {};
  final Set<String> _assetCopies = {};
  final List<TransferUpdate> _earlyEvents = [];
  StreamSubscription<TransferUpdate>? _subscription;
  Future<void> _pending = Future.value();
  Future<void> _conversionTail = Future.value();
  Future<void>? _initialization;
  Future<void>? _closing;
  bool _active = true;
  bool _loaded = false;
  bool _initialized = false;
  bool _acceptEvents = false;
  int _busy = 0;
  DownloadPreferences _preferences = const DownloadPreferences();
  DownloadFailure? _error;
  DownloadStorageUsage _usage = const DownloadStorageUsage();
  bool _usageKnown = false;
  int _exportCompleted = 0;
  int _exportTotal = 0;

  String get scopeDirectory => 'pixivo_downloads/$scope';
  bool get isActive => _active;
  Stream<DownloadState> get changes => _changes.stream;

  DownloadState get state {
    final jobs = _jobs.values.toList()
      ..sort((left, right) => right.createdAt.compareTo(left.createdAt));
    return DownloadState(
      jobs: jobs,
      preferences: _preferences,
      isLoading: !_loaded,
      isBusy: _busy > 0,
      isReady: _initialized,
      usageKnown: _usageKnown,
      error: _error,
      usage: _usage,
      exportCompleted: _exportCompleted,
      exportTotal: _exportTotal,
    );
  }

  Future<void> initialize() => _initialization ??= _initialize();

  Future<void> _initialize() async {
    _error = null;
    _acceptEvents = false;
    try {
      await _ready;
      await _beforeInitialize?.call();
      _checkActive();
      _subscription = _transport.updates.listen((update) {
        if (!_active) return;
        if (_acceptEvents) {
          unawaited(_event(update));
        } else {
          _earlyEvents.add(update);
        }
      });
      await _transport.initialize();
      _checkActive();
      _preferences = await _store.readPreferences(scope);
      final restored = await _store.readJobs(scope);
      _checkActive();
      _jobs.addEntries(restored.map((job) => MapEntry(job.id, job)));
      await _transport.configure(_preferences);
      final ids = {
        for (final job in restored)
          for (final page in job.pages)
            if (page.transferId != null &&
                page.status != DownloadPageStatus.completed)
              page.transferId!,
      };
      final recovered = await _transport.recover(ids);
      final interruptedIds = {
        for (final job in restored)
          for (final page in job.pages)
            if (page.isActive && page.transferId != null) page.transferId!,
      };
      _checkActive();
      await _serial(() async {
        for (final original in restored) {
          final pages = <DownloadPage>[];
          var changed = false;
          for (final page in original.pages) {
            var restoredPage = page;
            if (page.status == DownloadPageStatus.completed) {
              final file = page.relativePath == null
                  ? null
                  : await _inspectFile(page.relativePath!);
              if (file == null) {
                restoredPage = page.copyWith(
                  status: DownloadPageStatus.missing,
                  clearFiles: true,
                  failure: const DownloadFailure(DownloadFailureKind.notFound),
                );
              }
            } else if (page.status == DownloadPageStatus.transcoding) {
              // A terminated encoder can restart from its retained source.
              restoredPage = page.copyWith(
                status: original.kind == DownloadKind.animationGif
                    ? DownloadPageStatus.paused
                    : DownloadPageStatus.queued,
              );
            } else if (page.isActive && recovered[page.transferId] == null) {
              restoredPage = page.copyWith(status: DownloadPageStatus.paused);
            }
            changed = changed || !identical(restoredPage, page);
            pages.add(restoredPage);
          }
          if (changed) await _save(original.copyWith(pages: pages));
        }
      });
      for (final update in recovered.values) {
        await _event(update, allowPaused: interruptedIds.contains(update.id));
      }
      _acceptEvents = true;
      final pendingEvents = _earlyEvents.toList();
      _earlyEvents.clear();
      for (final update in pendingEvents) {
        await _event(update, allowPaused: interruptedIds.contains(update.id));
      }
      for (final job in _jobs.values.toList()) {
        for (final page in job.pages) {
          if (page.status == DownloadPageStatus.queued &&
              page.originalRelativePath != null) {
            _scheduleConversion(
              job.id,
              page.index,
              page.transferId,
              page.originalRelativePath!,
            );
          }
        }
      }
      _initialized = true;
      await _updateUsage();
    } on RequestCancelled {
      // The account no longer owns this manager.
    } catch (error) {
      _error = _failure(error);
    } finally {
      _loaded = true;
      _publish();
    }
  }

  Future<T> _serial<T>(Future<T> Function() action) {
    final result = _pending.then((_) async {
      _checkActive();
      return action();
    });
    _pending = result.then<void>((_) {}, onError: (Object _, StackTrace _) {});
    return result;
  }

  Future<T?> _action<T>(Future<T> Function() action) async {
    await initialize();
    if (!_active || !_initialized) return null;
    _busy++;
    _error = null;
    _publish();
    try {
      return await _serial(action);
    } on RequestCancelled {
      return null;
    } catch (error) {
      _error = _failure(error);
      return null;
    } finally {
      _busy--;
      _publish();
    }
  }

  Future<String?> enqueue(
    ArtworkDetail detail, {
    DownloadQuality? quality,
    DownloadFormat format = DownloadFormat.original,
    int fromPage = 0,
    int? toPage,
  }) => _action(() async {
    final selectedQuality = quality ?? _preferences.quality;
    final pagesByIndex = {for (final page in detail.pages) page.index: page};
    if (pagesByIndex.isEmpty && (detail.artwork.pageCount ?? 1) == 1) {
      pagesByIndex[0] = ArtworkPage(index: 0, images: detail.artwork.images);
    }
    final count =
        detail.artwork.pageCount ??
        (pagesByIndex.isEmpty
            ? 1
            : pagesByIndex.keys.reduce((a, b) => a > b ? a : b) + 1);
    final last = toPage ?? count - 1;
    if (fromPage < 0 || last < fromPage || last >= count) {
      throw const DownloadFailure(DownloadFailureKind.invalidFile);
    }
    final selected = <DownloadPage>[];
    for (var index = fromPage; index <= last; index++) {
      final page = pagesByIndex[index];
      final uri = page == null
          ? null
          : imageForDownload(page.images, selectedQuality);
      if (uri == null) {
        throw const DownloadFailure(DownloadFailureKind.notFound);
      }
      selected.add(DownloadPage(index: index, source: uri));
    }
    final id = sha256
        .convert(
          utf8.encode(
            '${detail.artwork.id}:${selectedQuality.name}:${format.name}',
          ),
        )
        .toString();
    final previous = _jobs[id];
    final byIndex = {
      for (final page in previous?.pages ?? <DownloadPage>[]) page.index: page,
    };
    final added = <int>[];
    for (final page in selected) {
      if (!byIndex.containsKey(page.index)) {
        byIndex[page.index] = page;
        added.add(page.index);
      }
    }
    if (added.isEmpty) return id;
    final sortedPages = byIndex.values.toList()
      ..sort((a, b) => a.index.compareTo(b.index));
    final now = _clock().toUtc();
    final job =
        previous?.copyWith(pages: sortedPages, updatedAt: now) ??
        DownloadJob(
          id: id,
          artworkId: detail.artwork.id,
          title: detail.artwork.title,
          artistName: detail.artwork.artist.name,
          thumbnail:
              detail.artwork.images.medium ?? detail.artwork.images.large,
          quality: selectedQuality,
          format: format,
          pages: sortedPages,
          createdAt: now,
          updatedAt: now,
        );
    await _save(job);
    for (final index in added) {
      await _startPage(id, index);
    }
    return id;
  });

  Future<String?> saveOriginal(ArtworkDetail detail, {int currentPage = 0}) =>
      enqueue(
        detail,
        quality: DownloadQuality.original,
        fromPage: currentPage,
        toPage: currentPage,
      );

  /// The persisted task owns cancellation and commits only a validated GIF.
  /// Interrupted local encoding is restarted explicitly from the player.
  Future<String?> generateGif(
    ArtworkDetail detail, {
    required Uri source,
    required CancellationSignal cancellation,
    required Future<Uint8List> Function(
      CancellationSignal,
      void Function(int completed, int total),
    )
    encode,
  }) async {
    await initialize();
    if (!_active || !_initialized || _files is! GeneratedDownloadFiles) {
      return null;
    }
    final id = sha256
        .convert(utf8.encode('${detail.artwork.id}:ugoira-gif-v1'))
        .toString();
    final existing = _jobs[id];
    if (existing?.isCompleted == true &&
        existing!.pages.single.relativePath != null &&
        await _inspectFile(existing.pages.single.relativePath!) != null) {
      cancellation.throwIfCancelled();
      _checkActive();
      return id;
    }
    cancellation.throwIfCancelled();
    _checkActive();
    final operation = '$id:0';
    if (_processing.containsKey(operation)) return null;
    final signal = CancellationSignal();
    final detach = cancellation.onCancel(signal.cancel);
    _processing[operation] = signal;
    final done = Completer<void>();
    _generatedDone.add(done);
    final part = '$scopeDirectory/$id/gif.part';
    final output = '$scopeDirectory/$id/animation.gif';
    var committed = false;
    try {
      await _serial(() async {
        signal.throwIfCancelled();
        final now = _clock().toUtc();
        final previous = _jobs[id];
        await _save(
          DownloadJob(
            id: id,
            artworkId: detail.artwork.id,
            title: detail.artwork.title,
            artistName: detail.artwork.artist.name,
            thumbnail:
                detail.artwork.images.medium ?? detail.artwork.images.large,
            quality: DownloadQuality.large,
            format: DownloadFormat.original,
            kind: DownloadKind.animationGif,
            pages: [
              DownloadPage(
                index: 0,
                source: source,
                status: DownloadPageStatus.transcoding,
              ),
            ],
            createdAt: previous?.createdAt ?? now,
            updatedAt: now,
          ),
        );
      });
      final bytes = await encode(signal, (completed, total) {
        unawaited(
          _serial(() async {
            final job = _jobs[id];
            if (signal.isCancelled || job == null || !job.hasActivePages) {
              return;
            }
            await _savePage(
              id,
              job.pages.single.copyWith(
                receivedBytes: completed,
                totalBytes: total,
              ),
            );
          }).catchError((Object _) {}),
        );
      });
      signal.throwIfCancelled();
      final file = await (_files as GeneratedDownloadFiles).writeGif(
        partPath: part,
        destinationStem: '$scopeDirectory/$id/animation',
        bytes: bytes,
        cancellation: signal,
      );
      await _serial(() async {
        signal.throwIfCancelled();
        final job = _jobs[id];
        if (job == null || !job.hasActivePages) throw const RequestCancelled();
        await _savePage(
          id,
          job.pages.single.copyWith(
            status: DownloadPageStatus.completed,
            relativePath: file.relativePath,
            byteCount: file.byteCount,
            receivedBytes: file.byteCount,
            totalBytes: file.byteCount,
            clearFailure: true,
          ),
        );
        committed = true;
        await _updateUsage();
      });
      return id;
    } catch (error) {
      if (_active) {
        await _serial(() async {
          final job = _jobs[id];
          if (job == null || committed) return;
          await _savePage(
            id,
            job.pages.single.copyWith(
              status: error is RequestCancelled
                  ? DownloadPageStatus.canceled
                  : DownloadPageStatus.failed,
              failure: error is RequestCancelled ? null : _failure(error),
              clearFiles: true,
            ),
          );
        });
      }
      rethrow;
    } finally {
      detach();
      try {
        if (!committed) await _files.deleteFiles([part, output]);
      } finally {
        if (identical(_processing[operation], signal)) {
          _processing.remove(operation);
        }
        _generatedDone.remove(done);
        done.complete();
      }
    }
  }

  Future<void> _startPage(String jobId, int index) async {
    final job = _jobs[jobId]!;
    final page = _page(job, index);
    final attempt = page.attempt + 1;
    final transferId = '$scope-${job.id}-$index-$attempt';
    final part = _partPath(jobId, index, attempt);
    final next = page.copyWith(
      status: DownloadPageStatus.queued,
      attempt: attempt,
      transferId: transferId,
      clearFiles: true,
      resetProgress: true,
      clearFailure: true,
    );
    await _savePage(jobId, next);
    try {
      await _files.prepare(part);
      _checkActive();
      if (page.source.scheme == 'asset') {
        _scheduleAsset(jobId, index, transferId, part, page.source);
      } else {
        final accepted = await _transport.start(
          TransferRequest(
            id: transferId,
            url: page.source,
            relativePath: part,
            wifiOnly: _preferences.wifiOnly,
          ),
        );
        _checkActive();
        if (!accepted) throw const DownloadFailure(DownloadFailureKind.network);
      }
    } catch (error) {
      if (!_active) return;
      await _savePage(
        jobId,
        next.copyWith(
          status: DownloadPageStatus.failed,
          failure: _failure(error),
        ),
      );
    }
  }

  void _scheduleAsset(
    String jobId,
    int index,
    String transferId,
    String part,
    Uri source,
  ) {
    if (!_assetCopies.add(transferId)) return;
    final cancellation = CancellationSignal();
    final operationId = '$jobId:$index';
    _processing[operationId]?.cancel();
    _processing[operationId] = cancellation;
    unawaited(() async {
      try {
        await _files.copyAsset(source, part, cancellation: cancellation);
        cancellation.throwIfCancelled();
        await _event(
          TransferUpdate(id: transferId, status: DownloadPageStatus.completed),
        );
      } on RequestCancelled {
        // The page was paused, canceled, or its account changed.
        await _cleanupCanceledPage(jobId, index, transferId);
      } catch (error) {
        await _event(
          TransferUpdate(
            id: transferId,
            status: DownloadPageStatus.failed,
            failure: _failure(error),
          ),
        );
      } finally {
        _assetCopies.remove(transferId);
        if (identical(_processing[operationId], cancellation)) {
          _processing.remove(operationId);
        }
      }
    }());
  }

  Future<void> _event(TransferUpdate update, {bool allowPaused = false}) async {
    if (!_active) return;
    try {
      await _serial(() async {
        final match = _findTransfer(update.id);
        if (match == null) return;
        final (job, page) = match;
        final recoveringPause =
            allowPaused && page.status == DownloadPageStatus.paused;
        if ((!page.isActive && !recoveringPause) ||
            page.status == DownloadPageStatus.transcoding) {
          return;
        }
        if (page.status == DownloadPageStatus.downloading &&
            (update.status == DownloadPageStatus.queued ||
                update.status == DownloadPageStatus.waitingForNetwork)) {
          return;
        }
        if (update.status == DownloadPageStatus.completed) {
          final part = _partPath(job.id, page.index, page.attempt);
          final next = page.copyWith(
            status: DownloadPageStatus.transcoding,
            originalRelativePath: part,
            receivedBytes: update.receivedBytes,
            totalBytes: update.totalBytes,
          );
          await _savePage(job.id, next);
          _scheduleConversion(job.id, page.index, update.id, part);
        } else {
          final next = page.copyWith(
            status: update.status,
            receivedBytes: update.receivedBytes,
            totalBytes: update.totalBytes,
            speedBytesPerSecond: update.speedBytesPerSecond,
            remainingSeconds: update.remainingSeconds,
            failure: update.failure,
          );
          if (next.status == page.status &&
              next.status == DownloadPageStatus.downloading) {
            // Native task tracking restores progress. Avoid rewriting an entire
            // multipage job for each progress notification.
            _jobs[job.id] = job.copyWith(
              pages: [
                for (final current in job.pages)
                  if (current.index == next.index) next else current,
              ],
            );
            _publish();
          } else {
            await _savePage(job.id, next);
          }
        }
      });
    } on RequestCancelled {
      // Late events belong to the old account.
    } catch (error) {
      _error = _failure(error);
      _publish();
    }
  }

  void _scheduleConversion(
    String jobId,
    int index,
    String? transferId,
    String sourcePath, {
    bool restartMissing = false,
  }) {
    final operationId = '$jobId:$index';
    final cancellation = CancellationSignal();
    _processing[operationId]?.cancel();
    _processing[operationId] = cancellation;
    _conversionTail = _conversionTail.then((_) async {
      try {
        cancellation.throwIfCancelled();
        _checkActive();
        final job = _jobs[jobId];
        if (job == null) return;
        final page = _page(job, index);
        if (page.transferId != transferId || !page.isActive) return;
        final result = await _files.finish(
          partPath: sourcePath,
          destinationStem: '$scopeDirectory/$jobId/$index',
          format: job.format,
          cancellation: cancellation,
        );
        cancellation.throwIfCancelled();
        await _serial(() async {
          final current = _jobs[jobId];
          if (current == null) return;
          final active = _page(current, index);
          if (active.transferId != transferId || !active.isActive) return;
          await _savePage(
            jobId,
            active.copyWith(
              status: DownloadPageStatus.completed,
              relativePath: result.relativePath,
              originalRelativePath: result.originalRelativePath,
              clearOriginal: result.originalRelativePath == null,
              byteCount: result.byteCount,
              receivedBytes: result.byteCount,
              totalBytes: result.byteCount,
              clearFailure: true,
            ),
          );
          await _updateUsage();
        });
      } on RequestCancelled {
        // Cancellation prevents a converted file from being declared complete.
        await _cleanupCanceledPage(jobId, index, transferId);
      } catch (error) {
        if (_active) {
          try {
            await _serial(() async {
              final job = _jobs[jobId];
              if (job == null) return;
              final page = _page(job, index);
              if (page.transferId != transferId || !page.isActive) return;
              final failure = _failure(error);
              if (restartMissing &&
                  (failure.kind == DownloadFailureKind.notFound ||
                      failure.kind == DownloadFailureKind.invalidFile)) {
                await _restartPage(jobId, index);
                return;
              }
              await _savePage(
                jobId,
                page.copyWith(
                  status: DownloadPageStatus.failed,
                  originalRelativePath: sourcePath,
                  failure: failure,
                ),
              );
            });
          } catch (failure) {
            _error = _failure(failure);
            _publish();
          }
        }
      } finally {
        if (identical(_processing[operationId], cancellation)) {
          _processing.remove(operationId);
        }
      }
    });
  }

  Future<void> pause(String jobId) async {
    await _action(() async {
      final job = _jobs[jobId];
      if (job == null) return;
      if (job.kind == DownloadKind.animationGif) return;
      for (final snapshot in job.pages.where((page) => page.isActive)) {
        final page = _page(_jobs[jobId]!, snapshot.index);
        await _savePage(
          jobId,
          page.copyWith(status: DownloadPageStatus.paused),
        );
        _processing['$jobId:${page.index}']?.cancel();
        if (page.transferId != null &&
            !await _transport.pause(page.transferId!)) {
          await _transport.cancel(page.transferId!);
        }
      }
    });
  }

  Future<void> resume(String jobId) async {
    await _action(() async {
      final job = _jobs[jobId];
      if (job == null) return;
      if (job.kind == DownloadKind.animationGif) return;
      for (final snapshot in job.pages.where(
        (page) => page.status == DownloadPageStatus.paused,
      )) {
        final page = _page(_jobs[jobId]!, snapshot.index);
        if (page.originalRelativePath != null) {
          await _savePage(
            jobId,
            page.copyWith(
              status: DownloadPageStatus.transcoding,
              clearFailure: true,
            ),
          );
          _scheduleConversion(
            jobId,
            page.index,
            page.transferId,
            page.originalRelativePath!,
            restartMissing: true,
          );
        } else {
          await _savePage(
            jobId,
            page.copyWith(
              status: DownloadPageStatus.queued,
              clearFailure: true,
            ),
          );
          final resumed =
              page.transferId != null &&
              page.source.scheme != 'asset' &&
              await _transport.resume(page.transferId!);
          if (!resumed) await _restartPage(jobId, page.index);
        }
      }
    });
  }

  Future<void> retry(String jobId) async {
    await _action(() async {
      final job = _jobs[jobId];
      if (job == null) return;
      if (job.kind == DownloadKind.animationGif) return;
      for (final snapshot in job.pages.where((page) => page.isRetryable)) {
        final page = _page(_jobs[jobId]!, snapshot.index);
        if (page.originalRelativePath != null) {
          await _savePage(
            jobId,
            page.copyWith(
              status: DownloadPageStatus.transcoding,
              clearFailure: true,
            ),
          );
          _scheduleConversion(
            jobId,
            page.index,
            page.transferId,
            page.originalRelativePath!,
            restartMissing: true,
          );
        } else {
          await _restartPage(jobId, page.index);
        }
      }
    });
  }

  Future<void> _restartPage(String jobId, int index) async {
    final page = _page(_jobs[jobId]!, index);
    _processing['$jobId:$index']?.cancel();
    if (page.transferId != null) {
      await _transport.cancel(page.transferId!);
      await _transport.forget({page.transferId!});
    }
    await _files.deleteFiles([_partPath(jobId, index, page.attempt)]);
    await _startPage(jobId, index);
  }

  Future<void> cancel(String jobId) async {
    await _action(() async {
      final job = _jobs[jobId];
      if (job == null) return;
      for (final page in job.pages) {
        if (page.status == DownloadPageStatus.completed) continue;
        await _savePage(
          jobId,
          page.copyWith(
            status: DownloadPageStatus.canceled,
            clearFailure: true,
          ),
        );
        _processing['$jobId:${page.index}']?.cancel();
        if (page.transferId != null) await _transport.cancel(page.transferId!);
        await _files.deleteFiles([_partPath(jobId, page.index, page.attempt)]);
      }
      await _updateUsage();
    });
  }

  Future<bool> setPreferences(DownloadPreferences preferences) async =>
      await _action(() async {
        if (preferences.maxConcurrent < 1 || preferences.maxConcurrent > 4) {
          throw const DownloadFailure(DownloadFailureKind.invalidFile);
        }
        await _transport.configure(preferences);
        try {
          await _store.writePreferences(scope, preferences);
        } catch (_) {
          await _transport.configure(_preferences);
          rethrow;
        }
        _preferences = preferences;
        _publish();
        return true;
      }) ??
      false;

  Future<void> refresh() async {
    if (!_initialized) {
      await _subscription?.cancel();
      _initialization = null;
      _loaded = false;
      _publish();
      await initialize();
      return;
    }
    await _action(() async {
      for (final job in _jobs.values.toList()) {
        for (final page in job.pages.where(
          (page) => page.status == DownloadPageStatus.completed,
        )) {
          if (page.relativePath == null ||
              await _inspectFile(page.relativePath!) == null) {
            await _savePage(
              job.id,
              page.copyWith(
                status: DownloadPageStatus.missing,
                clearFiles: true,
                failure: const DownloadFailure(DownloadFailureKind.notFound),
              ),
            );
          }
        }
      }
      await _updateUsage();
    });
  }

  Future<List<LocalDownloadPage>> openJob(String id) async =>
      await _action(() async {
        final job = _jobs[id];
        if (job == null) return <LocalDownloadPage>[];
        final files = <LocalDownloadPage>[];
        for (final page in job.pages) {
          if (page.status != DownloadPageStatus.completed ||
              page.relativePath == null) {
            continue;
          }
          final uri = await _localFileUri(page.relativePath!);
          if (uri == null) {
            await _savePage(
              id,
              page.copyWith(
                status: DownloadPageStatus.missing,
                clearFiles: true,
                failure: const DownloadFailure(DownloadFailureKind.notFound),
              ),
            );
          } else {
            files.add(LocalDownloadPage(index: page.index, uri: uri));
          }
        }
        if (files.isEmpty) {
          throw const DownloadFailure(DownloadFailureKind.notFound);
        }
        return files;
      }) ??
      const [];

  /// Only forget fully missing records. Never call file or platform deletion.
  Future<bool> removeMissingRecord(String id) async =>
      await _action(() async {
        final job = _jobs[id];
        if (job == null ||
            job.pages.isEmpty ||
            job.pages.any(
              (p) =>
                  p.status != DownloadPageStatus.missing ||
                  p.relativePath != null ||
                  p.originalRelativePath != null,
            )) {
          return false;
        }
        await _store.deleteJob(scope, id);
        _checkActive();
        _jobs.remove(id);
        _publish();
        return true;
      }) ??
      false;

  Future<DownloadBatchResult> deleteJobs(Set<String> ids) async =>
      await _action(() async {
        final succeeded = <String>{};
        final failures = <String, DownloadFailure>{};
        for (final id in ids) {
          _checkActive();
          final job = _jobs[id];
          if (job == null) continue;
          try {
            for (final page in job.pages) {
              _processing['$id:${page.index}']?.cancel();
              if (page.transferId != null) {
                await _transport.cancel(page.transferId!);
              }
            }
            // Persist canceled intent before any destructive file operation.
            await _save(
              job.copyWith(
                pages: job.pages
                    .map(
                      (page) =>
                          page.copyWith(status: DownloadPageStatus.canceled),
                    )
                    .toList(),
              ),
            );
            await _files.deleteJob('$scopeDirectory/$id');
            await _store.deleteJob(scope, id);
            _checkActive();
            _jobs.remove(id);
            try {
              await _transport.forget({
                for (final page in job.pages)
                  if (page.transferId != null) page.transferId!,
              });
            } catch (error) {
              _error = _failure(error);
            }
            succeeded.add(id);
          } catch (error) {
            failures[id] = _failure(error);
          }
        }
        await _updateUsage();
        return DownloadBatchResult(succeeded: succeeded, failures: failures);
      }) ??
      DownloadBatchResult();

  Future<DownloadBatchResult> exportJobs(
    Set<String> ids, {
    bool Function()? isCurrent,
  }) async =>
      await _action(() async {
        final succeeded = <String>{};
        final failures = <String, DownloadFailure>{};
        final jobs = ids
            .map((id) => _jobs[id])
            .whereType<DownloadJob>()
            .toList();
        _exportCompleted = 0;
        _exportTotal = jobs.fold(
          0,
          (sum, job) =>
              sum +
              job.pages
                  .where((page) => page.status == DownloadPageStatus.completed)
                  .length,
        );
        _publish();
        try {
          for (final job in jobs) {
            try {
              if (!job.isCompleted) {
                throw const DownloadFailure(DownloadFailureKind.notFound);
              }
              for (final page in job.pages) {
                _checkActive();
                final path = page.relativePath;
                final uri = path == null ? null : await _localFileUri(path);
                if (uri == null) {
                  await _savePage(
                    job.id,
                    page.copyWith(
                      status: DownloadPageStatus.missing,
                      clearFiles: true,
                      failure: const DownloadFailure(
                        DownloadFailureKind.notFound,
                      ),
                    ),
                  );
                  throw const DownloadFailure(DownloadFailureKind.notFound);
                }
                _checkActive();
                if (isCurrent?.call() == false) throw const RequestCancelled();
                await _mediaActions.exportImage(uri);
                _checkActive();
                _exportCompleted++;
                _publish();
              }
              succeeded.add(job.id);
            } catch (error) {
              if (error is RequestCancelled) rethrow;
              failures[job.id] = _failure(error);
            }
          }
        } finally {
          _exportTotal = 0;
          _publish();
        }
        return DownloadBatchResult(succeeded: succeeded, failures: failures);
      }) ??
      DownloadBatchResult();

  Future<DownloadShareOutcome> shareArtwork(
    ArtworkDetail detail, {
    ShareOrigin? origin,
  }) async {
    await initialize();
    if (!_active) return DownloadShareOutcome.unavailable;
    _error = null;
    _publish();
    try {
      final result = await _mediaActions.shareArtwork(
        artworkId: detail.artwork.id,
        title: detail.artwork.title,
        origin: origin,
      );
      _checkActive();
      return result;
    } on RequestCancelled {
      return DownloadShareOutcome.dismissed;
    } catch (error) {
      _error = _failure(error);
      _publish();
      return DownloadShareOutcome.unavailable;
    }
  }

  bool get supportsFileMediaActions =>
      _mediaActions is DownloadFileMediaActions;

  Future<DownloadShareOutcome> shareGeneratedGif(
    String id, {
    ShareOrigin? origin,
    required bool Function() isCurrent,
  }) async {
    await initialize();
    _checkActive();
    if (!isCurrent()) throw const RequestCancelled();
    final media = _mediaActions;
    if (media is! DownloadFileMediaActions) {
      throw const DownloadFailure(DownloadFailureKind.unsupported);
    }
    final job = _jobs[id];
    if (job == null ||
        job.kind != DownloadKind.animationGif ||
        !job.isCompleted ||
        job.pages.length != 1) {
      throw const DownloadFailure(DownloadFailureKind.notFound);
    }
    final path = job.pages.single.relativePath;
    final uri = path == null ? null : await _localFileUri(path);
    _checkActive();
    if (!isCurrent()) throw const RequestCancelled();
    if (uri == null) throw const DownloadFailure(DownloadFailureKind.notFound);
    final result = await (media as DownloadFileMediaActions).shareFile(
      uri,
      origin: origin,
      isCurrent: () => _active && isCurrent(),
    );
    _checkActive();
    if (!isCurrent()) throw const RequestCancelled();
    return result;
  }

  Future<bool> openAlbumSettings() async {
    _checkActive();
    final media = _mediaActions;
    if (media is! DownloadFileMediaActions) return false;
    final result = await (media as DownloadFileMediaActions)
        .openAlbumSettings();
    _checkActive();
    return result;
  }

  void dismissError() {
    _error = null;
    _publish();
  }

  Future<void> _save(DownloadJob job) async {
    _checkActive();
    await _store.saveJob(scope, job);
    _checkActive();
    _jobs[job.id] = job;
    _publish();
  }

  Future<void> _savePage(String jobId, DownloadPage page) {
    final job = _jobs[jobId]!;
    return _save(
      job.copyWith(
        pages: [
          for (final existing in job.pages)
            if (existing.index == page.index) page else existing,
        ],
        updatedAt: _clock().toUtc(),
      ),
    );
  }

  Future<void> _updateUsage() async {
    _usageKnown = false;
    _usage = await _files.usage(scopeDirectory);
    _usageKnown = true;
    _publish();
  }

  Future<DownloadedFile?> _inspectFile(String path) async {
    try {
      return await _files.inspect(path);
    } on DownloadFailure catch (failure) {
      if (failure.kind == DownloadFailureKind.invalidFile ||
          failure.kind == DownloadFailureKind.notFound) {
        return null;
      }
      rethrow;
    }
  }

  Future<void> _cleanupCanceledPage(
    String jobId,
    int index,
    String? transferId,
  ) async {
    if (!_active) return;
    final job = _jobs[jobId];
    if (job == null) return;
    final page = _page(job, index);
    if (page.transferId != transferId ||
        page.status != DownloadPageStatus.canceled) {
      return;
    }
    try {
      await _files.deleteFiles([
        _partPath(jobId, index, page.attempt),
        for (final extension in ['jpg', 'jpeg', 'png', 'webp', 'gif'])
          '$scopeDirectory/$jobId/$index.$extension',
      ]);
      await _updateUsage();
    } catch (error) {
      _error = _failure(error);
      _publish();
    }
  }

  Future<Uri?> _localFileUri(String path) async {
    try {
      return await _files.fileUri(path);
    } on DownloadFailure catch (failure) {
      if (failure.kind == DownloadFailureKind.invalidFile ||
          failure.kind == DownloadFailureKind.notFound) {
        return null;
      }
      rethrow;
    }
  }

  (DownloadJob, DownloadPage)? _findTransfer(String id) {
    for (final job in _jobs.values) {
      for (final page in job.pages) {
        if (page.transferId == id) return (job, page);
      }
    }
    return null;
  }

  DownloadPage _page(DownloadJob job, int index) =>
      job.pages.firstWhere((page) => page.index == index);
  String _partPath(String jobId, int index, int attempt) =>
      '$scopeDirectory/$jobId/$index-$attempt.part';

  void _checkActive() {
    if (!_active) throw const RequestCancelled();
  }

  void _publish() {
    if (_active && !_changes.isClosed) _changes.add(state);
  }

  /// Invalidates old callbacks immediately, then suspends the old account queue.
  void deactivate() {
    _active = false;
    for (final cancellation in _processing.values) {
      cancellation.cancel();
    }
  }

  Future<void> close() {
    final pending = _closing;
    if (pending != null) return pending;
    final attempt = _close();
    _closing = attempt;
    unawaited(
      attempt.then<void>(
        (_) {},
        onError: (Object _, StackTrace _) {
          if (identical(_closing, attempt)) _closing = null;
        },
      ),
    );
    return attempt;
  }

  Future<void> _close() async {
    deactivate();
    await _initialization;
    await _subscription?.cancel();
    await _pending;
    DownloadFailure? failure;
    for (final job in _jobs.values.toList()) {
      final pages = <DownloadPage>[];
      for (final page in job.pages) {
        var suspended = true;
        if (page.transferId != null &&
            page.status != DownloadPageStatus.completed) {
          try {
            await _transport.cancel(page.transferId!);
          } catch (error) {
            failure ??= _failure(error);
            suspended = false;
          }
        }
        pages.add(
          page.isActive && suspended
              ? page.copyWith(status: DownloadPageStatus.paused)
              : page,
        );
      }
      if (job.hasActivePages) {
        try {
          await _store.saveJob(
            scope,
            job.copyWith(pages: pages, updatedAt: _clock().toUtc()),
          );
        } catch (error) {
          failure ??= _failure(error);
        }
      }
    }
    await _conversionTail;
    await Future.wait(_generatedDone.toList().map((entry) => entry.future));
    // Keep the old scoped adapter available so an account-transition retry can
    // confirm cancellation before another account starts native work.
    if (failure != null) throw failure;
    try {
      await _transport.close();
    } catch (error) {
      failure ??= _failure(error);
    } finally {
      await _changes.close();
    }
    if (failure != null) throw failure;
  }
}

Uri? imageForDownload(ImageVariants images, DownloadQuality quality) =>
    switch (quality) {
      DownloadQuality.original => images.original,
      DownloadQuality.large => images.large,
      DownloadQuality.medium => images.medium,
    };

DownloadFailure _failure(Object error) {
  if (error is DownloadFailure) return error;
  if (error is AppFailure) {
    return DownloadFailure(switch (error.kind) {
      AppFailureKind.network => DownloadFailureKind.network,
      AppFailureKind.timeout => DownloadFailureKind.timeout,
      AppFailureKind.permissionDenied => DownloadFailureKind.permissionDenied,
      AppFailureKind.notFound => DownloadFailureKind.notFound,
      AppFailureKind.storage => DownloadFailureKind.storage,
      AppFailureKind.invalidData => DownloadFailureKind.invalidFile,
      _ => DownloadFailureKind.unknown,
    });
  }
  return const DownloadFailure(DownloadFailureKind.storage);
}

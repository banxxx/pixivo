import 'dart:async';
import 'dart:collection';

import 'package:file/file.dart' as file;
import 'package:file/memory.dart';
import 'package:flutter_cache_manager/flutter_cache_manager.dart';

import '../errors/app_failure.dart';
import '../network/cancellation_signal.dart';
import 'pixiv_image_file_service.dart';

// CacheObject has one expiry column. A fixed expired value preserves the
// no-cache requirement across restarts and partial 304 header updates.
final _revalidationExpiry = DateTime.utc(1970);

/// Applies response storage policy before creating any persistent image file.
/// Decoder resizing remains in ResizeImage, so memory-only files never enter
/// ImageCacheManager's derived-file path.
final class PolicyImageCacheManager extends CacheManager {
  PolicyImageCacheManager(
    super.config, {
    required this._fileService,
    required this.onNonReusableResponse,
  });

  final PixivImageFileService _fileService;
  final Future<void> Function(String key) onNonReusableResponse;
  final Map<String, _ImageDownload> _downloads = {};
  final Queue<_ImageDownload> _queue = Queue();
  int _running = 0;
  int _fileSequence = 0;
  bool _closed = false;

  Future<void> get idle =>
      Future.wait(_downloads.values.map((download) => download.done.future));

  /// Measures only files indexed by this cache; it never scans other folders.
  Future<int> diskUsageBytes() async {
    if (_closed) throw const RequestCancelled();
    // CacheStore owns repository initialization. Await it before querying.
    await store.getCacheSize();
    final objects = await config.repo.getAllObjects();
    final paths = <String>{};
    var bytes = 0;
    for (final object in objects) {
      if (_closed) throw const RequestCancelled();
      final path = object.relativePath;
      if (path == '.' ||
          path == '..' ||
          !RegExp(r'^[A-Za-z0-9_.-]+$').hasMatch(path)) {
        throw const FormatException('Invalid cache file name');
      }
      if (!paths.add(path)) continue;
      final target = await store.fileSystem.createFile(path);
      final type = await target.fileSystem.type(
        target.path,
        followLinks: false,
      );
      if (type == file.FileSystemEntityType.notFound) continue;
      if (type != file.FileSystemEntityType.file) {
        throw const FormatException('Invalid cache file type');
      }
      final stat = await target.stat();
      if (stat.type == file.FileSystemEntityType.file) bytes += stat.size;
    }
    if (_closed) throw const RequestCancelled();
    return bytes;
  }

  void stopRequests() {
    _closed = true;
    while (_queue.isNotEmpty) {
      final download = _queue.removeFirst();
      download.fail(const RequestCancelled());
      _finish(download);
    }
  }

  @override
  Stream<FileResponse> getFileStream(
    String url, {
    String? key,
    Map<String, String>? headers,
    bool withProgress = false,
  }) {
    if (_closed) return Stream.error(const RequestCancelled());
    final identity = key ?? url;
    final download = _downloads.putIfAbsent(identity, () {
      final value = _ImageDownload(url, identity, headers ?? const {});
      _queue.add(value);
      scheduleMicrotask(_startQueued);
      return value;
    });
    return Stream.multi((output) {
      final last = download.last;
      if (last != null && (withProgress || last is FileInfo)) output.add(last);
      if (download.failure != null) output.addError(download.failure!);
      if (download.done.isCompleted) {
        output.close();
        return;
      }
      final subscription = download.events.stream.listen(
        (event) {
          if (withProgress || event is FileInfo) output.add(event);
        },
        onError: output.addError,
        onDone: output.close,
      );
      // The owner keeps the shared transfer alive for other images/prefetches.
      output.onCancel = subscription.cancel;
    });
  }

  void _startQueued() {
    while (!_closed &&
        _running < _fileService.concurrentFetches &&
        _queue.isNotEmpty) {
      final download = _queue.removeFirst();
      _running++;
      unawaited(_run(download));
    }
  }

  Future<void> _run(_ImageDownload download) async {
    try {
      await _load(download);
    } catch (error) {
      download.fail(
        error is AppFailure || error is RequestCancelled
            ? error
            : const AppFailure(AppFailureKind.unknown, endpoint: 'image'),
      );
    } finally {
      _running--;
      _finish(download);
      _startQueued();
    }
  }

  void _finish(_ImageDownload download) {
    _downloads.remove(download.key);
    download.done.complete();
    unawaited(download.events.close());
  }

  Future<void> _load(_ImageDownload download) async {
    _ensureOpen();
    final cached = await getFileFromCache(download.key);
    _ensureOpen();
    CacheObject? previous;
    if (cached != null) {
      if (!await cached.file.exists()) {
        // The OS can reclaim a temporary image between metadata lookup and use.
        await removeFile(download.key);
      } else if (cached.validTill.isAfter(DateTime.now())) {
        _ensureOpen();
        download.add(cached);
        return;
      } else {
        previous = await store.retrieveCacheData(download.key);
      }
    }
    await _fileService.load<void>(
      download.url,
      headers: {
        ...download.headers,
        if (previous?.eTag != null) 'If-None-Match': previous!.eTag!,
      },
      consume: (response) => _consumeResponse(download, previous, response),
    );
  }

  Future<void> _consumeResponse(
    _ImageDownload download,
    CacheObject? previous,
    PixivImageResponse response,
  ) async {
    _ensureOpen();
    if (response.cachePolicy == ImageCachePolicy.noStore) {
      await onNonReusableResponse(download.key);
      final memory = MemoryFileSystem();
      final transient = memory.file('/image${response.fileExtension}');
      if (response.statusCode == 304) {
        if (previous == null) {
          throw const AppFailure(AppFailureKind.invalidData, endpoint: 'image');
        }
        final cached = await store.fileSystem.createFile(previous.relativePath);
        await transient.writeAsBytes(await cached.readAsBytes());
      } else {
        await _write(download, response, transient);
      }
      await removeFile(download.key);
      _ensureOpen();
      // The file system belongs solely to this result. It becomes collectible
      // after the stream's consumers have decoded the image.
      download.add(
        FileInfo(
          transient,
          FileSource.Online,
          response.validTill,
          download.url,
          statusCode: response.statusCode,
        ),
      );
      return;
    }
    final requiresValidation =
        response.cachePolicy == ImageCachePolicy.revalidate ||
        (response.statusCode == 304 &&
            !response.hasCacheControl &&
            (previous?.validTill.isAtSameMomentAs(_revalidationExpiry) ??
                false));
    final validTill = requiresValidation
        ? _revalidationExpiry
        : response.statusCode == 304 && !response.hasExplicitLifetime
        ? previous?.validTill ?? response.validTill
        : response.validTill;
    if (!validTill.isAfter(DateTime.now())) {
      await onNonReusableResponse(download.key);
    }
    if (response.statusCode == 304) {
      if (previous == null) {
        throw const AppFailure(AppFailureKind.invalidData, endpoint: 'image');
      }
      final updated = previous.copyWith(
        validTill: validTill,
        eTag: response.eTag ?? previous.eTag,
      );
      await store.putFile(updated);
      final cached = await store.fileSystem.createFile(updated.relativePath);
      _ensureOpen();
      download.add(
        FileInfo(
          cached,
          FileSource.Online,
          validTill,
          download.url,
          statusCode: 304,
        ),
      );
      return;
    }
    final path =
        '${config.cacheKey}-${DateTime.now().microsecondsSinceEpoch}-${_fileSequence++}${response.fileExtension}';
    final target = await store.fileSystem.createFile(path);
    try {
      final length = await _write(download, response, target);
      _ensureOpen();
      await store.putFile(
        CacheObject(
          download.url,
          key: download.key,
          relativePath: path,
          validTill: validTill,
          eTag: response.eTag,
          length: length,
        ),
      );
    } catch (_) {
      if (await target.exists()) await target.delete();
      rethrow;
    }
    if (previous != null && previous.relativePath != path) {
      final old = await store.fileSystem.createFile(previous.relativePath);
      if (await old.exists()) await old.delete();
    }
    _ensureOpen();
    download.add(
      FileInfo(
        target,
        FileSource.Online,
        validTill,
        download.url,
        statusCode: response.statusCode,
      ),
    );
  }

  Future<int> _write(
    _ImageDownload download,
    PixivImageResponse response,
    file.File target,
  ) async {
    var received = 0;
    await response.content
        .map((bytes) {
          _ensureOpen();
          received += bytes.length;
          download.add(
            DownloadProgress(download.url, response.contentLength, received),
          );
          return bytes;
        })
        .pipe(target.openWrite());
    if (response.contentLength != null && response.contentLength != received) {
      throw const AppFailure(AppFailureKind.invalidData, endpoint: 'image');
    }
    return received;
  }

  void _ensureOpen() {
    if (_closed) throw const RequestCancelled();
  }
}

final class _ImageDownload {
  _ImageDownload(this.url, this.key, this.headers);

  final String url;
  final String key;
  final Map<String, String> headers;
  final events = StreamController<FileResponse>.broadcast();
  final done = Completer<void>();
  FileResponse? last;
  Object? failure;

  void add(FileResponse event) {
    last = event;
    events.add(event);
  }

  void fail(Object error) {
    failure = error;
    events.addError(error);
  }
}

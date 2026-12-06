import 'dart:async';
import 'dart:convert';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:crypto/crypto.dart';
import 'package:flutter/painting.dart';
import 'package:flutter_cache_manager/flutter_cache_manager.dart';

import '../network/cancellation_signal.dart';
import 'pixiv_image_file_service.dart';
import 'policy_image_cache_manager.dart';

/// Owns a single disk cache and its decoded images for an account generation.
class ImageCacheService {
  ImageCacheService({
    required String accountScope,
    required int accountEpoch,
    String sourceRevision = 'official-v1',
    PixivImageFileService? fileService,
    CacheInfoRepository? repository,
    FileSystem? fileSystem,
  }) : _namespace = _digest(
         '$accountScope\u0000$accountEpoch\u0000$sourceRevision',
       ),
       _fileService = fileService ?? PixivImageFileService() {
    if ((repository == null) != (fileSystem == null)) {
      throw ArgumentError('Supply both cache metadata and file storage.');
    }
    final name = 'pixivo-images-v1-$_namespace';
    final config = repository == null
        ? Config(name, fileService: _fileService)
        : Config(
            name,
            repo: repository,
            fileSystem: fileSystem!,
            fileService: _fileService,
          );
    _manager = PolicyImageCacheManager(
      config,
      fileService: _fileService,
      onNonReusableResponse: _evictDecoded,
    );
  }

  final String _namespace;
  final PixivImageFileService _fileService;
  late final PolicyImageCacheManager _manager;
  final Map<String, Set<ImageProvider>> _providers = {};
  final Set<String> _prefetching = {};
  bool _closed = false;
  Future<void>? _closing;

  bool get isClosed => _closed;

  Future<int> diskUsageBytes() async {
    _ensureOpen();
    final bytes = await _manager.diskUsageBytes();
    _ensureOpen();
    return bytes;
  }

  String cacheKey(Uri uri) => '$_namespace-${_digest(uri.toString())}';

  ImageProvider imageProvider(Uri uri, {int? decodeWidth}) {
    _ensureOpen();
    _validate(uri);
    final key = cacheKey(uri);
    final source = CachedNetworkImageProvider(
      uri.toString(),
      cacheKey: key,
      cacheManager: _manager,
    );
    final ImageProvider provider = decodeWidth == null
        ? source
        : ResizeImage(source, width: decodeWidth, allowUpscaling: false);
    final providers = _providers.remove(key) ?? <ImageProvider>{};
    providers.add(provider);
    _providers[key] = providers;
    if (providers.length > 4) {
      final oldest = providers.first;
      providers.remove(oldest);
      unawaited(oldest.evict());
    }
    if (_providers.length > 200) {
      final oldest = _providers.remove(_providers.keys.first)!;
      for (final image in oldest) {
        unawaited(image.evict());
      }
    }
    return provider;
  }

  /// At most two nearby resources are prefetched, sharing normal downloads.
  Future<void> prefetch(Uri uri) async {
    if (_closed || _prefetching.length >= 2) return;
    final key = cacheKey(uri);
    if (!_prefetching.add(key)) return;
    try {
      _validate(uri);
      await _manager.getFileStream(uri.toString(), key: key).drain<void>();
    } catch (_) {
      // The visible image owns user-facing retries.
    } finally {
      _prefetching.remove(key);
    }
  }

  Future<void> evict(Uri uri) async {
    _ensureOpen();
    final key = cacheKey(uri);
    await _evictDecoded(key);
    _providers.remove(key);
    await _manager.removeFile(key);
    _ensureOpen();
  }

  Future<void> _evictDecoded(String key) async {
    final providers = _providers[key]?.toList() ?? const <ImageProvider>[];
    for (final provider in providers) {
      await provider.evict();
    }
  }

  /// Stops requests immediately, then waits for cache writes before cleanup.
  Future<void> dispose() {
    if (_closing != null) return _closing!;
    _closed = true;
    _manager.stopRequests();
    _fileService.close();
    return _closing = _dispose();
  }

  Future<void> _dispose() async {
    for (final providers in _providers.values) {
      for (final provider in providers) {
        await provider.evict();
      }
    }
    _providers.clear();
    await _manager.idle;
    await _fileService.idle;
    try {
      await _manager.emptyCache();
    } finally {
      await _manager.dispose();
    }
  }

  void _ensureOpen() {
    if (_closed) throw const RequestCancelled();
  }

  void _validate(Uri uri) {
    _fileService.validateUri(uri);
  }
}

String _digest(String value) => sha256.convert(utf8.encode(value)).toString();

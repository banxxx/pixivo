import 'dart:async';
import 'dart:convert';

import 'package:crypto/crypto.dart';

import '../../../core/errors/app_failure.dart';
import '../../../core/network/cancellation_signal.dart';
import '../../../core/pagination/page_cursor.dart';
import '../../../core/pagination/page_result.dart';
import '../../../core/storage/local_data_store.dart';
import '../../../core/storage/local_storage_service.dart';
import '../domain/artwork.dart';
import '../domain/artwork_detail.dart';
import '../domain/artwork_repository.dart';
import '../domain/bookmark_detail.dart';
import '../domain/bookmark_tag.dart';
import '../domain/bookmark_tags_query.dart';
import '../domain/bookmark_visibility.dart';
import '../domain/feed_query.dart';
import 'artwork_snapshot_codec.dart';
import 'pixiv_artwork_queries.dart';

/// Retains successful first pages and details for bounded offline reading.
final class SnapshotArtworkRepository implements ArtworkRepository {
  SnapshotArtworkRepository({
    required this._source,
    required this._storage,
    DateTime Function()? clock,
    ArtworkSnapshotCodec? codec,
  }) : _clock = clock ?? DateTime.now,
       _codec = codec ?? ArtworkSnapshotCodec();

  static const snapshotLifetime = Duration(days: 7);

  final ArtworkRepository _source;
  final LocalStorageSession _storage;
  final DateTime Function() _clock;
  final ArtworkSnapshotCodec _codec;
  final Map<String, int> _requests = {};
  final Map<String, int> _pendingWrites = {};
  int _nextRequest = 0;

  @override
  Future<PageResult<Artwork>> fetchFeed(
    FeedQuery query, {
    PageCursor? cursor,
    CancellationSignal? cancellation,
  }) async {
    _ensureActive(cancellation);
    if (cursor != null) {
      final page = await _source.fetchFeed(
        query,
        cursor: cursor,
        cancellation: cancellation,
      );
      _ensureActive(cancellation);
      return page;
    }
    final key = _feedKey(query);
    return _load(
      key: key,
      kind: 'feed',
      cancellation: cancellation,
      fetch: () => _source.fetchFeed(query, cancellation: cancellation),
      encode: (page) => _codec.encodeFeed(page.items),
      decode: (snapshot) => PageResult<Artwork>(
        items: _codec.decodeFeed(snapshot.payload),
        snapshotSavedAt: snapshot.savedAt,
      ),
    );
  }

  @override
  Future<ArtworkDetail> getDetail(
    String artworkId, {
    CancellationSignal? cancellation,
  }) => _load(
    key: _detailKey(artworkId),
    kind: 'detail',
    cancellation: cancellation,
    fetch: () => _source.getDetail(artworkId, cancellation: cancellation),
    encode: _codec.encodeDetail,
    decode: (snapshot) {
      final detail = _codec.decodeDetail(
        snapshot.payload,
        snapshotSavedAt: snapshot.savedAt,
      );
      if (detail.artwork.id != artworkId) {
        throw const FormatException('Mismatched artwork snapshot.');
      }
      return detail;
    },
  );

  Future<T> _load<T>({
    required String key,
    required String kind,
    required CancellationSignal? cancellation,
    required Future<T> Function() fetch,
    required String Function(T) encode,
    required T Function(StoredSnapshot) decode,
  }) async {
    _ensureActive(cancellation);
    final request = ++_nextRequest;
    final revision = _storage.snapshotRevision;
    _requests[key] = request;
    try {
      T result;
      try {
        result = await fetch();
      } on AppFailure catch (failure) {
        _ensureActive(cancellation);
        if (_requests[key] == request &&
            revision == _storage.snapshotRevision &&
            (failure.kind == AppFailureKind.notFound ||
                failure.kind == AppFailureKind.permissionDenied)) {
          await _discard(key);
        }
        if (!_canReadAfter(failure) || revision != _storage.snapshotRevision) {
          rethrow;
        }
        final snapshot = await _read(key, kind);
        _ensureActive(cancellation);
        if (snapshot == null || revision != _storage.snapshotRevision) rethrow;
        try {
          return decode(snapshot);
        } on FormatException {
          await _discard(key);
          throw failure;
        }
      }
      _ensureActive(cancellation);
      if (_requests[key] == request && revision == _storage.snapshotRevision) {
        _pendingWrites[key] = request;
        unawaited(
          _persist(
            key: key,
            kind: kind,
            request: request,
            revision: revision,
            cancellation: cancellation,
            encode: () => encode(result),
          ),
        );
      }
      _ensureActive(cancellation);
      return result;
    } finally {
      if (_requests[key] == request) _requests.remove(key);
    }
  }

  Future<void> _persist({
    required String key,
    required String kind,
    required int request,
    required int revision,
    required CancellationSignal? cancellation,
    required String Function() encode,
  }) async {
    try {
      await _storage.writeSnapshot(
        StoredSnapshot(
          key: key,
          kind: kind,
          payload: encode(),
          savedAt: _clock().toUtc(),
        ),
        expectedRevision: revision,
        shouldWrite: () =>
            _pendingWrites[key] == request && cancellation?.isCancelled != true,
      );
    } catch (_) {
      // The storage service reports failures independently of online content.
    } finally {
      if (_pendingWrites[key] == request) _pendingWrites.remove(key);
    }
  }

  Future<StoredSnapshot?> _read(String key, String kind) async {
    try {
      final snapshot = await _storage.readSnapshot(key);
      if (snapshot == null) return null;
      final age = _clock().toUtc().difference(snapshot.savedAt.toUtc());
      if (snapshot.key != key ||
          snapshot.kind != kind ||
          age.isNegative ||
          age >= snapshotLifetime) {
        await _discard(key);
        return null;
      }
      return snapshot;
    } catch (_) {
      return null;
    }
  }

  Future<void> _discard(String key) async {
    try {
      await _storage.deleteSnapshot(key);
    } catch (_) {
      // The network failure remains the actionable result for this request.
    }
  }

  Future<void> _invalidateSnapshots() async {
    try {
      await _storage.clearSnapshots();
    } catch (_) {
      // The session also invalidates snapshots in memory if cleanup fails.
    }
  }

  void _ensureActive(CancellationSignal? cancellation) {
    cancellation?.throwIfCancelled();
    if (!_storage.isActive) throw const RequestCancelled();
  }

  @override
  Future<void> addBookmark(
    String artworkId, {
    required BookmarkVisibility visibility,
    List<String> tags = const [],
    CancellationSignal? cancellation,
  }) async {
    _ensureActive(cancellation);
    await _invalidateSnapshots();
    _ensureActive(cancellation);
    try {
      await _source.addBookmark(
        artworkId,
        visibility: visibility,
        tags: tags,
        cancellation: cancellation,
      );
    } finally {
      if (_storage.isActive) await _invalidateSnapshots();
    }
    _ensureActive(cancellation);
  }

  @override
  Future<void> removeBookmark(
    String artworkId, {
    CancellationSignal? cancellation,
  }) async {
    _ensureActive(cancellation);
    await _invalidateSnapshots();
    _ensureActive(cancellation);
    try {
      await _source.removeBookmark(artworkId, cancellation: cancellation);
    } finally {
      if (_storage.isActive) await _invalidateSnapshots();
    }
    _ensureActive(cancellation);
  }

  @override
  Future<BookmarkDetail> getBookmarkDetail(
    String artworkId, {
    CancellationSignal? cancellation,
  }) async {
    _ensureActive(cancellation);
    final result = await _source.getBookmarkDetail(
      artworkId,
      cancellation: cancellation,
    );
    _ensureActive(cancellation);
    return result;
  }

  @override
  Future<PageResult<BookmarkTag>> fetchBookmarkTags(
    BookmarkTagsQuery query, {
    PageCursor? cursor,
    CancellationSignal? cancellation,
  }) async {
    _ensureActive(cancellation);
    final result = await _source.fetchBookmarkTags(
      query,
      cursor: cursor,
      cancellation: cancellation,
    );
    _ensureActive(cancellation);
    return result;
  }
}

bool _canReadAfter(AppFailure failure) => switch (failure.kind) {
  AppFailureKind.network ||
  AppFailureKind.timeout ||
  AppFailureKind.serviceUnavailable => true,
  _ => false,
};

String _feedKey(FeedQuery query) =>
    'feed:${_digest(jsonEncode([endpointForFeed(query).name, parametersForFeed(query)]))}';

String _detailKey(String id) => 'detail:${_digest(id)}';

String _digest(String value) => sha256.convert(utf8.encode(value)).toString();

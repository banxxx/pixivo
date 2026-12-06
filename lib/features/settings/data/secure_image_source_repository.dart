import 'dart:async';
import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../../../core/images/image_source.dart';
import '../../../core/images/image_request_config.dart';
import '../domain/image_source_repository.dart';
import 'public_image_source_repository.dart';

/// One authoritative secure envelope replaces a two-store transaction.
/// Public v1 is read only for migration when no secure envelope exists. Even
/// an empty directory is stored as a tombstone, so removal cannot resurrect v1.
/// Serialized and revision-checked within one isolate; not a cross-process CAS.
final class SecureImageSourceRepository
    implements ImageSourceRequestRepository {
  SecureImageSourceRepository({
    FlutterSecureStorage? storage,
    ImageSourceConfigurationRepository? legacy,
  }) : _storage =
           storage ??
           const FlutterSecureStorage(
             aOptions: AndroidOptions(
               storageNamespace: 'pixivo.mirrors',
               resetOnError: false,
             ),
             iOptions: IOSOptions(
               accountName: 'com.poso.pixivo.mirrors',
               accessibility: KeychainAccessibility.unlocked_this_device,
             ),
           ),
       _legacy = legacy ?? StoredPublicImageSources();
  static const key = 'pixivo.mirrors.configuration.v1';
  static Future<void> _serial = Future.value();
  final FlutterSecureStorage _storage;
  final ImageSourceConfigurationRepository _legacy;

  Future<_Envelope> _read() async {
    try {
      final raw = await _storage.read(key: key);
      if (raw == null) {
        final config = await _legacy.readConfiguration();
        if (config.sources.any((s) => s.requestId != null)) {
          throw const FormatException();
        }
        return _Envelope(config, const {});
      }
      final data = jsonDecode(raw) as Map<String, dynamic>;
      if (data['version'] != 1) throw const FormatException();
      final config = StoredPublicImageSources.decode(
        jsonEncode(data['directory']),
      );
      final records = data['requests'] as Map<String, dynamic>;
      final requests = <String, ImageRequestConfig>{};
      for (final source in config.sources) {
        if (source.requestId == null) continue;
        final v = records[source.requestId] as Map<String, dynamic>;
        final draft = ImageRequestDraft(
          mode: ImageAuthentication.values.byName(v['mode'] as String),
          boundOrigin: v['origin'] as String,
          bearer: v['bearer'] as String? ?? '',
          username: v['username'] as String? ?? '',
          password: v['password'] as String? ?? '',
          apiName: v['apiName'] as String? ?? '',
          apiValue: v['apiValue'] as String? ?? '',
          location: ImageApiKeyLocation.values.byName(v['location'] as String),
          headers: (v['headers'] as List)
              .map(
                (h) => ImageRequestHeader(
                  h['name'] as String,
                  h['value'] as String,
                ),
              )
              .toList(),
        );
        final request = draft.compile(source.mapping);
        if (!request.protected || requests.containsKey(source.requestId)) {
          throw const FormatException();
        }
        requests[source.requestId!] = request;
      }
      if (requests.length != records.length) throw const FormatException();
      return _Envelope(config, requests, raw: raw);
    } catch (_) {
      throw const ImageSourceWriteException(ImageSourceWriteFailure.storage);
    }
  }

  @override
  Future<ImageSourceConfiguration> readConfiguration() async =>
      (await _read()).config;
  @override
  Future<ImageSourceSelection> read() async =>
      (await readConfiguration()).selection;
  @override
  Future<ImageRequestConfig?> readRequest(ImageSource source) async {
    if (source.requestId == null) return null;
    final envelope = await _read();
    final current = envelope.config.sources
        .where((s) => s.id == source.id)
        .firstOrNull;
    if (current == null ||
        current.requestId != source.requestId ||
        current.revision != source.revision ||
        current.mapping.canonical != source.mapping.canonical) {
      throw const ImageSourceWriteException(ImageSourceWriteFailure.conflict);
    }
    return envelope.requests[source.requestId]!;
  }

  @override
  Future<void> write(ImageSourceSelection selection) async {
    final current = await readConfiguration();
    await commit(
      ImageSourceConfiguration(
        revision: current.revision + 1,
        selection: selection,
        sources: current.sources,
      ),
      expectedRevision: current.revision,
    );
  }

  @override
  Future<void> commit(
    ImageSourceConfiguration next, {
    required int expectedRevision,
  }) => commitWithRequests(next, expectedRevision: expectedRevision);
  @override
  Future<void> commitWithRequests(
    ImageSourceConfiguration next, {
    required int expectedRevision,
    Map<String, ImageRequestConfig> requests = const {},
  }) {
    final done = Completer<void>();
    _serial = _serial.then((_) async {
      try {
        final previous = await _read();
        if (previous.config.revision != expectedRevision ||
            next.revision != expectedRevision + 1) {
          throw const ImageSourceWriteException(
            ImageSourceWriteFailure.conflict,
          );
        }
        final retained = <String, ImageRequestConfig>{};
        for (final source in next.sources) {
          final id = source.requestId;
          if (id == null) continue;
          final config = requests[id] ?? previous.requests[id];
          if (config == null ||
              !config.protected ||
              retained.containsKey(id) ||
              config.draft.issues(source.mapping).isNotEmpty) {
            throw const ImageSourceWriteException(
              ImageSourceWriteFailure.unavailable,
            );
          }
          // A reference identifies immutable request contents.
          if (previous.requests[id] != null &&
              !previous.requests[id]!.sameAs(config)) {
            throw const ImageSourceWriteException(
              ImageSourceWriteFailure.conflict,
            );
          }
          retained[id] = config;
        }
        for (var i = 0; i < next.sources.length; i++) {
          for (final b in next.sources.skip(i + 1)) {
            final a = next.sources[i];
            if (a.mapping.canonical != b.mapping.canonical) continue;
            final ar = retained[a.requestId], br = retained[b.requestId];
            if (ar == null && br == null ||
                ar != null && br != null && ar.sameAs(br)) {
              throw const ImageSourceWriteException(
                ImageSourceWriteFailure.duplicate,
              );
            }
          }
        }
        final raw = jsonEncode({
          'version': 1,
          'directory': jsonDecode(StoredPublicImageSources.encode(next)),
          'requests': {
            for (final e in retained.entries) e.key: _encode(e.value),
          },
        });
        try {
          await _storage.write(key: key, value: raw);
        } catch (_) {
          // A platform may report failure after the replace. Resolve a known
          // committed outcome by reading the exact envelope, without re-writing.
          final String? observed;
          try {
            observed = await _storage.read(key: key);
          } catch (_) {
            throw const ImageSourceWriteException(
              ImageSourceWriteFailure.uncertain,
            );
          }
          if (observed != raw) {
            throw ImageSourceWriteException(
              observed == previous.raw
                  ? ImageSourceWriteFailure.storage
                  : ImageSourceWriteFailure.uncertain,
            );
          }
        }
        done.complete();
      } catch (error) {
        done.completeError(
          error is ImageSourceWriteException
              ? error
              : const ImageSourceWriteException(
                  ImageSourceWriteFailure.storage,
                ),
        );
      }
    });
    return done.future;
  }
}

Map<String, Object?> _encode(ImageRequestConfig config) {
  final d = config.draft;
  return {
    'mode': d.mode.name,
    'origin': d.boundOrigin,
    'location': d.location.name,
    if (d.mode == ImageAuthentication.bearer) 'bearer': d.bearer,
    if (d.mode == ImageAuthentication.basic) ...{
      'username': d.username,
      'password': d.password,
    },
    if (d.mode == ImageAuthentication.apiKey) ...{
      'apiName': d.apiName,
      'apiValue': d.apiValue,
    },
    'headers': [
      for (final h in d.headers) {'name': h.name, 'value': h.value},
    ],
  };
}

final class _Envelope {
  const _Envelope(this.config, this.requests, {this.raw});
  final ImageSourceConfiguration config;
  final Map<String, ImageRequestConfig> requests;
  final String? raw;
  @override
  String toString() => 'MirrorEnvelope(redacted)';
}

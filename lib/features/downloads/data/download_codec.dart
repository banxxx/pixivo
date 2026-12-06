import 'dart:convert';

import '../domain/download_models.dart';

/// Downloads are user-owned records. Unsupported records are preserved on disk.
final class DownloadCodec {
  DownloadCodec({Set<String> allowedImageHosts = const {'i.pximg.net'}})
    : _allowedImageHosts = Set.unmodifiable(allowedImageHosts);

  final Set<String> _allowedImageHosts;

  String encode(DownloadJob job) {
    final payload = jsonEncode({
      'version': 1,
      'id': job.id,
      'artworkId': job.artworkId,
      'title': job.title,
      'artistName': job.artistName,
      'thumbnail': job.thumbnail?.toString(),
      'quality': job.quality.name,
      'format': job.format.name,
      'kind': job.kind.name,
      'createdAt': job.createdAt.toIso8601String(),
      'updatedAt': job.updatedAt.toIso8601String(),
      'pages': [
        for (final page in job.pages)
          {
            'index': page.index,
            'source': page.source.toString(),
            'status': page.status.name,
            'attempt': page.attempt,
            'transferId': page.transferId,
            'relativePath': page.relativePath,
            'originalRelativePath': page.originalRelativePath,
            'receivedBytes': page.receivedBytes,
            'totalBytes': page.totalBytes,
            'byteCount': page.byteCount,
            'failure': page.failure?.kind.name,
          },
      ],
    });
    decode(payload);
    return payload;
  }

  DownloadJob decode(String payload) {
    try {
      final value = _object(jsonDecode(payload));
      if (value['version'] != 1) throw _invalidRecord;
      final id = _identifier(value['id']);
      final artworkId = _identifier(value['artworkId']);
      final createdAt = _date(value['createdAt']);
      final updatedAt = _date(value['updatedAt']);
      if (updatedAt.isBefore(createdAt)) throw _invalidRecord;
      final rawPages = value['pages'];
      if (rawPages is! List || rawPages.isEmpty) throw _invalidRecord;
      final indices = <int>{};
      final pages = <DownloadPage>[];
      for (final rawPage in rawPages) {
        final page = _object(rawPage);
        final index = _number(page['index']);
        if (!indices.add(index)) throw _invalidRecord;
        final path = _path(page['relativePath']);
        final originalPath = _path(page['originalRelativePath']);
        final status = _enum(page['status'], DownloadPageStatus.values);
        if (status == DownloadPageStatus.completed && path == null) {
          throw _invalidRecord;
        }
        pages.add(
          DownloadPage(
            index: index,
            source: _imageUri(page['source']),
            status: status,
            attempt: _number(page['attempt'] ?? 0),
            transferId: page['transferId'] == null
                ? null
                : _identifier(page['transferId']),
            relativePath: path,
            originalRelativePath: originalPath,
            receivedBytes: _number(page['receivedBytes'] ?? 0),
            totalBytes: page['totalBytes'] == null
                ? null
                : _number(page['totalBytes']),
            byteCount: _number(page['byteCount'] ?? 0),
            failure: page['failure'] == null
                ? null
                : DownloadFailure(
                    _enum(page['failure'], DownloadFailureKind.values),
                  ),
          ),
        );
      }
      pages.sort((left, right) => left.index.compareTo(right.index));
      return DownloadJob(
        id: id,
        artworkId: artworkId,
        title: _string(value['title']),
        artistName: _string(value['artistName']),
        thumbnail: value['thumbnail'] == null
            ? null
            : _imageUri(value['thumbnail']),
        quality: _enum(value['quality'], DownloadQuality.values),
        format: _enum(value['format'], DownloadFormat.values),
        kind: value['kind'] == null
            ? DownloadKind.images
            : _enum(value['kind'], DownloadKind.values),
        pages: pages,
        createdAt: createdAt,
        updatedAt: updatedAt,
      );
    } on FormatException {
      throw _invalidRecord;
    } on ArgumentError {
      throw _invalidRecord;
    }
  }

  void validateScope(String scope) => _identifier(scope);

  void validateJobScope(String scope, DownloadJob job) {
    validateScope(scope);
    final prefix = 'pixivo_downloads/$scope/${job.id}/';
    for (final page in job.pages) {
      for (final path in [page.relativePath, page.originalRelativePath]) {
        if (path != null && !path.startsWith(prefix)) throw _invalidRecord;
      }
    }
  }

  void validatePreferences(DownloadPreferences preferences) {
    if (preferences.maxConcurrent < 1 || preferences.maxConcurrent > 4) {
      throw _invalidRecord;
    }
  }

  DownloadQuality decodeQuality(String value) =>
      _enum(value, DownloadQuality.values);

  Uri _imageUri(Object? value) {
    final uri = Uri.tryParse(_string(value));
    if (uri == null || uri.userInfo.isNotEmpty || uri.hasFragment) {
      throw _invalidRecord;
    }
    if (uri.scheme == 'asset' &&
        uri.host.isEmpty &&
        !uri.hasQuery &&
        uri.path.startsWith('/assets/demo/') &&
        !uri.pathSegments.any((part) => part == '.' || part == '..')) {
      return uri;
    }
    if (uri.scheme == 'https' &&
        uri.port == 443 &&
        _allowedImageHosts.contains(uri.host) &&
        uri.path.isNotEmpty) {
      return uri;
    }
    throw _invalidRecord;
  }
}

const _invalidRecord = DownloadFailure(DownloadFailureKind.invalidFile);
final _segment = RegExp(r'^[A-Za-z0-9_-][A-Za-z0-9_.-]*$');

Map<String, dynamic> _object(Object? value) {
  if (value is! Map<String, dynamic>) throw _invalidRecord;
  return value;
}

String _string(Object? value) {
  if (value is! String) throw _invalidRecord;
  return value;
}

String _identifier(Object? value) {
  final text = _string(value);
  if (!_segment.hasMatch(text) || text == '.' || text == '..') {
    throw _invalidRecord;
  }
  return text;
}

String? _path(Object? value) {
  if (value == null) return null;
  final path = _string(value);
  final parts = path.split('/');
  if (parts.length < 4 || parts.first != 'pixivo_downloads') {
    throw _invalidRecord;
  }
  for (final part in parts) {
    _identifier(part);
  }
  return path;
}

int _number(Object? value) {
  if (value is! int || value < 0) throw _invalidRecord;
  return value;
}

DateTime _date(Object? value) {
  final text = _string(value);
  if (!RegExp(r'(Z|[+-]\d{2}:\d{2})$').hasMatch(text)) {
    throw _invalidRecord;
  }
  final result = DateTime.tryParse(text);
  if (result == null) throw _invalidRecord;
  return result.toUtc();
}

T _enum<T extends Enum>(Object? value, List<T> values) {
  final name = _string(value);
  final result = values.where((item) => item.name == name).firstOrNull;
  if (result == null) throw _invalidRecord;
  return result;
}

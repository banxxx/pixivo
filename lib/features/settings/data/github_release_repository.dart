import 'dart:convert';

import 'package:dio/dio.dart';

import '../../../core/network/cancellation_signal.dart';
import '../domain/app_release.dart';

export '../domain/app_release.dart' show ReleaseRepository;

class GithubReleaseRepository implements ReleaseRepository {
  GithubReleaseRepository({HttpClientAdapter? adapter}) {
    _dio = Dio(
      BaseOptions(
        connectTimeout: const Duration(seconds: 15),
        receiveTimeout: const Duration(seconds: 20),
        followRedirects: false,
        maxRedirects: 0,
        validateStatus: (_) => true,
        headers: {
          'Accept': 'application/vnd.github+json',
          'User-Agent': 'Pixivo-release-check',
          'X-GitHub-Api-Version': '2022-11-28',
        },
      ),
    );
    if (adapter != null) _dio.httpClientAdapter = adapter;
  }
  late final Dio _dio;
  void close() => _dio.close(force: true);
  @override
  Future<AppRelease?> latest(CancellationSignal cancellation) async {
    cancellation.throwIfCancelled();
    final token = CancelToken();
    final detach = cancellation.onCancel(() => token.cancel());
    try {
      final response = await _dio.get<ResponseBody>(
        'https://api.github.com/repos/$projectOwner/$projectName/releases/latest',
        options: Options(responseType: ResponseType.stream),
        cancelToken: token,
      );
      if (response.statusCode == 404) {
        await response.data!.stream.listen(null).cancel();
        return null;
      }
      if (response.statusCode != 200) {
        await response.data!.stream.listen(null).cancel();
        throw const FormatException('Release unavailable');
      }
      final bytes = <int>[];
      await for (final chunk in response.data!.stream) {
        cancellation.throwIfCancelled();
        if (bytes.length + chunk.length > 262144) {
          token.cancel();
          throw const FormatException('Release too large');
        }
        bytes.addAll(chunk);
      }
      cancellation.throwIfCancelled();
      return parse(jsonDecode(utf8.decode(bytes)));
    } finally {
      detach();
    }
  }

  static AppRelease parse(Object? raw) {
    if (raw is! Map ||
        raw['draft'] != false ||
        raw['prerelease'] != false ||
        raw['tag_name'] is! String ||
        raw['html_url'] is! String) {
      throw const FormatException('Invalid release');
    }
    final version = ReleaseVersion.parse(raw['tag_name'] as String);
    final url = trustedReleaseUri(raw['html_url'] as String);
    if (version == null ||
        url == null ||
        url.pathSegments.last != raw['tag_name']) {
      throw const FormatException('Invalid release');
    }
    final notes = raw['body'] is String ? raw['body'] as String : '';
    return AppRelease(
      tag: raw['tag_name'] as String,
      version: version,
      url: url,
      notes: notes.length > 6000 ? '${notes.substring(0, 6000)}…' : notes,
      publishedAt: _publishedAt(raw['published_at']),
      androidPackageBytes: _apkBytes(raw['assets']),
    );
  }

  static DateTime? _publishedAt(Object? raw) {
    if (raw is! String ||
        !RegExp(r'^\d{4}-\d{2}-\d{2}T\d{2}:\d{2}:\d{2}Z$').hasMatch(raw)) {
      return null;
    }
    final date = DateTime.tryParse(raw);
    return date != null &&
            date.toIso8601String() == raw.replaceFirst('Z', '.000Z')
        ? date
        : null;
  }

  static int? _apkBytes(Object? raw) {
    if (raw is! List) return null;
    final apks = raw
        .whereType<Map>()
        .where(
          (asset) =>
              asset['state'] == 'uploaded' &&
              asset['name'] is String &&
              (asset['name'] as String).toLowerCase().endsWith('.apk'),
        )
        .toList();
    if (apks.length != 1) return null;
    final size = apks.single['size'];
    return size is int && size > 0 && size <= 9007199254740991 ? size : null;
  }
}

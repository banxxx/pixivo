import 'dart:convert';

import 'image_source.dart';

enum ImageAuthentication { none, bearer, basic, apiKey }

enum ImageApiKeyLocation { header, query }

enum ImageRequestIssue {
  required,
  invalid,
  forbidden,
  duplicate,
  limit,
  binding,
}

final class ImageRequestHeader {
  const ImageRequestHeader(this.name, this.value);
  final String name, value;
  @override
  String toString() => 'ImageRequestHeader(redacted)';
}

/// Route-local, non-restorable input. Never place this object in provider state,
/// diagnostics, public preferences or cache identities.
final class ImageRequestDraft {
  ImageRequestDraft({
    this.mode = ImageAuthentication.none,
    this.bearer = '',
    this.username = '',
    this.password = '',
    this.apiName = '',
    this.apiValue = '',
    this.location = ImageApiKeyLocation.header,
    this.boundOrigin,
    List<ImageRequestHeader> headers = const [],
  }) : headers = List.unmodifiable(headers);
  final ImageAuthentication mode;
  final String bearer, username, password, apiName, apiValue;
  final ImageApiKeyLocation location;
  final String? boundOrigin;
  final List<ImageRequestHeader> headers;
  bool get protected => mode != ImageAuthentication.none || headers.isNotEmpty;
  String? get redactedQuery =>
      mode == ImageAuthentication.apiKey &&
          location == ImageApiKeyLocation.query
      ? '${Uri.encodeQueryComponent(apiName)}=••••'
      : null;
  bool get hasDraft =>
      protected ||
      [bearer, username, password, apiName, apiValue].any((v) => v.isNotEmpty);

  ImageRequestDraft copyWith({
    ImageAuthentication? mode,
    String? bearer,
    String? username,
    String? password,
    String? apiName,
    String? apiValue,
    ImageApiKeyLocation? location,
    String? boundOrigin,
    List<ImageRequestHeader>? headers,
  }) => ImageRequestDraft(
    mode: mode ?? this.mode,
    bearer: bearer ?? this.bearer,
    username: username ?? this.username,
    password: password ?? this.password,
    apiName: apiName ?? this.apiName,
    apiValue: apiValue ?? this.apiValue,
    location: location ?? this.location,
    boundOrigin: boundOrigin ?? this.boundOrigin,
    headers: headers ?? this.headers,
  );

  Map<String, ImageRequestIssue> issues(ImageSourceMapping? mapping) {
    final errors = <String, ImageRequestIssue>{};
    void value(String key, String v, {bool colon = false, bool token = false}) {
      if (v.isEmpty) {
        errors[key] = ImageRequestIssue.required;
      } else if (v.length > 4096 ||
          RegExp(r'[\x00-\x1f\x7f]').hasMatch(v) ||
          colon && v.contains(':') ||
          token && !RegExp(r'^[A-Za-z0-9\-._~+/]+=*$').hasMatch(v)) {
        errors[key] = ImageRequestIssue.invalid;
      }
    }

    if (protected &&
        (mapping?.origin == null || boundOrigin != mapping!.origin!.origin)) {
      errors['binding'] = ImageRequestIssue.binding;
    }
    switch (mode) {
      case ImageAuthentication.none:
        break;
      case ImageAuthentication.bearer:
        value('bearer', bearer, token: true);
      case ImageAuthentication.basic:
        value('username', username, colon: true);
        value('password', password);
      case ImageAuthentication.apiKey:
        value('apiValue', apiValue);
        if (!validImageHeaderName(apiName)) {
          errors['apiName'] = ImageRequestIssue.invalid;
        } else if (location == ImageApiKeyLocation.header &&
            forbiddenImageHeader(apiName)) {
          errors['apiName'] = ImageRequestIssue.forbidden;
        } else if (mapping is TemplateImageMapping &&
            location == ImageApiKeyLocation.query &&
            Uri.parse(
                  mapping.template.replaceAll(RegExp(r'\{[^{}]*\}'), 'sample'),
                ).queryParameters.keys
                .any((k) => k.toLowerCase() == apiName.toLowerCase())) {
          errors['apiName'] = ImageRequestIssue.duplicate;
        }
    }
    if (headers.length > 8) errors['headers'] = ImageRequestIssue.limit;
    final names = <String>{};
    for (var i = 0; i < headers.length; i++) {
      final h = headers[i], lower = headers[i].name.toLowerCase();
      if (!validImageHeaderName(h.name)) {
        errors['header-$i-name'] = ImageRequestIssue.invalid;
      } else if (forbiddenImageHeader(h.name)) {
        errors['header-$i-name'] = ImageRequestIssue.forbidden;
      } else if (!names.add(lower) ||
          mode == ImageAuthentication.apiKey &&
              lower == apiName.toLowerCase()) {
        errors['header-$i-name'] = ImageRequestIssue.duplicate;
      }
      value('header-$i-value', h.value);
    }
    return Map.unmodifiable(errors);
  }

  ImageRequestConfig compile(ImageSourceMapping mapping) {
    if (issues(mapping).isNotEmpty) {
      throw const FormatException('Invalid mirror request configuration');
    }
    return ImageRequestConfig._(
      ImageRequestDraft(
        mode: mode,
        boundOrigin: protected ? mapping.origin!.origin : null,
        bearer: mode == ImageAuthentication.bearer ? bearer : '',
        username: mode == ImageAuthentication.basic ? username : '',
        password: mode == ImageAuthentication.basic ? password : '',
        apiName: mode == ImageAuthentication.apiKey ? apiName : '',
        apiValue: mode == ImageAuthentication.apiKey ? apiValue : '',
        location: mode == ImageAuthentication.apiKey
            ? location
            : ImageApiKeyLocation.header,
        headers: headers,
      ),
    );
  }

  @override
  String toString() => 'ImageRequestDraft(redacted)';
}

bool validImageHeaderName(String name) =>
    name.isNotEmpty &&
    name.length <= 128 &&
    RegExp(r"^[!#$%&'*+\-.^_`|~0-9A-Za-z]+$").hasMatch(name);
bool forbiddenImageHeader(String name) {
  final n = name.toLowerCase();
  return n.startsWith('if-') ||
      n.startsWith('proxy-') ||
      n.startsWith('sec-') ||
      const {
        'authorization',
        'host',
        'cookie',
        'set-cookie',
        'content-length',
        'connection',
        'transfer-encoding',
        'range',
        'cache-control',
        'pragma',
        'expires',
        'etag',
        'last-modified',
        'accept-encoding',
        'keep-alive',
        'upgrade',
        'te',
        'trailer',
      }.contains(n);
}

final class ImageRequestConfig {
  const ImageRequestConfig._(this.draft);
  final ImageRequestDraft draft;
  bool get protected => draft.protected;
  bool sameAs(ImageRequestConfig other) {
    final a = draft, b = other.draft;
    if (a.mode != b.mode ||
        a.boundOrigin != b.boundOrigin ||
        a.bearer != b.bearer ||
        a.username != b.username ||
        a.password != b.password ||
        (a.location == ImageApiKeyLocation.query
            ? a.apiName != b.apiName
            : a.apiName.toLowerCase() != b.apiName.toLowerCase()) ||
        a.apiValue != b.apiValue ||
        a.location != b.location ||
        a.headers.length != b.headers.length) {
      return false;
    }
    final values = {for (final h in a.headers) h.name.toLowerCase(): h.value};
    return b.headers.every((h) => values[h.name.toLowerCase()] == h.value);
  }

  /// Called on EVERY hop, before adding any dedicated header or query value.
  ImagePreparedRequest prepare(
    Uri target,
    Map<String, String> defaults, {
    bool redirect = false,
  }) {
    if (protected &&
        (target.scheme != 'https' ||
            target.origin != draft.boundOrigin ||
            target.userInfo.isNotEmpty ||
            target.hasFragment ||
            target.path.isEmpty)) {
      throw const FormatException('Mirror request origin mismatch');
    }
    final headers = {
      for (final e in defaults.entries) e.key.toLowerCase(): e.value,
    };
    for (final h in draft.headers) {
      headers[h.name.toLowerCase()] = h.value;
    }
    var uri = target;
    switch (draft.mode) {
      case ImageAuthentication.none:
        break;
      case ImageAuthentication.bearer:
        headers['authorization'] = 'Bearer ${draft.bearer}';
      case ImageAuthentication.basic:
        headers['authorization'] =
            'Basic ${base64.encode(utf8.encode('${draft.username}:${draft.password}'))}';
      case ImageAuthentication.apiKey:
        if (draft.location == ImageApiKeyLocation.header) {
          headers[draft.apiName.toLowerCase()] = draft.apiValue;
        } else {
          final matches = target.queryParametersAll.entries
              .where((e) => e.key.toLowerCase() == draft.apiName.toLowerCase())
              .toList();
          if (matches.isNotEmpty) {
            if (!redirect ||
                matches.length != 1 ||
                matches.single.key != draft.apiName ||
                matches.single.value.length != 1 ||
                matches.single.value.single != draft.apiValue) {
              throw const FormatException('Mirror query parameter conflict');
            }
          } else {
            final part =
                '${Uri.encodeQueryComponent(draft.apiName)}=${Uri.encodeQueryComponent(draft.apiValue)}';
            final address = target.toString();
            final base = target.hasQuery
                ? address.substring(0, address.indexOf('?'))
                : address;
            uri = Uri.parse(
              '$base?${target.query.isEmpty ? '' : '${target.query}&'}$part',
            );
          }
        }
    }
    return ImagePreparedRequest(uri, Map.unmodifiable(headers));
  }

  @override
  String toString() => 'ImageRequestConfig(redacted)';
}

final class ImagePreparedRequest {
  const ImagePreparedRequest(this.uri, this.headers);
  final Uri uri;
  final Map<String, String> headers;
  @override
  String toString() => 'ImagePreparedRequest(redacted)';
}

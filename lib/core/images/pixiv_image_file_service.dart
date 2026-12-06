import 'dart:async';
import 'dart:io' show HttpDate, HttpException, SocketException;

import 'package:dio/dio.dart';
import 'package:flutter_cache_manager/flutter_cache_manager.dart';

import '../errors/app_failure.dart';
import '../network/cancellation_signal.dart';
import 'image_source.dart';
import 'image_request_config.dart';

final class ImageTransferBudgetExceeded implements Exception {
  const ImageTransferBudgetExceeded();
  @override
  String toString() => 'ImageTransferBudgetExceeded';
}

/// Dedicated CDN transport owned by one image-cache scope.
final class PixivImageFileService extends FileService {
  PixivImageFileService({
    HttpClientAdapter? adapter,
    Set<String> allowedHosts = const {'i.pximg.net'},
    Map<String, String> headers = const {'Referer': 'https://www.pixiv.net/'},
    this.routePlan,
    this.onRouteResult,
    this.resolveRequest,
  }) : _allowedHosts = Set.unmodifiable(allowedHosts),
       _headers = Map.unmodifiable(headers) {
    for (final entry in headers.entries) {
      if (!const {'referer', 'user-agent'}.contains(entry.key.toLowerCase()) ||
          RegExp(r'[\r\n]').hasMatch(entry.value)) {
        throw ArgumentError('Unsupported image transport header.');
      }
    }
    concurrentFetches = 4;
    _dio = Dio(
      BaseOptions(
        connectTimeout: const Duration(seconds: 15),
        sendTimeout: const Duration(seconds: 15),
        receiveTimeout: const Duration(seconds: 30),
        followRedirects: false,
        maxRedirects: 0,
        responseType: ResponseType.stream,
        validateStatus: (_) => true,
      ),
    );
    if (adapter != null) _dio.httpClientAdapter = adapter;
  }

  final Set<String> _allowedHosts;
  final Map<String, String> _headers;
  final ImageRoutePlan? routePlan;
  final void Function(ImageRouteResult result)? onRouteResult;
  final Future<ImageRequestConfig?> Function(ImageSource source)?
  resolveRequest;

  Future<ImageRequestConfig?> _request(ImageSource source) async {
    if (source.requestId == null) return null;
    try {
      final value = await resolveRequest?.call(source);
      _ensureOpen();
      if (value == null ||
          !value.protected ||
          value.draft.issues(source.mapping).isNotEmpty) {
        throw const AppFailure(AppFailureKind.storage, endpoint: 'image');
      }
      return value;
    } catch (_) {
      _ensureOpen();
      throw const AppFailure(AppFailureKind.storage, endpoint: 'image');
    }
  }

  final Set<_ImageTransfer> _transfers = {};
  late final Dio _dio;
  bool _closed = false;

  /// Completes once all requests currently owned by this service have ended.
  Future<void> get idle async {
    while (_transfers.isNotEmpty) {
      await Future.wait(_transfers.map((transfer) => transfer.done.future));
    }
  }

  void validateUri(Uri uri) => _validateUri(uri);

  /// A candidate owns the entire response consumption. A failed partial file
  /// is removed by the consumer before the next candidate is attempted.
  Future<T> load<T>(
    String url, {
    Map<String, String>? headers,
    int? maxBytes,
    required Future<T> Function(PixivImageResponse response) consume,
  }) async {
    _ensureOpen();
    final original = Uri.tryParse(url);
    _validateUri(original);
    final plan = routePlan;
    if (plan == null) {
      final response = await _getDirect(
        url,
        headers: headers,
        maxBytes: maxBytes,
      );
      try {
        return await consume(response);
      } finally {
        await response.cancel();
      }
    }
    final image = RegisteredImageUri(original!, _allowedHosts);
    final candidates = plan.candidates(image);
    final attempted = <String>[];
    final failures = <String, AppFailureKind>{};
    Object failure = const AppFailure(
      AppFailureKind.serviceUnavailable,
      endpoint: 'image',
    );
    for (final source in candidates) {
      _ensureOpen();
      attempted.add(source.id);
      try {
        final target = source.mapping.map(image);
        final request = await _request(source);
        final response = await _getDirect(
          target.toString(),
          // A validator from a cached fallback must never validate another source.
          headers: candidates.length == 1 ? headers : const {},
          maxBytes: maxBytes,
          request: request,
          origins: source.kind == ImageSourceKind.official
              ? null
              : {
                  target.origin,
                  ...source.redirectOrigins.map((o) => o.toString()),
                },
        );
        try {
          if (response.statusCode == 304 &&
              (candidates.length != 1 ||
                  !(headers?.keys.any(
                        (k) => k.toLowerCase() == 'if-none-match',
                      ) ??
                      false))) {
            throw const AppFailure(
              AppFailureKind.invalidData,
              endpoint: 'image',
            );
          }
          final result = await consume(response);
          _ensureOpen();
          onRouteResult?.call(
            ImageRouteResult(
              attempted: attempted,
              actualId: source.id,
              failures: failures,
            ),
          );
          return result;
        } finally {
          await response.cancel();
        }
      } catch (error) {
        failure = _safeError(error);
        if (failure is AppFailure) failures[source.id] = failure.kind;
        if (failure is RequestCancelled ||
            failure is ImageTransferBudgetExceeded) {
          throw failure;
        }
        if (failure is AppFailure &&
            (failure.endpoint == 'image-content' ||
                source.kind == ImageSourceKind.official &&
                    const {
                      AppFailureKind.authenticationRequired,
                      AppFailureKind.permissionDenied,
                      AppFailureKind.notFound,
                    }.contains(failure.kind) ||
                failure.kind == AppFailureKind.storage ||
                failure.kind == AppFailureKind.unknown)) {
          throw failure;
        }
      }
    }
    _ensureOpen();
    onRouteResult?.call(
      ImageRouteResult(attempted: attempted, failed: true, failures: failures),
    );
    throw failure;
  }

  @override
  Future<PixivImageResponse> get(
    String url, {
    Map<String, String>? headers,
    int? maxBytes,
  }) async {
    // Streaming callers own their retries. Cache callers use load() so a body
    // failure can restart cleanly without mixing bytes from two candidates.
    if (routePlan != null) {
      final original = Uri.tryParse(url);
      _validateUri(original);
      final candidates = routePlan!.candidates(
        RegisteredImageUri(original!, _allowedHosts),
      );
      if (candidates.isEmpty) {
        throw const AppFailure(
          AppFailureKind.serviceUnavailable,
          endpoint: 'image',
        );
      }
      final source = candidates.first;
      final target = source.mapping.map(
        RegisteredImageUri(original, _allowedHosts),
      );
      return _getDirect(
        target.toString(),
        maxBytes: maxBytes,
        request: await _request(source),
        origins: source.kind == ImageSourceKind.official
            ? null
            : {
                target.origin,
                ...source.redirectOrigins.map((o) => o.toString()),
              },
      );
    }
    return _getDirect(url, headers: headers, maxBytes: maxBytes);
  }

  Future<PixivImageResponse> _getDirect(
    String url, {
    Map<String, String>? headers,
    int? maxBytes,
    Set<String>? origins,
    ImageRequestConfig? request,
  }) async {
    _ensureOpen();
    var destination = Uri.tryParse(url);
    void validate(Uri? uri) {
      if (origins == null) {
        _validateUri(uri);
        return;
      }
      if (uri == null ||
          uri.scheme != 'https' ||
          !origins.contains(uri.origin) ||
          uri.userInfo.isNotEmpty ||
          uri.hasFragment ||
          uri.path.isEmpty) {
        throw const AppFailure(AppFailureKind.invalidData, endpoint: 'image');
      }
    }

    validate(destination);
    final requestHeaders = <String, String>{..._headers};
    for (final entry in (headers ?? const <String, String>{}).entries) {
      if (entry.key.toLowerCase() != 'if-none-match' ||
          RegExp(r'[\r\n]').hasMatch(entry.value)) {
        throw const AppFailure(AppFailureKind.invalidData, endpoint: 'image');
      }
      requestHeaders['If-None-Match'] = entry.value;
    }

    final transfer = _ImageTransfer();
    _transfers.add(transfer);
    try {
      for (var redirects = 0; ; redirects++) {
        _ensureOpen();
        validate(destination);
        final prepared = request?.prepare(
          destination!,
          requestHeaders,
          redirect: redirects > 0,
        );
        if (prepared != null) destination = prepared.uri;
        transfer.token = CancelToken();
        final response = await _dio.getUri<ResponseBody>(
          destination!,
          options: Options(headers: prepared?.headers ?? requestHeaders),
          cancelToken: transfer.token,
        );
        _ensureOpen();
        final body = response.data;
        if (body == null) {
          throw const AppFailure(AppFailureKind.invalidData, endpoint: 'image');
        }
        final status = response.statusCode ?? 0;
        if (const {301, 302, 303, 307, 308}.contains(status)) {
          final locations = response.headers['location'];
          await _discard(body, transfer.token);
          if (redirects >= 2 ||
              locations == null ||
              locations.length != 1 ||
              locations.single.trim().isEmpty) {
            throw const AppFailure(
              AppFailureKind.invalidData,
              endpoint: 'image',
            );
          }
          destination = destination.resolve(locations.single);
          continue;
        }
        if (status != 200 && status != 202 && status != 304) {
          await _discard(body, transfer.token);
          throw AppFailure(_statusKind(status), endpoint: 'image');
        }

        final metadata = _ImageResponseMetadata(response.headers, destination);
        if (origins != null &&
            status != 304 &&
            !(response.headers.value('content-type') ?? '')
                .toLowerCase()
                .startsWith('image/')) {
          await _discard(body, transfer.token);
          throw const AppFailure(AppFailureKind.invalidData, endpoint: 'image');
        }
        if (maxBytes != null && (metadata.contentLength ?? 0) > maxBytes) {
          transfer.token.cancel();
          await body.stream.listen((_) {}).cancel();
          throw const ImageTransferBudgetExceeded();
        }
        if (status == 304) {
          await _discard(body, transfer.token);
          _finish(transfer);
          return PixivImageResponse._(
            content: const Stream.empty(),
            statusCode: status,
            metadata: metadata,
            cancel: () async {},
          );
        }
        return PixivImageResponse._(
          content: _trackBody(body, transfer, maxBytes: maxBytes),
          statusCode: status,
          metadata: metadata,
          cancel: () => _cancelTransfer(transfer),
        );
      }
    } catch (error) {
      transfer.token.cancel();
      _finish(transfer);
      throw _safeError(error);
    }
  }

  Stream<List<int>> _trackBody(
    ResponseBody body,
    _ImageTransfer transfer, {
    int? maxBytes,
  }) {
    late StreamSubscription<List<int>> subscription;
    final output = StreamController<List<int>>();
    var ended = false;
    var received = 0;

    void finish([Object? error]) {
      if (ended) return;
      ended = true;
      if (error != null) output.addError(_safeError(error));
      unawaited(output.close());
      _finish(transfer);
    }

    subscription = body.stream.listen(
      (bytes) {
        if (_closed || transfer.token.isCancelled) {
          unawaited(subscription.cancel());
          finish(const RequestCancelled());
        } else if (!ended &&
            maxBytes != null &&
            received + bytes.length > maxBytes) {
          transfer.token.cancel();
          unawaited(subscription.cancel());
          finish(const ImageTransferBudgetExceeded());
        } else if (!ended) {
          received += bytes.length;
          output.add(bytes);
        }
      },
      onError: (Object error) => finish(error),
      onDone: finish,
      cancelOnError: true,
    );
    transfer.cancelBody = () async {
      await subscription.cancel();
      finish(const RequestCancelled());
    };
    output
      ..onPause = subscription.pause
      ..onResume = subscription.resume
      ..onCancel = () async {
        transfer.token.cancel();
        await subscription.cancel();
        finish();
      };
    return output.stream;
  }

  Future<void> _cancelTransfer(_ImageTransfer transfer) async {
    if (transfer.done.isCompleted) return;
    transfer.token.cancel();
    await transfer.cancelBody?.call();
    _finish(transfer);
  }

  Future<void> _discard(ResponseBody body, CancelToken token) async {
    token.cancel();
    try {
      await body.stream.listen((_) {}).cancel();
    } catch (_) {
      // Redirect and error response bodies are deliberately discarded.
    }
  }

  void _finish(_ImageTransfer transfer) {
    _transfers.remove(transfer);
    if (!transfer.done.isCompleted) transfer.done.complete();
  }

  void _validateUri(Uri? uri) {
    if (uri == null ||
        uri.scheme != 'https' ||
        !_allowedHosts.contains(uri.host) ||
        uri.port != 443 ||
        uri.userInfo.isNotEmpty ||
        uri.hasFragment ||
        uri.path.isEmpty) {
      throw const AppFailure(AppFailureKind.invalidData, endpoint: 'image');
    }
  }

  void _ensureOpen() {
    if (_closed) throw const RequestCancelled();
  }

  Object _safeError(Object error) {
    if (_closed ||
        error is RequestCancelled ||
        (error is DioException && error.type == DioExceptionType.cancel)) {
      return const RequestCancelled();
    }
    if (error is AppFailure || error is ImageTransferBudgetExceeded) {
      return error;
    }
    final kind = switch (error) {
      FormatException() => AppFailureKind.invalidData,
      SocketException() || HttpException() => AppFailureKind.network,
      DioException(:final type) => switch (type) {
        DioExceptionType.connectionTimeout ||
        DioExceptionType.sendTimeout ||
        DioExceptionType.receiveTimeout => AppFailureKind.timeout,
        DioExceptionType.connectionError => AppFailureKind.network,
        DioExceptionType.transformTimeout => AppFailureKind.invalidData,
        DioExceptionType.unknown
            when error.error is SocketException ||
                error.error is HttpException =>
          AppFailureKind.network,
        _ => AppFailureKind.unknown,
      },
      _ => AppFailureKind.unknown,
    };
    return AppFailure(kind, endpoint: 'image');
  }

  /// Stops this scope's network work. Cache writers are drained by its owner.
  void close() {
    if (_closed) return;
    _closed = true;
    for (final transfer in _transfers.toList()) {
      unawaited(_cancelTransfer(transfer));
    }
    _dio.close(force: true);
  }
}

AppFailureKind _statusKind(int status) => switch (status) {
  401 => AppFailureKind.authenticationRequired,
  403 => AppFailureKind.permissionDenied,
  404 => AppFailureKind.notFound,
  408 => AppFailureKind.timeout,
  429 => AppFailureKind.rateLimited,
  >= 500 && <= 599 => AppFailureKind.serviceUnavailable,
  _ => AppFailureKind.invalidData,
};

final class _ImageTransfer {
  CancelToken token = CancelToken();
  final Completer<void> done = Completer<void>();
  Future<void> Function()? cancelBody;
}

enum ImageCachePolicy { store, revalidate, noStore }

final class PixivImageResponse implements FileServiceResponse {
  PixivImageResponse._({
    required this.content,
    required this.statusCode,
    required _ImageResponseMetadata metadata,
    required this._cancel,
  }) : contentLength = metadata.contentLength,
       eTag = metadata.eTag,
       validTill = metadata.validTill,
       fileExtension = metadata.fileExtension,
       cachePolicy = metadata.cachePolicy,
       hasCacheControl = metadata.hasCacheControl,
       hasExplicitLifetime = metadata.hasExplicitLifetime;

  final ImageCachePolicy cachePolicy;
  final bool hasCacheControl;
  final bool hasExplicitLifetime;
  final Future<void> Function() _cancel;

  /// Releases an unread or partially consumed response without draining it.
  Future<void> cancel() => _cancel();

  @override
  final Stream<List<int>> content;
  @override
  final int statusCode;
  @override
  final int? contentLength;
  @override
  final String? eTag;
  @override
  final DateTime validTill;
  @override
  final String fileExtension;
}

final class _ImageResponseMetadata {
  _ImageResponseMetadata(this.headers, this.uri);

  final Headers headers;
  final Uri uri;

  String? _single(String name) {
    final values = headers[name];
    return values?.length == 1 ? values!.single : null;
  }

  int? get contentLength {
    final parsed = int.tryParse(_single('content-length') ?? '');
    return parsed != null && parsed >= 0 ? parsed : null;
  }

  String? get eTag => _single('etag');

  List<String> get _controls => (headers['cache-control'] ?? const <String>[])
      .join(',')
      .toLowerCase()
      .split(',')
      .map((value) => value.trim())
      .toList();

  ImageCachePolicy get cachePolicy {
    final controls = _controls;
    if (controls.contains('no-store')) return ImageCachePolicy.noStore;
    if (controls.any(
      (value) => value == 'no-cache' || value.startsWith('no-cache='),
    )) {
      return ImageCachePolicy.revalidate;
    }
    return ImageCachePolicy.store;
  }

  bool get hasExplicitLifetime =>
      cachePolicy != ImageCachePolicy.store ||
      _controls.any((value) => value.startsWith('max-age=')) ||
      headers['expires'] != null;

  bool get hasCacheControl => headers['cache-control'] != null;

  DateTime get validTill {
    final now = DateTime.now().toUtc();
    final controls = _controls;
    if (cachePolicy != ImageCachePolicy.store) {
      return now;
    }
    for (final control in controls) {
      if (!control.startsWith('max-age=')) continue;
      final seconds = int.tryParse(control.substring(8).replaceAll('"', ''));
      if (seconds == null || seconds < 0) return now;
      final age = int.tryParse(_single('age') ?? '') ?? 0;
      final remaining = (seconds - age).clamp(0, 31536000);
      return now.add(Duration(seconds: remaining));
    }
    final expires = _single('expires');
    if (headers['expires'] != null) {
      if (expires == null) return now;
      try {
        return HttpDate.parse(expires);
      } on HttpException {
        return now;
      }
    }
    return now.add(const Duration(days: 7));
  }

  String get fileExtension {
    final type = _single('content-type')?.split(';').first.trim().toLowerCase();
    const extensions = {
      'image/jpeg': '.jpg',
      'image/png': '.png',
      'image/webp': '.webp',
      'image/gif': '.gif',
      'image/avif': '.avif',
      'image/bmp': '.bmp',
    };
    final fromType = extensions[type];
    if (fromType != null) return fromType;
    final path = uri.path.toLowerCase();
    for (final extension in {...extensions.values, '.jpeg'}) {
      if (path.endsWith(extension)) return extension;
    }
    return '.file';
  }
}

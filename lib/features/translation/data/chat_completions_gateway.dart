import 'dart:async';
import 'dart:convert';

import 'package:dio/dio.dart';

import '../../../core/network/cancellation_signal.dart';
import '../domain/translation_configuration.dart';

typedef TranslationHttp = Future<Object?> Function(
  Uri uri,
  String method,
  Map<String, String> headers,
  Map<String, Object?>? body,
  CancellationSignal cancellation,
);

final class ChatCompletionsGateway implements TranslationGateway {
  ChatCompletionsGateway(this.send);
  final TranslationHttp send;
  static const maxResponseBytes = 256 * 1024;
  Future<Object?> _request(
    TranslationVendor v,
    String? key,
    String path,
    CancellationSignal cancellation, {
    Map<String, Object?>? body,
  }) async {
    if (!v.supported) {
      throw const TranslationException(TranslationFailure.unsupported);
    }
    if (!v.valid ||
        (v.requiresKey &&
            (key == null ||
                key.isEmpty ||
                RegExp(r'[\x00-\x20\x7f]').hasMatch(key)))) {
      throw const TranslationException(TranslationFailure.invalid);
    }
    cancellation.throwIfCancelled();
    final base = v.baseUrl.replaceFirst(RegExp(r'/+$'), '');
    try {
      final response = await send(
        Uri.parse('$base/$path'),
        body == null ? 'GET' : 'POST',
        {
          'Accept': 'application/json',
          'Content-Type': 'application/json',
          if (v.requiresKey) 'Authorization': 'Bearer $key',
        },
        body,
        cancellation,
      );
      cancellation.throwIfCancelled();
      return response;
    } on TranslationException {
      rethrow;
    } on RequestCancelled {
      rethrow;
    } catch (_) {
      throw const TranslationException(TranslationFailure.network);
    }
  }

  @override
  Future<List<TranslationModel>> discover(
    TranslationVendor v,
    String? key,
    CancellationSignal cancellation,
  ) async {
    final response = await _request(v, key, 'models', cancellation);
    try {
      final data = (response as Map)['data'] as List;
      if (data.length > 1000) throw const FormatException();
      final models = <String, TranslationModel>{};
      for (final item in data) {
        final id = (item as Map)['id'];
        if (id is! String ||
            !TranslationModel.validId(id) ||
            (key != null && key.isNotEmpty && id.contains(key))) {
          throw const FormatException();
        }
        models[id] = TranslationModel(id);
      }
      return List.unmodifiable(models.values);
    } catch (_) {
      throw const TranslationException(TranslationFailure.malformed);
    }
  }

  @override
  Future<TranslationTestReply> test(
    TranslationVendor v,
    String? key,
    CancellationSignal cancellation,
  ) async {
    if (!v.modelValid) {
      throw const TranslationException(TranslationFailure.invalid);
    }
    final clock = Stopwatch()..start();
    final response = await _request(
      v,
      key,
      'chat/completions',
      cancellation,
      body: {
        'model': v.selectedModel,
        'stream': false,
        'messages': [
          {
            'role': 'system',
            'content': 'Translate the following English text to Simplified Chinese. Return only the translation.',
          },
          {'role': 'user', 'content': translationTestInput},
        ],
      },
    );
    clock.stop();
    try {
      final choices = (response as Map)['choices'] as List;
      if (choices.isEmpty) {
        throw const TranslationException(TranslationFailure.emptyReply);
      }
      final message = (choices.first as Map)['message'] as Map;
      final text = message['content'];
      if (message['refusal'] != null ||
          text == null ||
          (text is String && text.trim().isEmpty)) {
        throw const TranslationException(TranslationFailure.emptyReply);
      }
      if (text is! String || text.length > 4096) throw const FormatException();
      // Never render a service echo of the submitted credential.
      if (key != null && key.isNotEmpty && text.contains(key)) {
        throw const FormatException();
      }
      return TranslationTestReply(text.trim(), clock.elapsed);
    } on TranslationException {
      rethrow;
    } catch (_) {
      throw const TranslationException(TranslationFailure.malformed);
    }
  }
}

/// Dedicated client: no Pixiv session headers, interceptors, redirects or retries.
final class TranslationDioTransport {
  TranslationDioTransport({Dio? dio}) : _dio = dio ?? Dio();
  final Dio _dio;
  void close() => _dio.close(force: true);
  Future<Object?> send(
    Uri uri,
    String method,
    Map<String, String> headers,
    Map<String, Object?>? body,
    CancellationSignal cancellation,
  ) async {
    final token = CancelToken();
    final detach = cancellation.onCancel(token.cancel);
    try {
      final response = await _dio.requestUri<ResponseBody>(
        uri,
        data: body,
        options: Options(
          method: method,
          headers: headers,
          followRedirects: false,
          responseType: ResponseType.stream,
          validateStatus: (_) => true,
          sendTimeout: const Duration(seconds: 20),
          receiveTimeout: const Duration(seconds: 20),
        ),
        cancelToken: token,
      );
      final status = response.statusCode ?? 0;
      if (status < 200 || status >= 300) {
        await response.data?.stream.listen((_) {}).cancel();
        throw TranslationException(switch (status) {
          401 => TranslationFailure.authentication,
          403 => TranslationFailure.permission,
          404 => TranslationFailure.modelMissing,
          429 => TranslationFailure.rateLimited,
          _ => TranslationFailure.network,
        });
      }
      final bytes = <int>[];
      final stream = response.data?.stream;
      if (stream == null) {
        throw const TranslationException(TranslationFailure.emptyReply);
      }
      await for (final chunk in stream) {
        cancellation.throwIfCancelled();
        if (bytes.length + chunk.length >
            ChatCompletionsGateway.maxResponseBytes) {
          token.cancel();
          throw const TranslationException(TranslationFailure.malformed);
        }
        bytes.addAll(chunk);
      }
      return jsonDecode(utf8.decode(bytes));
    } on TranslationException {
      rethrow;
    } on RequestCancelled {
      rethrow;
    } on DioException catch (e) {
      if (CancelToken.isCancel(e)) throw const RequestCancelled();
      throw TranslationException(switch (e.type) {
        DioExceptionType.connectionTimeout ||
        DioExceptionType.sendTimeout ||
        DioExceptionType.receiveTimeout => TranslationFailure.timeout,
        _ => TranslationFailure.network,
      });
    } on FormatException {
      throw const TranslationException(TranslationFailure.malformed);
    } finally {
      detach();
    }
  }
}

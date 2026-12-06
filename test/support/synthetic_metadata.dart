import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:pixivo/core/network/api_session.dart';
import 'package:pixivo/core/network/pixiv_api_client.dart';

/// No sockets, platform sessions, or persistent files are used by this harness.
final class SyntheticMetadata implements ApiSessionSource, HttpClientAdapter {
  SyntheticMetadata() {
    client = PixivApiClient(
      sessions: this,
      adapter: this,
      baseUri: Uri.https('api.example.invalid'),
      wait: (_, _) async {},
    );
  }
  @override
  ApiSession? current = ApiSession(
    accountScope: 'synthetic-viewer',
    accountEpoch: 1,
    accessToken: 'synthetic-only',
  );
  late final PixivApiClient client;
  final requests = <SyntheticMetadataRequest>[];
  FutureOr<ResponseBody> Function(SyntheticMetadataRequest) respond = (_) =>
      syntheticJson({});

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    final body = requestStream == null
        ? ''
        : await utf8.decoder.bind(requestStream).join();
    final request = SyntheticMetadataRequest(options, body);
    requests.add(request);
    return respond(request);
  }

  @override
  void close({bool force = false}) {}
}

final class SyntheticMetadataRequest {
  const SyntheticMetadataRequest(this.options, this.body);
  final RequestOptions options;
  final String body;
  Uri get uri => options.uri;
  Map<String, String> get form => Uri.splitQueryString(body);
}

ResponseBody syntheticJson(Object? value, {int status = 200}) =>
    ResponseBody.fromString(
      jsonEncode(value),
      status,
      headers: {
        Headers.contentTypeHeader: ['application/json'],
      },
    );

import 'dart:io' show HandshakeException;

import 'package:dio/dio.dart';

import '../../../core/errors/app_failure.dart';
import '../../../core/network/bounded_read.dart';
import '../../../core/network/cancellation_signal.dart';
import '../../../core/network/pixiv_connection.dart';
import '../../../core/network/pixiv_hosts.dart';
import '../domain/service_probe.dart';

/// Checks only the origin. Never attach the app's session, follow a redirect,
/// exchange a grant, or download an image to test connectivity.
final class PixivServiceConnectionProbe implements ServiceProbe {
  PixivServiceConnectionProbe(
    PixivConnection connection, {
    HttpClientAdapter Function()? adapterFactory,
  }) : mode = connection.mode,
       _adapterFactory = adapterFactory ?? connection.createAdapter;

  static const timeout = Duration(seconds: 5);
  final HttpClientAdapter Function() _adapterFactory;

  @override
  final PixivConnectionMode mode;

  @override
  Future<ServiceProbeResult> check(
    PixivService service,
    CancellationSignal cancellation,
  ) async {
    if (cancellation.isCancelled || mode == PixivConnectionMode.invalidProxy) {
      return const ServiceProbeResult(ServiceProbeStatus.incomplete);
    }
    final host = switch (service) {
      PixivService.oauth => PixivHosts.oauth,
      PixivService.api => PixivHosts.api,
      PixivService.images => PixivHosts.artwork,
    };
    final dio = Dio(
      BaseOptions(
        connectTimeout: timeout,
        sendTimeout: timeout,
        receiveTimeout: timeout,
        followRedirects: false,
        maxRedirects: 0,
        responseType: ResponseType.stream,
        validateStatus: (_) => true,
      ),
    );
    final token = CancelToken();
    final watch = Stopwatch()..start();
    try {
      dio.httpClientAdapter = _adapterFactory();
      final status = await boundedRead<int?>(
        (signal) async {
          final detach = signal.onCancel(token.cancel);
          try {
            final response = await dio.headUri<ResponseBody>(
              Uri.https(host, '/'),
              cancelToken: token,
            );
            await response.data?.stream.listen(null).cancel();
            return response.statusCode;
          } finally {
            detach();
          }
        },
        cancellation: cancellation,
        timeout: timeout,
      );
      return ServiceProbeResult(
        switch (status) {
          null => ServiceProbeStatus.incomplete,
          407 => ServiceProbeStatus.proxyAuthentication,
          >= 500 => ServiceProbeStatus.serverUnavailable,
          _ => ServiceProbeStatus.responded,
        },
        httpStatus: status,
        elapsed: watch.elapsed,
      );
    } catch (error) {
      if (cancellation.isCancelled || error is RequestCancelled) {
        return const ServiceProbeResult(ServiceProbeStatus.incomplete);
      }
      final type = error is DioException ? error.type : null;
      final cause = error is DioException ? error.error : error;
      return ServiceProbeResult(switch (type) {
        DioExceptionType.cancel => ServiceProbeStatus.incomplete,
        DioExceptionType.connectionTimeout ||
        DioExceptionType.sendTimeout ||
        DioExceptionType.receiveTimeout => ServiceProbeStatus.timeout,
        DioExceptionType.badCertificate =>
          ServiceProbeStatus.certificateFailure,
        _ when cause is HandshakeException =>
          ServiceProbeStatus.certificateFailure,
        _ when error is AppFailure && error.kind == AppFailureKind.timeout =>
          ServiceProbeStatus.timeout,
        _ => ServiceProbeStatus.networkFailure,
      });
    } finally {
      watch.stop();
      token.cancel();
      dio.close(force: true);
    }
  }
}

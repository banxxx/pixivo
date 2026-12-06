import 'dart:async';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:dio/dio.dart';

import '../domain/image_source_probe.dart';

/// A separate stateless client: never shares API interceptors, cookies or caches.
/// Registered probes must be direct image URLs; redirects are not followed.
final class PublicImageProbeTransport implements ImageProbeTransport {
  PublicImageProbeTransport({Dio Function()? clientFactory})
    : _clientFactory = clientFactory ?? Dio.new;
  final Dio Function() _clientFactory;

  @override
  Future<ImageProbeResult> probe(
    BuiltInImageProbe source,
    ImageProbeCancellation cancellation,
  ) async {
    if (cancellation.isCancelled) {
      return const ImageProbeResult(ImageProbeStatus.incomplete);
    }
    final client = _clientFactory();
    client.httpClientAdapter = _BoundedProbeAdapter(client.httpClientAdapter);
    final token = CancelToken();
    final stopwatch = Stopwatch()..start();
    var finished = false;
    final cancelled = cancellation.whenCancelled.then<ImageProbeResult>((_) {
      if (!finished) token.cancel();
      return const ImageProbeResult(ImageProbeStatus.incomplete);
    });
    try {
      return await Future.any([
        _load(client, source.uri, token).then(
          (_) => ImageProbeResult(
            ImageProbeStatus.available,
            elapsed: stopwatch.elapsed,
          ),
        ),
        cancelled,
      ]).timeout(
        ImageProbeTransport.timeout,
        onTimeout: () {
          token.cancel();
          return const ImageProbeResult(ImageProbeStatus.timeout);
        },
      );
    } on _ProbeIncomplete {
      return const ImageProbeResult(ImageProbeStatus.incomplete);
    } on DioException catch (error) {
      if (error.error is _ProbeIncomplete) {
        return const ImageProbeResult(ImageProbeStatus.incomplete);
      }
      return ImageProbeResult(
        cancellation.isCancelled
            ? ImageProbeStatus.incomplete
            : switch (error.type) {
                DioExceptionType.connectionTimeout ||
                DioExceptionType.receiveTimeout ||
                DioExceptionType.sendTimeout => ImageProbeStatus.timeout,
                _ => ImageProbeStatus.failed,
              },
      );
    } catch (_) {
      return ImageProbeResult(
        cancellation.isCancelled
            ? ImageProbeStatus.incomplete
            : ImageProbeStatus.failed,
      );
    } finally {
      finished = true;
      token.cancel();
      client.close(force: true);
      stopwatch.stop();
    }
  }

  Future<void> _load(Dio client, Uri uri, CancelToken token) async {
    final response = await client.getUri<ResponseBody>(
      uri,
      cancelToken: token,
      options: Options(
        responseType: ResponseType.stream,
        followRedirects: false,
        maxRedirects: 0,
        receiveDataWhenStatusError: false,
        validateStatus: (status) => status == 200,
        sendTimeout: ImageProbeTransport.timeout,
        receiveTimeout: ImageProbeTransport.timeout,
        headers: const {'Referer': 'https://www.pixiv.net/'},
      ),
    );
    final body = response.data;
    if (body == null) throw const _ProbeIncomplete();
    final iterator = StreamIterator(body.stream);
    final bytes = BytesBuilder(copy: false);
    try {
      final length = int.tryParse(
        response.headers.value('content-length') ?? '',
      );
      if (length != null && length > ImageProbeTransport.maximumBytes) {
        throw const _ProbeIncomplete();
      }
      while (await iterator.moveNext()) {
        if (token.isCancelled ||
            bytes.length + iterator.current.length >
                ImageProbeTransport.maximumBytes) {
          throw const _ProbeIncomplete();
        }
        bytes.add(iterator.current);
      }
    } finally {
      await iterator.cancel();
    }
    if (token.isCancelled || bytes.isEmpty) throw const _ProbeIncomplete();
    final buffer = await ui.ImmutableBuffer.fromUint8List(bytes.takeBytes());
    ui.ImageDescriptor? descriptor;
    ui.Codec? codec;
    try {
      descriptor = await ui.ImageDescriptor.encoded(buffer);
      if (descriptor.width <= 0 ||
          descriptor.height <= 0 ||
          descriptor.width > 4096 ||
          descriptor.height > 4096 ||
          descriptor.width * descriptor.height > 4 * 1024 * 1024 ||
          token.isCancelled) {
        throw const _ProbeIncomplete();
      }
      codec = await descriptor.instantiateCodec(
        targetWidth: descriptor.width > 64 ? 64 : descriptor.width,
      );
      final frame = await codec.getNextFrame();
      frame.image.dispose();
      if (token.isCancelled) throw const _ProbeIncomplete();
    } finally {
      codec?.dispose();
      descriptor?.dispose();
      buffer.dispose();
    }
  }
}

final class _ProbeIncomplete implements Exception {
  const _ProbeIncomplete();
}

/// Enforce the limit on the adapter's raw stream, before Dio's stream handler
/// can eagerly buffer it. Close rather than drain oversized/error responses.
final class _BoundedProbeAdapter implements HttpClientAdapter {
  _BoundedProbeAdapter(this.inner);
  final HttpClientAdapter inner;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    final response = await inner.fetch(options, requestStream, cancelFuture);
    final iterator = StreamIterator(response.stream);
    var finished = false;
    unawaited(
      cancelFuture?.then((_) async {
        if (!finished) await iterator.cancel();
      }),
    );
    try {
      if (options.cancelToken?.isCancelled == true) {
        throw const _ProbeIncomplete();
      }
      if (response.statusCode != 200) {
        return ResponseBody.fromBytes(const [], response.statusCode);
      }
      final lengths = response.headers.entries
          .where((e) => e.key.toLowerCase() == 'content-length')
          .expand((e) => e.value);
      if (lengths.length > 1 ||
          lengths.isNotEmpty &&
              (int.tryParse(lengths.single) ?? -1) >
                  ImageProbeTransport.maximumBytes) {
        throw const _ProbeIncomplete();
      }
      final bytes = BytesBuilder(copy: false);
      while (await iterator.moveNext()) {
        if (options.cancelToken?.isCancelled == true ||
            bytes.length + iterator.current.length >
                ImageProbeTransport.maximumBytes) {
          throw const _ProbeIncomplete();
        }
        bytes.add(iterator.current);
      }
      return ResponseBody.fromBytes(bytes.takeBytes(), 200);
    } finally {
      finished = true;
      await iterator.cancel();
    }
  }

  @override
  void close({bool force = false}) => inner.close(force: force);
}

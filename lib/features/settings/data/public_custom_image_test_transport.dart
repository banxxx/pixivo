import 'dart:async';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:dio/dio.dart';

import '../../../core/errors/app_failure.dart';
import '../../../core/images/image_source.dart';
import '../../../core/images/image_request_config.dart';
import '../../../core/images/pixiv_image_file_service.dart';
import '../domain/image_source_editor.dart';
import '../domain/image_source_probe.dart';

/// Independent public client. It never borrows an API client or user image.
final class PublicCustomImageTestTransport implements CustomImageTestTransport {
  PublicCustomImageTestTransport({HttpClientAdapter Function()? adapterFactory})
    : _adapterFactory = adapterFactory ?? HttpClientAdapter.new;
  final HttpClientAdapter Function() _adapterFactory;
  @override
  Future<CustomImageTestResult> test(
    ImageSource source,
    CustomImageFixtures fixtures,
    ImageProbeCancellation cancellation, {
    ImageRequestConfig? request,
  }) async {
    if (cancellation.isCancelled) {
      return const CustomImageTestResult(CustomImageTestStatus.cancelled);
    }
    if (!fixtures.covers(source.imageHosts)) {
      return const CustomImageTestResult(CustomImageTestStatus.unconfigured);
    }
    final adapter = _BoundedCustomAdapter(
      _adapterFactory(),
      source,
      request?.protected ?? false,
    );
    final service = PixivImageFileService(
      adapter: adapter,
      allowedHosts: source.imageHosts,
      resolveRequest: (_) async => request,
      routePlan: ImageRoutePlan(
        ImageSourceRegistry(revision: 'draft', sources: [source]),
        ImageSourceSelection(preferredId: source.id),
      ),
    );
    var finished = false;
    final cancelled = cancellation.whenCancelled.then((_) {
      if (!finished) service.close();
      return const CustomImageTestResult(CustomImageTestStatus.cancelled);
    });
    try {
      return await Future.any([
        _load(service, source, fixtures).then(
          (_) => const CustomImageTestResult(CustomImageTestStatus.passed),
        ),
        cancelled,
      ]).timeout(
        CustomImageTestTransport.timeout,
        onTimeout: () {
          service.close();
          return const CustomImageTestResult(CustomImageTestStatus.timeout);
        },
      );
    } catch (error) {
      return CustomImageTestResult(
        cancellation.isCancelled
            ? CustomImageTestStatus.cancelled
            : adapter.failure ??
                  switch (error) {
                    _InvalidCustomImage() || ImageTransferBudgetExceeded() =>
                      CustomImageTestStatus.invalidImage,
                    AppFailure(:final kind) => switch (kind) {
                      AppFailureKind.authenticationRequired ||
                      AppFailureKind.permissionDenied =>
                        CustomImageTestStatus.authentication,
                      AppFailureKind.timeout => CustomImageTestStatus.timeout,
                      AppFailureKind.invalidData =>
                        CustomImageTestStatus.invalidImage,
                      _ => CustomImageTestStatus.unavailable,
                    },
                    _ => CustomImageTestStatus.unavailable,
                  },
        httpStatus: adapter.authStatus,
      );
    } finally {
      finished = true;
      service.close();
    }
  }

  Future<void> _load(
    PixivImageFileService service,
    ImageSource source,
    CustomImageFixtures fixtures,
  ) async {
    for (final fixture in fixtures.images.where(
      (f) => source.imageHosts.contains(f.uri.host),
    )) {
      await service.load<void>(
        fixture.uri.toString(),
        maxBytes: CustomImageTestTransport.maximumBytes,
        consume: (response) async {
          if (response.statusCode != 200) {
            throw const AppFailure(
              AppFailureKind.invalidData,
              endpoint: 'image-content',
            );
          }
          final bytes = BytesBuilder(copy: false);
          await for (final chunk in response.content) {
            if (bytes.length + chunk.length >
                CustomImageTestTransport.maximumBytes) {
              throw const AppFailure(
                AppFailureKind.invalidData,
                endpoint: 'image-content',
              );
            }
            bytes.add(chunk);
          }
          if (bytes.isEmpty ||
              response.contentLength != null &&
                  response.contentLength != bytes.length) {
            throw const AppFailure(
              AppFailureKind.invalidData,
              endpoint: 'image-content',
            );
          }
          await _decode(bytes.takeBytes());
        },
      );
    }
  }

  Future<void> _decode(Uint8List bytes) async {
    ui.ImmutableBuffer? buffer;
    ui.ImageDescriptor? descriptor;
    ui.Codec? codec;
    try {
      buffer = await ui.ImmutableBuffer.fromUint8List(bytes);
      descriptor = await ui.ImageDescriptor.encoded(buffer);
      if (descriptor.width <= 0 ||
          descriptor.height <= 0 ||
          descriptor.width > 8192 ||
          descriptor.height > 8192 ||
          descriptor.width * descriptor.height > 32 * 1024 * 1024) {
        throw const AppFailure(
          AppFailureKind.invalidData,
          endpoint: 'image-content',
        );
      }
      codec = await descriptor.instantiateCodec(
        targetWidth: descriptor.width > 64 ? 64 : descriptor.width,
      );
      final frame = await codec.getNextFrame();
      frame.image.dispose();
    } catch (_) {
      throw const AppFailure(
        AppFailureKind.invalidData,
        endpoint: 'image-content',
      );
    } finally {
      codec?.dispose();
      descriptor?.dispose();
      buffer?.dispose();
    }
  }
}

final class _InvalidCustomImage implements Exception {
  const _InvalidCustomImage();
}

/// Cap the raw adapter stream before Dio can eagerly buffer ResponseType.stream.
final class _BoundedCustomAdapter implements HttpClientAdapter {
  _BoundedCustomAdapter(this.inner, this.source, this.protected);
  final HttpClientAdapter inner;
  final ImageSource source;
  final bool protected;
  CustomImageTestStatus? failure;
  int? authStatus;
  Never invalid(CustomImageTestStatus status) {
    failure = status;
    throw const _InvalidCustomImage();
  }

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
      List<String> header(String name) => response.headers.entries
          .where((e) => e.key.toLowerCase() == name)
          .expand((e) => e.value)
          .toList();
      if (const {301, 302, 303, 307, 308}.contains(response.statusCode)) {
        final locations = header('location');
        final target = locations.length == 1
            ? options.uri.resolve(locations.single)
            : null;
        if (target == null ||
            target.scheme != 'https' ||
            target.userInfo.isNotEmpty ||
            target.hasFragment ||
            !{
              source.mapping.origin!.origin,
              if (!protected) ...source.redirectOrigins.map((u) => u.origin),
            }.contains(target.origin)) {
          invalid(CustomImageTestStatus.redirect);
        }
        // Routing owns the hop count; mark its eventual hop-limit failure.
        failure = CustomImageTestStatus.redirect;
        return ResponseBody.fromBytes(
          const [],
          response.statusCode,
          headers: response.headers,
        );
      }
      failure = null;
      authStatus = const {401, 403}.contains(response.statusCode)
          ? response.statusCode
          : null;
      if (response.statusCode != 200) {
        return ResponseBody.fromBytes(
          const [],
          response.statusCode,
          headers: response.headers,
        );
      }
      final types = header('content-type');
      if (types.length != 1 ||
          !types.single.toLowerCase().startsWith('image/')) {
        invalid(CustomImageTestStatus.invalidImage);
      }
      final lengths = header('content-length');
      final length = lengths.length == 1 ? int.tryParse(lengths.single) : null;
      if (lengths.length > 1 ||
          lengths.isNotEmpty &&
              (length == null ||
                  length < 0 ||
                  length > CustomImageTestTransport.maximumBytes)) {
        invalid(CustomImageTestStatus.invalidImage);
      }
      final bytes = BytesBuilder(copy: false);
      while (await iterator.moveNext()) {
        if (options.cancelToken?.isCancelled == true) {
          throw const _InvalidCustomImage();
        }
        if (bytes.length + iterator.current.length >
            CustomImageTestTransport.maximumBytes) {
          invalid(CustomImageTestStatus.invalidImage);
        }
        bytes.add(iterator.current);
      }
      if (length != null && length != bytes.length) {
        invalid(CustomImageTestStatus.invalidImage);
      }
      return ResponseBody.fromBytes(
        bytes.takeBytes(),
        200,
        headers: response.headers,
      );
    } finally {
      finished = true;
      await iterator.cancel();
    }
  }

  @override
  void close({bool force = false}) => inner.close(force: force);
}

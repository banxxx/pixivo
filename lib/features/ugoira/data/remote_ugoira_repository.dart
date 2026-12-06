import 'dart:typed_data';

import '../../../core/images/pixiv_image_file_service.dart';
import '../../../core/errors/app_failure.dart';
import '../../../core/network/cancellation_signal.dart';
import '../../../core/network/pixiv_api_client.dart';
import '../../../core/network/pixiv_endpoint.dart';
import '../domain/ugoira.dart';

final class RemoteUgoiraRepository implements UgoiraRepository {
  RemoteUgoiraRepository(
    this.client, {
    PixivImageFileService Function()? createTransport,
  }) : _createTransport = createTransport ?? PixivImageFileService.new;
  final PixivApiClient client;
  final PixivImageFileService Function() _createTransport;
  final Set<PixivImageFileService> _transports = {};
  bool _closed = false;

  @override
  Future<UgoiraMetadata> fetchMetadata(
    String artworkId, {
    CancellationSignal? cancellation,
  }) async {
    if (!RegExp(r'^[1-9][0-9]*$').hasMatch(artworkId)) {
      throw const UgoiraFailure(UgoiraFailureKind.invalidMetadata);
    }
    final session = await client.acquireSession(cancellation: cancellation);
    final raw = await client.get(
      PixivEndpoint.ugoiraMetadata,
      session: session,
      query: {'illust_id': artworkId},
      cancellation: cancellation,
    );
    return mapUgoiraMetadata(raw);
  }

  @override
  Future<Uint8List> fetchArchive(
    Uri source, {
    required CancellationSignal cancellation,
    required void Function(UgoiraProgress) onProgress,
  }) async {
    validateUgoiraArchiveUri(source);
    cancellation.throwIfCancelled();
    if (_closed) throw const RequestCancelled();
    // This dedicated CDN client has only Referer, never API authorization.
    final transport = _createTransport();
    _transports.add(transport);
    final detach = cancellation.onCancel(transport.close);
    PixivImageResponse? response;
    try {
      response = await transport.get(
        source.toString(),
        maxBytes: UgoiraLimits.maxArchiveBytes,
      );
      cancellation.throwIfCancelled();
      if (response.statusCode != 200) {
        throw const UgoiraFailure(UgoiraFailureKind.network);
      }
      final total = response.contentLength;
      if (total != null && total > UgoiraLimits.maxArchiveBytes) {
        throw const UgoiraFailure(UgoiraFailureKind.budget);
      }
      final bytes = BytesBuilder(copy: false);
      await for (final chunk in response.content) {
        cancellation.throwIfCancelled();
        if (bytes.length + chunk.length > UgoiraLimits.maxArchiveBytes) {
          throw const UgoiraFailure(UgoiraFailureKind.budget);
        }
        bytes.add(chunk);
        onProgress(
          UgoiraProgress(UgoiraPhase.downloading, bytes.length, total),
        );
      }
      cancellation.throwIfCancelled();
      if (bytes.isEmpty || (total != null && total != bytes.length)) {
        throw const UgoiraFailure(UgoiraFailureKind.invalidArchive);
      }
      return bytes.takeBytes();
    } on ImageTransferBudgetExceeded {
      cancellation.throwIfCancelled();
      throw const UgoiraFailure(UgoiraFailureKind.budget);
    } on AppFailure catch (failure) {
      cancellation.throwIfCancelled();
      throw UgoiraFailure(
        failure.kind == AppFailureKind.invalidData
            ? UgoiraFailureKind.invalidArchive
            : UgoiraFailureKind.network,
      );
    } catch (_) {
      cancellation.throwIfCancelled();
      rethrow;
    } finally {
      detach();
      await response?.cancel();
      transport.close();
      _transports.remove(transport);
    }
  }

  void close() {
    _closed = true;
    for (final transport in _transports.toList()) {
      transport.close();
    }
  }
}

UgoiraMetadata mapUgoiraMetadata(Object? raw) {
  const invalid = UgoiraFailure(UgoiraFailureKind.invalidMetadata);
  if (raw is! Map<String, dynamic>) throw invalid;
  final metadata = raw['ugoira_metadata'];
  if (metadata is! Map<String, dynamic>) throw invalid;
  final urls = metadata['zip_urls'];
  if (urls is! Map<String, dynamic> || urls['medium'] is! String) throw invalid;
  final uri = Uri.tryParse(urls['medium'] as String);
  if (uri == null) throw invalid;
  validateUgoiraArchiveUri(uri);
  final frames = metadata['frames'];
  if (frames is! List) throw invalid;
  if (frames.length > UgoiraLimits.maxFrames) {
    throw const UgoiraFailure(UgoiraFailureKind.budget);
  }
  return UgoiraMetadata(
    archive: uri,
    frames: [
      for (final frame in frames)
        if (frame is Map<String, dynamic> &&
            frame['file'] is String &&
            frame['delay'] is int)
          UgoiraFrame(
            file: frame['file'] as String,
            delayMs: frame['delay'] as int,
          )
        else
          throw invalid,
    ],
  );
}

void validateUgoiraArchiveUri(Uri uri) {
  if (uri.scheme != 'https' ||
      uri.host != 'i.pximg.net' ||
      uri.port != 443 ||
      uri.userInfo.isNotEmpty ||
      uri.hasQuery ||
      uri.hasFragment ||
      !uri.path.endsWith('.zip') ||
      uri.pathSegments.any((s) => s == '..' || s == '.')) {
    throw const UgoiraFailure(UgoiraFailureKind.invalidMetadata);
  }
}

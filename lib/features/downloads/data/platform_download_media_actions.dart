import 'dart:ui';

import 'package:gal/gal.dart';
import 'package:share_plus/share_plus.dart';

import '../domain/download_models.dart';
import 'file_download_files.dart';

final class PlatformDownloadMediaActions implements DownloadMediaActions {
  PlatformDownloadMediaActions({
    required this.files,
    Future<void> Function(String)? exportImage,
    Future<ShareResult> Function(ShareParams)? share,
  }) : _exportImage = exportImage ?? ((path) => Gal.putImage(path)),
       _share = share ?? SharePlus.instance.share;

  final FileDownloadFiles files;
  final Future<void> Function(String) _exportImage;
  final Future<ShareResult> Function(ShareParams) _share;

  @override
  Future<void> exportImage(Uri file) async {
    final verified = await files.validateFileUri(file);
    try {
      await _exportImage(verified.toFilePath());
    } on GalException catch (error) {
      throw DownloadFailure(switch (error.type) {
        GalExceptionType.permissionDenied =>
          DownloadFailureKind.permissionDenied,
        GalExceptionType.notEnoughSpace => DownloadFailureKind.storage,
        GalExceptionType.notSupportedFormat => DownloadFailureKind.unsupported,
        GalExceptionType.unexpected => DownloadFailureKind.unknown,
      });
    } catch (_) {
      throw const DownloadFailure(DownloadFailureKind.unknown);
    }
  }

  @override
  Future<DownloadShareOutcome> shareArtwork({
    required String artworkId,
    required String title,
    ShareOrigin? origin,
  }) async {
    if (artworkId.trim().isEmpty) {
      throw const DownloadFailure(DownloadFailureKind.invalidFile);
    }
    final position = origin == null
        ? null
        : Rect.fromLTWH(origin.left, origin.top, origin.width, origin.height);
    if (position != null && (!position.isFinite || position.isEmpty)) {
      throw const DownloadFailure(DownloadFailureKind.invalidFile);
    }
    final url = Uri(
      scheme: 'https',
      host: 'www.pixiv.net',
      pathSegments: ['artworks', artworkId],
    );
    try {
      final result = await _share(
        ShareParams(
          text: '${title.trim().isEmpty ? 'Pixiv 作品' : title}\n$url',
          sharePositionOrigin: position,
        ),
      );
      return switch (result.status) {
        ShareResultStatus.success => DownloadShareOutcome.shared,
        ShareResultStatus.dismissed => DownloadShareOutcome.dismissed,
        ShareResultStatus.unavailable => DownloadShareOutcome.unavailable,
      };
    } catch (_) {
      throw const DownloadFailure(DownloadFailureKind.unknown);
    }
  }
}

import 'dart:typed_data';

import 'package:flutter/painting.dart';
import 'package:share_plus/share_plus.dart';

import '../domain/artwork_link_actions.dart';
import '../domain/artwork_share_image_actions.dart';

final class PlatformArtworkShareImageActions
    implements ArtworkShareImageActions {
  PlatformArtworkShareImageActions({
    Future<ShareResult> Function(ShareParams)? share,
  }) : _share = share ?? SharePlus.instance.share;

  final Future<ShareResult> Function(ShareParams) _share;

  @override
  Future<ArtworkImageShareResult> sharePng({
    required String artworkId,
    required String title,
    required Uint8List bytes,
    ArtworkShareOrigin? origin,
  }) async {
    if (bytes.isEmpty) throw ArgumentError.value(bytes, 'bytes');
    final rect = origin == null
        ? null
        : Rect.fromLTWH(origin.left, origin.top, origin.width, origin.height);
    if (rect != null && (!rect.isFinite || rect.isEmpty)) {
      throw ArgumentError.value(origin, 'origin');
    }
    final uri = officialArtworkUri(artworkId);
    final shareText = title.trim().isEmpty
        ? uri.toString()
        : '${title.trim()}\n$uri';
    final fileName = 'pixivo-artwork-$artworkId.png';
    final result = await _share(
      ShareParams(
        text: shareText,
        files: [XFile.fromData(bytes, name: fileName, mimeType: 'image/png')],
        fileNameOverrides: [fileName],
        sharePositionOrigin: rect,
      ),
    );
    return switch (result.status) {
      ShareResultStatus.success => ArtworkImageShareResult.shared,
      ShareResultStatus.dismissed => ArtworkImageShareResult.dismissed,
      ShareResultStatus.unavailable => ArtworkImageShareResult.unavailable,
    };
  }
}

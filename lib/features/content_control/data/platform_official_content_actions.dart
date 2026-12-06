import 'package:url_launcher/url_launcher.dart';

import '../../../core/errors/app_failure.dart';
import '../domain/official_content_actions.dart';

final class PlatformOfficialContentActions implements OfficialContentActions {
  PlatformOfficialContentActions({Future<bool> Function(Uri)? launch})
    : _launch =
          launch ??
          ((uri) => launchUrl(uri, mode: LaunchMode.externalApplication));
  final Future<bool> Function(Uri) _launch;

  @override
  Future<bool> openArtworkForReport(String artworkId) async {
    if (!RegExp(r'^[1-9]\d*$').hasMatch(artworkId)) {
      throw const AppFailure(AppFailureKind.invalidData);
    }
    final uri = Uri.https('www.pixiv.net', '/artworks/$artworkId');
    try {
      return await _launch(uri);
    } catch (_) {
      throw const AppFailure(AppFailureKind.unknown);
    }
  }
}

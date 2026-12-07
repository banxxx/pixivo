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
  Future<bool> openArtworkForReport(String artworkId) =>
      _open('artworks', artworkId);

  @override
  Future<bool> openArtistForReport(String artistId) => _open('users', artistId);

  Future<bool> _open(String resource, String id) async {
    if (!RegExp(r'^[1-9]\d*$').hasMatch(id)) {
      throw const AppFailure(AppFailureKind.invalidData);
    }
    final uri = Uri.https('www.pixiv.net', '/$resource/$id');
    try {
      return await _launch(uri);
    } catch (_) {
      throw const AppFailure(AppFailureKind.unknown);
    }
  }
}

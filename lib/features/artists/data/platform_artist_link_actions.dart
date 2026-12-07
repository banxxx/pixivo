import 'package:url_launcher/url_launcher.dart';

import '../domain/artist_link_actions.dart';

final class PlatformArtistLinkActions implements ArtistLinkActions {
  PlatformArtistLinkActions({Future<bool> Function(Uri)? launch})
    : _launch =
          launch ??
          ((uri) => launchUrl(uri, mode: LaunchMode.externalApplication));
  final Future<bool> Function(Uri) _launch;
  @override
  Future<bool> open(Uri uri) async {
    if (!isPublicArtistLink(uri)) return false;
    try {
      return await _launch(uri);
    } catch (_) {
      return false;
    }
  }
}

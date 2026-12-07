import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../domain/artwork_link_actions.dart';

final class PlatformArtworkLinkActions implements ArtworkLinkActions {
  PlatformArtworkLinkActions({
    Future<void> Function(String)? copy,
    Future<bool> Function(Uri)? launch,
  }) : _copy =
           copy ?? ((value) => Clipboard.setData(ClipboardData(text: value))),
       _launch =
           launch ??
           ((uri) => launchUrl(uri, mode: LaunchMode.externalApplication));
  final Future<void> Function(String) _copy;
  final Future<bool> Function(Uri) _launch;
  @override
  Future<void> copyLink(String id) => _copy(officialArtworkUri(id).toString());
  @override
  Future<bool> open(String id) => _launch(officialArtworkUri(id));
}

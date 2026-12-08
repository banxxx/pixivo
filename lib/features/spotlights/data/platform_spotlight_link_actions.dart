import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../domain/spotlight_link_actions.dart';

final class PlatformSpotlightLinkActions implements SpotlightLinkActions {
  PlatformSpotlightLinkActions({
    Future<ShareResult> Function(ShareParams)? share,
    Future<void> Function(String)? copy,
    Future<bool> Function(Uri)? launch,
  }) : _share = share ?? SharePlus.instance.share,
       _copy = copy ?? ((s) => Clipboard.setData(ClipboardData(text: s))),
       _launch =
           launch ??
           ((u) => launchUrl(u, mode: LaunchMode.externalApplication));
  final Future<ShareResult> Function(ShareParams) _share;
  final Future<void> Function(String) _copy;
  final Future<bool> Function(Uri) _launch;
  @override
  Future<bool> open(String id, Uri uri) =>
      _launch(checkedSpotlightUri(id, uri));
  @override
  Future<void> copy(String id, Uri uri) =>
      _copy(checkedSpotlightUri(id, uri).toString());
  @override
  Future<SpotlightLinkResult> share(
    String id,
    Uri uri, {
    required SpotlightShareOrigin origin,
  }) async {
    final target = checkedSpotlightUri(id, uri);
    if (![
          origin.left,
          origin.top,
          origin.width,
          origin.height,
        ].every((v) => v.isFinite) ||
        origin.width <= 0 ||
        origin.height <= 0) {
      throw ArgumentError('Invalid share origin');
    }
    final result = await _share(
      ShareParams(
        text: target.toString(),
        sharePositionOrigin: Rect.fromLTWH(
          origin.left,
          origin.top,
          origin.width,
          origin.height,
        ),
      ),
    );
    return switch (result.status) {
      ShareResultStatus.success => SpotlightLinkResult.shared,
      ShareResultStatus.dismissed => SpotlightLinkResult.dismissed,
      ShareResultStatus.unavailable => SpotlightLinkResult.unavailable,
    };
  }
}

import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../domain/tag_actions.dart';

final class PlatformTagActions implements TagActions {
  PlatformTagActions({
    Future<ShareResult> Function(ShareParams)? share,
    Future<void> Function(String)? copy,
    Future<bool> Function(Uri)? launch,
  }) : _share = share ?? SharePlus.instance.share,
       _copy = copy ?? ((text) => Clipboard.setData(ClipboardData(text: text))),
       _launch =
           launch ??
           ((uri) => launchUrl(uri, mode: LaunchMode.externalApplication));

  final Future<ShareResult> Function(ShareParams) _share;
  final Future<void> Function(String) _copy;
  final Future<bool> Function(Uri) _launch;

  @override
  Future<TagShareOutcome> share(
    String tag, {
    required TagShareOrigin origin,
  }) async {
    final uri = officialTagUri(tag);
    if (!origin.isValid) throw ArgumentError('A share anchor must be finite.');
    final result = await _share(
      ShareParams(
        text: '#${normalizeTag(tag)}\n$uri',
        sharePositionOrigin: Rect.fromLTWH(
          origin.left,
          origin.top,
          origin.width,
          origin.height,
        ),
      ),
    );
    return switch (result.status) {
      ShareResultStatus.success => TagShareOutcome.shared,
      ShareResultStatus.dismissed => TagShareOutcome.dismissed,
      ShareResultStatus.unavailable => TagShareOutcome.unavailable,
    };
  }

  @override
  Future<void> copyLink(String tag) => _copy(officialTagUri(tag).toString());
  @override
  Future<bool> open(String tag) => _launch(officialTagUri(tag));
}

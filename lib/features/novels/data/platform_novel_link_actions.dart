import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../domain/novel_link_actions.dart';

final class PlatformNovelLinkActions implements NovelLinkActions {
  PlatformNovelLinkActions({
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
  Future<NovelShareOutcome> share(
    String id, {
    required NovelShareOrigin origin,
  }) async {
    final uri = officialNovelUri(id);
    if (![
          origin.left,
          origin.top,
          origin.width,
          origin.height,
        ].every((v) => v.isFinite) ||
        origin.width <= 0 ||
        origin.height <= 0) {
      throw ArgumentError('Invalid share anchor');
    }
    final result = await _share(
      ShareParams(
        text: uri.toString(),
        sharePositionOrigin: Rect.fromLTWH(
          origin.left,
          origin.top,
          origin.width,
          origin.height,
        ),
      ),
    );
    return switch (result.status) {
      ShareResultStatus.success => NovelShareOutcome.shared,
      ShareResultStatus.dismissed => NovelShareOutcome.dismissed,
      ShareResultStatus.unavailable => NovelShareOutcome.unavailable,
    };
  }

  @override
  Future<void> copyLink(String id) => _copy(officialNovelUri(id).toString());
  @override
  Future<bool> open(String id) => _launch(officialNovelUri(id));
}

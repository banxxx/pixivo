import 'package:url_launcher/url_launcher.dart';

import '../domain/blocking_links.dart';

final class PlatformBlockingLinks implements BlockingLinks {
  PlatformBlockingLinks({Future<bool> Function(Uri)? launch})
    : _launch =
          launch ??
          ((uri) => launchUrl(uri, mode: LaunchMode.externalApplication));
  final Future<bool> Function(Uri) _launch;
  @override
  Future<bool> openPremiumInformation() async {
    try {
      return await _launch(premiumInformationUri);
    } catch (_) {
      return false;
    }
  }
}

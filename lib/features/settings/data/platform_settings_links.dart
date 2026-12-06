import 'package:url_launcher/url_launcher.dart';

/// Settings links have a deliberately smaller policy than reader content links.
Future<bool> openPlatformSettingsLink(Uri uri) async {
  if (uri.scheme != 'https' ||
      uri.port != 443 ||
      uri.userInfo.isNotEmpty ||
      uri.hasFragment ||
      !{
        'www.pixiv.net',
        'www.pixivision.net',
        'github.com',
      }.contains(uri.host)) {
    return false;
  }
  try {
    return await launchUrl(uri, mode: LaunchMode.externalApplication);
  } catch (_) {
    return false;
  }
}

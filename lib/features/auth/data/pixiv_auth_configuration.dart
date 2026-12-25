import '../../../core/network/pixiv_hosts.dart';

/// Values are supplied locally by the app owner. Never include them in logs.
final class PixivAuthConfiguration {
  const PixivAuthConfiguration({
    required this.clientId,
    required this.clientSecret,
    this.userAgent = 'Pixivo/1.0.0',
  });

  final String clientId;
  final String clientSecret;
  final String userAgent;

  bool get isConfigured =>
      _isConfiguredValue(clientId) &&
      _isConfiguredValue(clientSecret) &&
      _isConfiguredValue(userAgent);

  Uri get authorizationEndpoint => Uri.https(PixivHosts.api, '/web/v1/login');

  Uri get tokenEndpoint => Uri.https(PixivHosts.oauth, '/auth/token');

  /// Compatibility candidates that still require target-device verification.
  String get authorizationClient => 'pixiv-android';

  Uri get tokenRedirectUri =>
      Uri.https(PixivHosts.api, '/web/v1/users/auth/pixiv/callback');

  Uri get callbackUri => Uri(scheme: 'pixiv', host: 'account', path: '/login');

  @override
  String toString() => 'PixivAuthConfiguration';
}

bool _isConfiguredValue(String value) {
  final normalized = value.trim().toLowerCase();
  return normalized.isNotEmpty &&
      !RegExp(r'[\x00-\x1f\x7f]').hasMatch(value) &&
      !normalized.startsWith('replace_') &&
      !normalized.startsWith('your_') &&
      normalized != 'placeholder' &&
      normalized != '...' &&
      !(normalized.startsWith('<') && normalized.endsWith('>'));
}

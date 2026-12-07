abstract interface class ArtistLinkActions {
  Future<bool> open(Uri uri);
}

/// A profile link is opened only after an explicit hostname confirmation.
bool isPublicArtistLink(Uri uri) =>
    uri.scheme == 'https' &&
    uri.host.contains('.') &&
    !uri.host.endsWith('.') &&
    !uri.host.contains(':') &&
    !RegExp(r'^[\d.]+$').hasMatch(uri.host) &&
    !uri.host.endsWith('.local') &&
    !uri.host.endsWith('.localhost') &&
    !uri.host.endsWith('.internal') &&
    uri.userInfo.isEmpty &&
    uri.port == 443;

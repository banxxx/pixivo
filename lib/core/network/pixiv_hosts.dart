enum PixivConnectionMode { standard, emulatorProxy, invalidProxy }

/// Official origins shared by the request clients and the anonymous checks.
abstract final class PixivHosts {
  static const oauth = 'oauth.secure.pixiv.net';
  static const api = 'app-api.pixiv.net';
  static const artwork = 'i.pximg.net';
  static const images = {artwork, 's.pximg.net'};
  static const all = {oauth, api, ...images};
}

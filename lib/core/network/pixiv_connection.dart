import 'dart:io';

import 'package:dio/dio.dart';
import 'package:dio/io.dart';

import 'pixiv_hosts.dart';

export 'pixiv_hosts.dart' show PixivConnectionMode;

/// Fixed for one build. Each transport keeps its own pool and cancellation.
final class PixivConnection {
  const PixivConnection.standard()
    : mode = PixivConnectionMode.standard,
      _port = null;
  const PixivConnection._(this.mode, this._port);

  factory PixivConnection.forBuild({
    required bool androidDebug,
    required String? emulatorProxyPort,
  }) {
    if (!androidDebug ||
        emulatorProxyPort == null ||
        emulatorProxyPort.isEmpty) {
      return const PixivConnection.standard();
    }
    final port = RegExp(r'^[0-9]{1,5}$').hasMatch(emulatorProxyPort)
        ? int.tryParse(emulatorProxyPort)
        : null;
    if (port == null || port < 1 || port > 65535) {
      return const PixivConnection._(PixivConnectionMode.invalidProxy, null);
    }
    return PixivConnection._(PixivConnectionMode.emulatorProxy, port);
  }

  final PixivConnectionMode mode;
  final int? _port;

  HttpClientAdapter createAdapter() {
    if (mode == PixivConnectionMode.standard) return HttpClientAdapter();
    return IOHttpClientAdapter(
      createHttpClient: () => HttpClient()
        ..idleTimeout = const Duration(seconds: 3)
        ..findProxy = proxyFor,
    );
  }

  String proxyFor(Uri target) {
    // In particular, never pass a custom image mirror to the emulator proxy.
    if (mode == PixivConnectionMode.standard ||
        !PixivHosts.all.contains(target.host)) {
      return 'DIRECT';
    }
    if (target.scheme != 'https' ||
        target.port != 443 ||
        target.userInfo.isNotEmpty) {
      throw const HttpException('Invalid Pixiv proxy target');
    }
    if (_port == null) throw const HttpException('Invalid emulator proxy port');
    // Android Studio AVD's alias for the host loopback. No DIRECT fallback.
    return 'PROXY 10.0.2.2:$_port';
  }
}

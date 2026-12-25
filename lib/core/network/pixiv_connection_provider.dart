import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'pixiv_connection.dart';

/// Opt-in Android debug setting for use with the Android Studio emulator.
final pixivConnectionProvider = Provider<PixivConnection>((ref) {
  const proxyPort = String.fromEnvironment(
    'PIXIVO_ANDROID_EMULATOR_PROXY_PORT',
  );
  return PixivConnection.forBuild(
    androidDebug:
        !kIsWeb &&
        kDebugMode &&
        defaultTargetPlatform == TargetPlatform.android,
    emulatorProxyPort: proxyPort,
  );
});

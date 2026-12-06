import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../domain/background_privacy.dart';

class PlatformBackgroundPrivacy implements BackgroundPrivacyAdapter {
  static const channel = MethodChannel('com.poso.pixivo/privacy');
  @override
  Future<void> setEnabled(bool enabled) async {
    if (kIsWeb ||
        (defaultTargetPlatform != TargetPlatform.android &&
            defaultTargetPlatform != TargetPlatform.iOS)) {
      return;
    }
    await channel.invokeMethod<void>('setEnabled', enabled);
  }
}

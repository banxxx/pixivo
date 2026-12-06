import 'package:flutter/services.dart';

import '../domain/app_info.dart';

export '../domain/app_info.dart' show AppBuildInfo;

class PlatformAppInfo implements AppInfoReader {
  static const channel = MethodChannel('com.poso.pixivo/app_info');
  @override
  Future<AppBuildInfo> read() async {
    final value = await channel.invokeMapMethod<String, Object?>('version');
    if (value?['version'] is! String ||
        value?['build'] is! String ||
        (value!['version'] as String).isEmpty ||
        (value['build'] as String).isEmpty) {
      throw const FormatException('Version unavailable');
    }
    return AppBuildInfo(value['version'] as String, value['build'] as String);
  }
}

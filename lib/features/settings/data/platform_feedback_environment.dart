import 'dart:io';

import '../domain/app_info.dart';
import '../domain/feedback.dart';

final class PlatformFeedbackEnvironment implements FeedbackEnvironmentReader {
  const PlatformFeedbackEnvironment(this.appInfo);
  final AppInfoReader appInfo;
  @override
  Future<FeedbackEnvironment> read() async => FeedbackEnvironment(
    appVersion: (await appInfo.read()).label,
    systemVersion:
        '${Platform.operatingSystem} ${Platform.operatingSystemVersion}',
  );
}

import 'dart:convert';
import 'dart:io';

import 'package:integration_test/integration_test_driver.dart';

Future<void> main() async {
  await integrationDriver(
    responseDataCallback: (data) async {
      final frames = data?['frames'];
      if (frames is! Map ||
          !frames.containsKey('light') ||
          !frames.containsKey('dark')) {
        throw StateError('Missing H4 light or dark layout measurements.');
      }
      // This report proves layout only. Screenshots come from adb screencap.
      stdout.writeln(jsonEncode(frames));
    },
  );
}

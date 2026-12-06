import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

abstract final class AppFontLicenses {
  static bool _registered = false;

  static void register() {
    if (_registered) return;
    _registered = true;
    LicenseRegistry.addLicense(() async* {
      for (final entry in const {
        'Inter': 'OFL-Inter.txt',
        'Noto Sans SC': 'OFL-NotoSansSC.txt',
        'Noto Sans JP': 'OFL-NotoSansJP.txt',
      }.entries) {
        yield LicenseEntryWithLineBreaks([
          entry.key,
        ], await rootBundle.loadString('assets/fonts/${entry.value}'));
      }
    });
  }
}

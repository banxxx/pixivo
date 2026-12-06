import 'dart:async';

import 'package:pixivo/core/network/cancellation_signal.dart';
import 'package:pixivo/features/settings/domain/app_preferences.dart';
import 'package:pixivo/features/settings/domain/app_release.dart';

class SyntheticAppPreferences implements AppPreferencesRepository {
  AppPreferences value = const AppPreferences();
  bool fail = false;
  @override
  Future<AppPreferences> read() async => value;
  @override
  Future<void> write(AppPreferences next) async {
    if (fail) throw StateError('synthetic');
    value = next;
  }
}

class SyntheticReleases implements ReleaseRepository {
  int calls = 0;
  Completer<AppRelease?>? pending;
  AppRelease? value = AppRelease(
    tag: 'v1.1.0',
    version: const ReleaseVersion(1, 1, 0),
    url: Uri.https('github.com', '/banxxx/pixivo/releases/tag/v1.1.0'),
    notes: '合成版本说明',
  );
  @override
  Future<AppRelease?> latest(CancellationSignal cancellation) async {
    calls++;
    return pending?.future ?? value;
  }
}

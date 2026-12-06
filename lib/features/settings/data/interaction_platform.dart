import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../domain/interaction_preferences.dart';

final class PlatformInteractionHaptics implements InteractionHaptics {
  const PlatformInteractionHaptics();
  @override
  Future<void> lightImpact() => HapticFeedback.lightImpact();
}

final class StoredLastHome implements LastHomeRepository {
  StoredLastHome({SharedPreferencesAsync? preferences})
    : _preferences = preferences ?? SharedPreferencesAsync();
  final SharedPreferencesAsync _preferences;
  static const key = 'pixivo.startup.last_home.v1';
  @override
  Future<StartupDestination?> read() async {
    final value = await _preferences.getString(key);
    return StartupDestination.values
        .where((v) => v != StartupDestination.lastHome && v.name == value)
        .firstOrNull;
  }

  @override
  Future<void> write(StartupDestination destination) {
    if (destination == StartupDestination.lastHome) {
      throw ArgumentError.value(destination);
    }
    return _preferences.setString(key, destination.name);
  }
}

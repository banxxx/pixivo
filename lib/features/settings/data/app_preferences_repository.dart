import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../domain/app_preferences.dart';
import '../domain/theme_preferences.dart';

final class StoredAppPreferences implements AppPreferencesRepository {
  StoredAppPreferences({SharedPreferencesAsync? preferences})
    : _preferences = preferences ?? SharedPreferencesAsync();
  final SharedPreferencesAsync _preferences;
  static const key = 'pixivo.app_preferences.v1';
  // Keep the storage key stable so existing installations retain their values.
  static const schemaVersion = 2;
  @override
  Future<AppPreferences> read() async {
    final value = await _preferences.getString(key);
    return value == null ? const AppPreferences() : decode(value);
  }

  static AppPreferences decode(String value) {
    final raw = jsonDecode(value);
    if (raw is! Map<String, dynamic> ||
        raw['version'] is! int ||
        !{1, schemaVersion}.contains(raw['version'])) {
      throw const FormatException('Unsupported preferences');
    }
    const defaults = AppPreferences();
    T choice<T extends Enum>(
      String key,
      List<T> values,
      T fallback, {
      bool visualOnly = false,
    }) {
      if (!raw.containsKey(key)) return fallback;
      return values.firstWhere(
        (v) => v.name == raw[key],
        orElse: () {
          if (visualOnly) return fallback;
          throw const FormatException('Invalid preference');
        },
      );
    }

    bool flag(String key, bool fallback) {
      if (!raw.containsKey(key)) return fallback;
      if (raw[key] is! bool) throw const FormatException('Invalid preference');
      return raw[key] as bool;
    }

    // Only cosmetic fields recover independently. Network/content policies
    // remain strict; a malformed record must not silently change user intent.
    final theme = raw['version'] == schemaVersion ? raw['theme'] : null;
    final accent = theme is Map ? theme['accentArgb'] : null;
    return AppPreferences(
      appearance: choice(
        'appearance',
        AppAppearance.values,
        defaults.appearance,
        visualOnly: true,
      ),
      motion: choice(
        'motion',
        MotionPreference.values,
        defaults.motion,
        visualOnly: true,
      ),
      followSystemLanguage: flag(
        'systemLanguage',
        defaults.followSystemLanguage,
      ),
      contentLanguage: choice(
        'contentLanguage',
        ContentLanguage.values,
        defaults.contentLanguage,
      ),
      listQuality: choice(
        'listQuality',
        ListImageQuality.values,
        defaults.listQuality,
      ),
      cellularPreload: flag('cellularPreload', defaults.cellularPreload),
      autoplay: choice('autoplay', AnimationAutoplay.values, defaults.autoplay),
      theme: ThemePreferences(
        accentArgb:
            accent is int && accent >= 0xff000000 && accent <= 0xffffffff
            ? accent
            : null,
      ),
    );
  }

  static String encode(AppPreferences v) => jsonEncode({
    'version': schemaVersion,
    'appearance': v.appearance.name,
    'motion': v.motion.name,
    'systemLanguage': v.followSystemLanguage,
    'contentLanguage': v.contentLanguage.name,
    'listQuality': v.listQuality.name,
    'cellularPreload': v.cellularPreload,
    'autoplay': v.autoplay.name,
    'theme': {'accentArgb': v.theme.accentArgb},
  });
  @override
  Future<void> write(AppPreferences value) =>
      _preferences.setString(key, encode(value));
}

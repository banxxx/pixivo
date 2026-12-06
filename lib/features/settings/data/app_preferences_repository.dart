import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../domain/app_preferences.dart';
import '../domain/artwork_display_preferences.dart';
import '../domain/interaction_preferences.dart';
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
      privacyMode: flag('privacyMode', defaults.privacyMode),
      backgroundPrivacy: flag('backgroundPrivacy', defaults.backgroundPrivacy),
      theme: ThemePreferences(
        accentArgb:
            accent is int && accent >= 0xff000000 && accent <= 0xffffffff
            ? accent
            : null,
      ),
      artworkDisplay: _decodeDisplay(raw['artworkDisplay']),
      interaction: _decodeInteraction(raw['interaction']),
    );
  }

  // Optional in existing v1/v2 records. Invalid display fields recover
  // independently because none of them govern content or network access.
  static ArtworkDisplayPreferences _decodeDisplay(Object? raw) {
    const defaults = ArtworkDisplayPreferences();
    if (raw is! Map<String, dynamic>) return defaults;
    int columns(String key, int low, int high, int fallback) {
      final value = raw[key];
      return value is int && value >= low && value <= high ? value : fallback;
    }

    bool flag(String key, bool fallback) =>
        raw[key] is bool ? raw[key] as bool : fallback;
    T choice<T extends Enum>(String key, List<T> choices, T fallback) =>
        choices.firstWhere((v) => v.name == raw[key], orElse: () => fallback);
    return ArtworkDisplayPreferences(
      compactColumns: columns('compactColumns', 1, 3, defaults.compactColumns),
      expandedColumns: columns(
        'expandedColumns',
        2,
        5,
        defaults.expandedColumns,
      ),
      pureImages: flag('pureImages', defaults.pureImages),
      showTitle: flag('showTitle', defaults.showTitle),
      showAuthor: flag('showAuthor', defaults.showAuthor),
      showBookmark: flag('showBookmark', defaults.showBookmark),
      infoPosition: choice(
        'infoPosition',
        ArtworkInfoPosition.values,
        defaults.infoPosition,
      ),
      typePosition: choice(
        'typePosition',
        ArtworkTypePosition.values,
        defaults.typePosition,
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
    'privacyMode': v.privacyMode,
    'backgroundPrivacy': v.backgroundPrivacy,
    'theme': {'accentArgb': v.theme.accentArgb},
    'interaction': {
      'startup': v.interaction.startup.name,
      'bookmarkRange': v.interaction.bookmarkRange.name,
      'directBookmark': v.interaction.directBookmark,
      'bookmarkNotice': v.interaction.bookmarkNotice,
      'likeHaptics': v.interaction.likeHaptics,
      'bookmarkHaptics': v.interaction.bookmarkHaptics,
    },
    'artworkDisplay': {
      'compactColumns': v.artworkDisplay.compactColumns,
      'expandedColumns': v.artworkDisplay.expandedColumns,
      'pureImages': v.artworkDisplay.pureImages,
      'showTitle': v.artworkDisplay.showTitle,
      'showAuthor': v.artworkDisplay.showAuthor,
      'showBookmark': v.artworkDisplay.showBookmark,
      'infoPosition': v.artworkDisplay.infoPosition.name,
      'typePosition': v.artworkDisplay.typePosition.name,
    },
  });
  @override
  Future<void> write(AppPreferences value) =>
      _preferences.setString(key, encode(value));

  static InteractionPreferences _decodeInteraction(Object? raw) {
    // Older installations keep their account-scoped remembered range.
    if (raw == null) {
      return const InteractionPreferences(
        bookmarkRange: DefaultBookmarkRange.lastUsed,
      );
    }
    if (raw is! Map<String, dynamic>) {
      throw const FormatException('Invalid interaction preferences');
    }
    T choice<T extends Enum>(String key, List<T> values, T fallback) {
      if (!raw.containsKey(key)) return fallback;
      return values.firstWhere(
        (v) => v.name == raw[key],
        orElse: () =>
            throw const FormatException('Invalid interaction preference'),
      );
    }

    bool flag(String key) {
      if (!raw.containsKey(key)) return true;
      if (raw[key] is! bool) {
        throw const FormatException('Invalid interaction preference');
      }
      return raw[key] as bool;
    }

    return InteractionPreferences(
      startup: choice(
        'startup',
        StartupDestination.values,
        StartupDestination.recommended,
      ),
      bookmarkRange: choice(
        'bookmarkRange',
        DefaultBookmarkRange.values,
        DefaultBookmarkRange.public,
      ),
      directBookmark: flag('directBookmark'),
      bookmarkNotice: flag('bookmarkNotice'),
      likeHaptics: flag('likeHaptics'),
      bookmarkHaptics: flag('bookmarkHaptics'),
    );
  }
}

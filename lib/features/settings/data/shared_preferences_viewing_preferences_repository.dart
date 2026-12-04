import 'package:shared_preferences/shared_preferences.dart';

import '../domain/viewing_preferences_repository.dart';

final class SharedPreferencesViewingPreferencesRepository
    implements ViewingPreferencesRepository {
  SharedPreferencesViewingPreferencesRepository({
    SharedPreferencesAsync? preferences,
  }) : _preferences = preferences ?? SharedPreferencesAsync();

  static const immersiveArtworkKey = 'pixivo.viewing.immersive_artwork.v1';

  final SharedPreferencesAsync _preferences;

  @override
  Future<bool?> readImmersiveArtwork() async {
    try {
      return await _preferences.getBool(immersiveArtworkKey);
    } on TypeError {
      // Older or malformed values use the application's stable default.
      return null;
    }
  }

  @override
  Future<void> writeImmersiveArtwork(bool enabled) =>
      _preferences.setBool(immersiveArtworkKey, enabled);
}

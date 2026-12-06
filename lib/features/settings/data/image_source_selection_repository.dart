import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/images/image_source.dart';
import '../domain/image_source_repository.dart';

final class StoredImageSourceSelection
    implements ImageSourceSelectionRepository {
  StoredImageSourceSelection({SharedPreferencesAsync? preferences})
    : _preferences = preferences ?? SharedPreferencesAsync();
  final SharedPreferencesAsync _preferences;
  static const key = 'pixivo.image_source_selection.v1';
  @override
  Future<ImageSourceSelection> read() async {
    final raw = await _preferences.getString(key);
    return raw == null ? const ImageSourceSelection() : decode(raw);
  }

  static ImageSourceSelection decode(String value) {
    final raw = jsonDecode(value);
    bool id(Object? v) =>
        v is String && RegExp(r'^[a-zA-Z0-9_-]{1,64}$').hasMatch(v);
    if (raw is! Map<String, dynamic> ||
        raw['version'] != 1 ||
        !id(raw['preferred']) ||
        raw['automatic'] is! bool ||
        raw['fixed'] != null && !id(raw['fixed'])) {
      throw const FormatException('Invalid image source selection');
    }
    return ImageSourceSelection(
      preferredId: raw['preferred'] as String,
      automatic: raw['automatic'] as bool,
      fixedId: raw['fixed'] as String?,
    );
  }

  static String encode(ImageSourceSelection value) => jsonEncode({
    'version': 1,
    'preferred': value.preferredId,
    'automatic': value.automatic,
    'fixed': value.fixedId,
  });
  @override
  Future<void> write(ImageSourceSelection selection) =>
      _preferences.setString(key, encode(selection));
}

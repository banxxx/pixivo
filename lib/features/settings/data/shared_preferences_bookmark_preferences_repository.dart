import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../artworks/domain/bookmark_visibility.dart';
import '../domain/bookmark_preferences_repository.dart';

final class SharedPreferencesBookmarkPreferencesRepository
    implements BookmarkPreferencesRepository {
  SharedPreferencesBookmarkPreferencesRepository({
    SharedPreferencesAsync? preferences,
  }) : _preferences = preferences ?? SharedPreferencesAsync();

  final SharedPreferencesAsync _preferences;
  final Map<String, Future<void>> _writes = {};

  static String visibilityKey(String accountScope) =>
      'pixivo.bookmarks.visibility.v1.${sha256.convert(utf8.encode(accountScope))}';

  @override
  Future<BookmarkVisibility?> readVisibility(String accountScope) async {
    await _writes[accountScope];
    try {
      final name = await _preferences.getString(visibilityKey(accountScope));
      return BookmarkVisibility.values
          .where((value) => value.name == name)
          .firstOrNull;
    } on TypeError {
      return null;
    }
  }

  @override
  Future<void> writeVisibility(
    String accountScope,
    BookmarkVisibility visibility,
  ) {
    final operation = (_writes[accountScope] ?? Future<void>.value()).then(
      (_) =>
          _preferences.setString(visibilityKey(accountScope), visibility.name),
    );
    final tail = operation.then<void>(
      (_) {},
      onError: (Object _, StackTrace _) {},
    );
    _writes[accountScope] = tail;
    return operation.whenComplete(() {
      if (identical(_writes[accountScope], tail)) _writes.remove(accountScope);
    });
  }
}

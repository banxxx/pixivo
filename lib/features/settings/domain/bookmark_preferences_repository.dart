import '../../artworks/domain/bookmark_visibility.dart';

abstract interface class BookmarkPreferencesRepository {
  Future<BookmarkVisibility?> readVisibility(String accountScope);

  Future<void> writeVisibility(
    String accountScope,
    BookmarkVisibility visibility,
  );
}

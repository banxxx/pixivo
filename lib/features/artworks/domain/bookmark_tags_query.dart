import 'bookmark_visibility.dart';

final class BookmarkTagsQuery {
  BookmarkTagsQuery({
    required this.userId,
    this.visibility = BookmarkVisibility.public,
  }) {
    if (userId.trim().isEmpty) {
      throw ArgumentError('A bookmark tag query requires a user ID.');
    }
  }

  final String userId;
  final BookmarkVisibility visibility;

  @override
  bool operator ==(Object other) =>
      other is BookmarkTagsQuery &&
      userId == other.userId &&
      visibility == other.visibility;

  @override
  int get hashCode => Object.hash(userId, visibility);
}

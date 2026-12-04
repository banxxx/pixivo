import 'bookmark_visibility.dart';

final class BookmarkDetail {
  BookmarkDetail({
    required this.isBookmarked,
    this.visibility,
    List<String> tags = const [],
    List<String> suggestedTags = const [],
  }) : tags = List.unmodifiable(tags),
       suggestedTags = List.unmodifiable(suggestedTags);

  final bool isBookmarked;
  final BookmarkVisibility? visibility;
  final List<String> tags;
  final List<String> suggestedTags;
}

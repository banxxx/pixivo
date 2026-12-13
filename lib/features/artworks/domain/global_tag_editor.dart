import 'bookmark_detail.dart';
import 'bookmark_visibility.dart';

enum TagOperation { rename, delete }

enum TagEditStatus { saved, mergeRequired, changed, failed, uncertain }

/// An edit is confined to one collection, one visibility and an exact tag.
/// A null replacement removes only the tag, never the bookmark.
typedef TagEdit = ({
  BookmarkVisibility visibility,
  String source,
  String? replacement,
});

typedef TagEditResult = ({
  TagEditStatus status,
  Map<String, BookmarkDetail> affected,
});

abstract interface class GlobalTagEditor {
  Future<TagEditResult> submit(TagEdit edit, {required bool merge});
  Future<TagEditResult> verify(TagEdit edit);
}

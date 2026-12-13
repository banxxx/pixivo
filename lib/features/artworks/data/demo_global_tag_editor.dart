import '../domain/bookmark_detail.dart';
import '../domain/global_tag_editor.dart';

/// Operates on the complete in-memory collection, including unloaded pages.
/// There is deliberately no fallback to individual remote bookmark writes.
final class DemoGlobalTagEditor implements GlobalTagEditor {
  DemoGlobalTagEditor(
    this._bookmarks, {
    this._onChanged,
    this.requireReadback = false,
  });

  final Map<String, BookmarkDetail> _bookmarks;
  final void Function()? _onChanged;
  final bool requireReadback;
  final _pending = <TagEdit, Map<String, BookmarkDetail>>{};

  @override
  Future<TagEditResult> submit(TagEdit edit, {required bool merge}) async {
    if (_pending.containsKey(edit)) {
      return (
        status: TagEditStatus.uncertain,
        affected: const <String, BookmarkDetail>{},
      );
    }
    final replacement = edit.replacement;
    if (edit.source.isEmpty ||
        replacement == edit.source ||
        (replacement != null &&
            (replacement.isEmpty || RegExp(r'\s').hasMatch(replacement)))) {
      return (
        status: TagEditStatus.failed,
        affected: const <String, BookmarkDetail>{},
      );
    }
    final changes = <String, BookmarkDetail>{};
    var existing = false;
    for (final entry in _bookmarks.entries) {
      final item = entry.value;
      if (!item.isBookmarked || item.visibility != edit.visibility) continue;
      existing |= replacement != null && item.tags.contains(replacement);
      if (!item.tags.contains(edit.source)) continue;
      final tags = <String>{
        for (final tag in item.tags)
          if (tag != edit.source) tag else ?replacement,
      };
      changes[entry.key] = BookmarkDetail(
        isBookmarked: true,
        visibility: item.visibility,
        tags: tags.toList(),
        suggestedTags: item.suggestedTags,
      );
    }
    if (changes.isEmpty) {
      return (
        status: TagEditStatus.changed,
        affected: const <String, BookmarkDetail>{},
      );
    }
    if (existing && !merge) {
      return (
        status: TagEditStatus.mergeRequired,
        affected: const <String, BookmarkDetail>{},
      );
    }
    _bookmarks.addAll(changes);
    _onChanged?.call();
    if (requireReadback) {
      _pending[edit] = changes;
      return (
        status: TagEditStatus.uncertain,
        affected: const <String, BookmarkDetail>{},
      );
    }
    return (status: TagEditStatus.saved, affected: changes);
  }

  @override
  Future<TagEditResult> verify(TagEdit edit) async {
    final changes = _pending[edit];
    if (changes == null ||
        changes.entries.any((e) => _bookmarks[e.key] != e.value)) {
      return (
        status: TagEditStatus.uncertain,
        affected: const <String, BookmarkDetail>{},
      );
    }
    _pending.remove(edit);
    return (status: TagEditStatus.saved, affected: changes);
  }
}

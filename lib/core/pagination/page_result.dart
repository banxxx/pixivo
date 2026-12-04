import 'page_cursor.dart';

final class PageResult<T> {
  PageResult({required List<T> items, this.nextCursor, this.snapshotSavedAt})
    : items = List<T>.unmodifiable(items);

  final List<T> items;
  final PageCursor? nextCursor;
  final DateTime? snapshotSavedAt;
}

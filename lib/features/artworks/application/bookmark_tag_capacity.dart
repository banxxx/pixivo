import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/bookmark_visibility.dart';
import 'bookmark_controller.dart';
import 'favorites_scope.dart';

/// Read-only preflight. A later write still rechecks current detail and scope.
final bookmarkTagCapacityProvider = Provider((ref) {
  final scope = ref.watch(favoritesScopeProvider);
  return (
    Iterable<String> ids,
    String tag,
    BookmarkVisibility visibility,
  ) async {
    final full = <String>{}, unreadable = <String>{};
    bool current() => ref.mounted && ref.read(favoritesScopeProvider) == scope;
    final controller = ref.read(bookmarkControllerProvider.notifier);
    for (final id in ids.toSet()) {
      if (!current()) return TagCapacity(full, unreadable, cancelled: true);
      await controller.reconcile(id);
      if (!current()) return TagCapacity(full, unreadable, cancelled: true);
      final value = ref.read(bookmarkProvider(id));
      if (value.error != null ||
          value.needsConfirmation ||
          value.confirmedBookmarked != true ||
          value.visibility != visibility ||
          value.tags == null) {
        unreadable.add(id);
      } else if (!value.tags!.contains(tag) && value.tags!.length >= 10) {
        full.add(id);
      }
    }
    return TagCapacity(full, unreadable);
  };
});

final class TagCapacity {
  TagCapacity(
    Iterable<String> full,
    Iterable<String> unreadable, {
    this.cancelled = false,
  }) : full = Set.unmodifiable(full),
       unreadable = Set.unmodifiable(unreadable);
  final Set<String> full, unreadable;
  final bool cancelled;
}

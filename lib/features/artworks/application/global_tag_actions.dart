import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/demo_interactions.dart';
import '../../novels/application/novel_action_scope.dart';
import '../../novels/application/novel_favorites_providers.dart';
import '../../novels/application/novel_providers.dart';
import '../../novels/application/novel_tag_job.dart';
import '../domain/bookmark_visibility.dart';
import '../domain/global_tag_editor.dart';
import 'bookmark_controller.dart';
import 'bookmark_providers.dart';
import 'favorites_scope.dart';

enum TagCollection { artworks, novels }

final demoTagEditorProvider = Provider.family<GlobalTagEditor?, TagCollection>(
  (ref, collection) => null,
);

/// One instance per signed-in scope and collection. Closing an uncertain
/// submission never turns a second tap into a duplicate submission.
final globalTagActionsProvider =
    Provider.family<GlobalTagActions?, TagCollection>((ref, collection) {
      if (!ref.watch(demoInteractionsProvider)) return null;
      final user = collection == TagCollection.novels
          ? ref.watch(novelActionScopeProvider).user
          : ref.watch(favoritesScopeProvider).userId;
      if (user == null) return null;
      final editor = ref.watch(demoTagEditorProvider(collection));
      if (editor == null) return null;
      return GlobalTagActions._(ref, collection, editor);
    });

class GlobalTagActions {
  GlobalTagActions._(this._ref, this.collection, this._editor);
  final Ref _ref;
  final TagCollection collection;
  final GlobalTagEditor _editor;
  bool _busy = false;
  bool _loginPreviewed = false;
  final _pending = <BookmarkVisibility, TagEdit>{};
  TagEdit? pendingFor(BookmarkVisibility visibility) => _pending[visibility];

  void _recordPending(TagEdit edit) {
    if (_pending[edit.visibility] == edit) return;
    _pending[edit.visibility] = edit;
    _ref.notifyListeners();
  }

  bool get needsLoginPreview =>
      collection == TagCollection.novels && !_loginPreviewed;
  void completeLoginPreview() => _loginPreviewed = true;

  Future<TagEditStatus> apply(
    TagEdit edit, {
    required bool merge,
    required bool verify,
  }) async {
    final pending = pendingFor(edit.visibility);
    if (!_ref.mounted ||
        _busy ||
        needsLoginPreview ||
        (verify ? pending != edit : pending != null)) {
      return TagEditStatus.changed;
    }
    if (collection == TagCollection.novels) {
      final job = _ref.read(novelTagJobProvider);
      if (job.busy || job.unresolved) return TagEditStatus.failed;
    }
    _busy = true;
    try {
      final result = await (verify
          ? _editor.verify(edit)
          : _editor.submit(edit, merge: merge));
      if (!_ref.mounted) return TagEditStatus.changed;
      if (result.status == TagEditStatus.uncertain ||
          (verify && result.status != TagEditStatus.saved)) {
        _recordPending(edit);
        return TagEditStatus.uncertain;
      }
      if (result.status != TagEditStatus.saved) return result.status;
      if (_pending.remove(edit.visibility) != null) _ref.notifyListeners();
      if (collection == TagCollection.artworks) {
        _ref
            .read(bookmarkControllerProvider.notifier)
            .acceptTagEdits(result.affected);
        for (final id in result.affected.keys) {
          _ref.invalidate(bookmarkDetailProvider(id));
        }
      } else {
        for (final id in result.affected.keys) {
          final action = novelActionProvider((
            id: id,
            kind: NovelActionKind.bookmark,
          ));
          final state = _ref.read(action);
          if (!state.busy && !state.uncertain) _ref.invalidate(action);
        }
        _ref.read(novelRevisionProvider.notifier).changed();
        _ref.invalidate(novelFavoritesFeedProvider);
      }
      return TagEditStatus.saved;
    } catch (_) {
      if (_ref.mounted) _recordPending(edit);
      return TagEditStatus.uncertain;
    } finally {
      _busy = false;
    }
  }
}

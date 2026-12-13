import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/demo_interactions.dart';
import '../../artworks/domain/artist.dart';
import '../../auth/application/auth_providers.dart';
import 'blocking_scope.dart';

/// Null means no Block integration. An empty map is an available, empty
/// preview. This state has no connection to Mute, local rules or storage.
final demoBlocksProvider = NotifierProvider<DemoBlocks, Map<String, Artist>?>(
  DemoBlocks.new,
);

final artistBlockedProvider = Provider.autoDispose.family<bool, String?>(
  (ref, id) =>
      id != null &&
      ref.watch(
        demoBlocksProvider.select(
          (entries) => entries?.containsKey(id) == true,
        ),
      ),
);

class DemoBlocks extends Notifier<Map<String, Artist>?> {
  @override
  Map<String, Artist>? build() {
    if (!ref.watch(demoInteractionsProvider) ||
        ref.watch(currentUserIdProvider) == null) {
      return null;
    }
    ref.watch(blockingScopeProvider);
    return const {};
  }

  bool change(Artist artist, {required bool block, required Object scope}) {
    final before = state, id = artist.id;
    if (before == null ||
        id == null ||
        id.isEmpty ||
        id == ref.read(currentUserIdProvider) ||
        scope != ref.read(blockingScopeProvider) ||
        before.containsKey(id) == block) {
      return false;
    }
    final next = {...before};
    if (block) {
      next[id] = artist;
    } else {
      next.remove(id);
    }
    state = Map.unmodifiable(next);
    return true;
  }
}

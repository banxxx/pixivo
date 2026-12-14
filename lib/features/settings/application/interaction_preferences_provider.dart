import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../artworks/application/artwork_account_scope.dart';
import '../../artworks/domain/bookmark_visibility.dart';
import '../domain/interaction_preferences.dart';
import 'app_preferences_provider.dart';
import 'bookmark_preferences.dart';

final interactionPreferencesProvider = Provider<InteractionPreferences>(
  (ref) => ref.watch(appPreferencesProvider.select((s) => s.value.interaction)),
);

final effectiveBookmarkVisibilityProvider = Provider<BookmarkVisibility?>(
  (ref) => switch (ref.watch(interactionPreferencesProvider).bookmarkRange) {
    DefaultBookmarkRange.public => BookmarkVisibility.public,
    DefaultBookmarkRange.private => BookmarkVisibility.private,
    DefaultBookmarkRange.lastUsed =>
      ref.watch(bookmarkPreferencesProvider).visibility,
  },
);

final interactionHapticsProvider = Provider<InteractionHaptics?>((ref) => null);

Future<void> _impact(InteractionHaptics? adapter) async {
  try {
    await adapter?.lightImpact();
  } catch (_) {
    // A platform without haptics must not interrupt the confirmed action.
  }
}

void notifyLikeAdded(WidgetRef ref) {
  if (ref.read(interactionPreferencesProvider).likeHaptics) {
    unawaited(_impact(ref.read(interactionHapticsProvider)));
  }
}

final bookmarkFeedbackProvider = NotifierProvider<BookmarkFeedback, int>(
  BookmarkFeedback.new,
);

class BookmarkFeedback extends Notifier<int> {
  BookmarkVisibility? lastVisibility;
  @override
  int build() {
    ref.watch(artworkAccountScopeProvider);
    lastVisibility = null;
    return 0;
  }

  void confirmedAddition({BookmarkVisibility? visibility}) {
    final p = ref.read(interactionPreferencesProvider);
    if (p.bookmarkHaptics) {
      unawaited(_impact(ref.read(interactionHapticsProvider)));
    }
    if (p.bookmarkNotice) {
      lastVisibility = visibility;
      state++;
    }
  }
}

final lastHomeRepositoryProvider = Provider<LastHomeRepository?>((ref) => null);
final lastHomeProvider =
    NotifierProvider<LastHomeController, AsyncValue<StartupDestination>>(
      LastHomeController.new,
    );

class LastHomeController extends Notifier<AsyncValue<StartupDestination>> {
  int _generation = 0;
  Future<void> _tail = Future.value();
  StartupDestination? _desired;
  StartupDestination? _persisted;
  int _pendingWrites = 0;
  bool _restoring = false;
  @override
  AsyncValue<StartupDestination> build() {
    final repository = ref.watch(lastHomeRepositoryProvider);
    final generation = ++_generation;
    _desired = null;
    _persisted = null;
    _pendingWrites = 0;
    _restoring = repository != null;
    ref.onDispose(() => _generation++);
    if (repository == null) {
      return const AsyncData(StartupDestination.recommended);
    }
    scheduleMicrotask(() async {
      StartupDestination value;
      try {
        value = await repository.read() ?? StartupDestination.recommended;
      } catch (_) {
        value = StartupDestination.recommended;
      }
      if (!ref.mounted || generation != _generation) return;
      _restoring = false;
      _persisted = value;
      state = AsyncData(value);
      final desired = _desired;
      if (desired != null) remember(desired.location);
    });
    return const AsyncLoading();
  }

  void remember(String location) {
    final value = StartupDestination.fromRoot(Uri.parse(location));
    if (value == null) return;
    _desired = value;
    if (_restoring) return;
    if (state.asData?.value == value &&
        (_pendingWrites > 0 || _persisted == value)) {
      return;
    }
    state = AsyncData(value);
    final repository = ref.read(lastHomeRepositoryProvider);
    final generation = _generation;
    _pendingWrites++;
    _tail = _tail.then((_) async {
      if (!ref.mounted || generation != _generation) return;
      try {
        await repository?.write(value);
        if (ref.mounted && generation == _generation) _persisted = value;
      } catch (_) {
        /* Next visit retries. */
      } finally {
        if (ref.mounted && generation == _generation) _pendingWrites--;
      }
    });
  }
}

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../artworks/application/artwork_account_scope.dart';
import '../../artworks/domain/bookmark_visibility.dart';
import '../domain/bookmark_preferences_repository.dart';

/// Isolated previews use memory. The application supplies persistent storage.
final bookmarkPreferencesRepositoryProvider =
    Provider<BookmarkPreferencesRepository?>((ref) => null);

enum BookmarkPreferencesFailure { restore, save }

final class BookmarkPreferencesState {
  const BookmarkPreferencesState({
    this.visibility,
    this.isRestoring = false,
    this.isSaving = false,
    this.failure,
  });

  final BookmarkVisibility? visibility;
  final bool isRestoring;
  final bool isSaving;
  final BookmarkPreferencesFailure? failure;
}

final bookmarkPreferencesProvider =
    NotifierProvider<BookmarkPreferencesController, BookmarkPreferencesState>(
      BookmarkPreferencesController.new,
    );

final class BookmarkPreferencesController
    extends Notifier<BookmarkPreferencesState> {
  BookmarkPreferencesRepository? _repository;
  late ArtworkAccountScope _scope;
  int _generation = 0;
  int _revision = 0;
  BookmarkVisibility? _persisted;
  BookmarkVisibility? _desired;
  bool _restoring = false;
  bool _writing = false;
  Completer<void>? _pendingSave;

  @override
  BookmarkPreferencesState build() {
    final repository = ref.watch(bookmarkPreferencesRepositoryProvider);
    _repository = repository;
    _scope = ref.watch(artworkAccountScopeProvider);
    final scope = _scope;
    final generation = ++_generation;
    _revision = 0;
    _persisted = null;
    _desired = null;
    _restoring = repository != null;
    _writing = false;
    _pendingSave = null;
    ref.onDispose(() {
      _generation++;
      _complete();
    });
    if (repository != null) {
      scheduleMicrotask(() {
        if (_isCurrent(generation, scope)) {
          unawaited(_restore(repository, generation, scope));
        }
      });
    }
    return BookmarkPreferencesState(isRestoring: _restoring);
  }

  Future<void> setVisibility(BookmarkVisibility visibility) {
    if (!ref.mounted) return Future.value();
    _revision++;
    final repository = _repository;
    if (repository == null) {
      _persisted = visibility;
      state = BookmarkPreferencesState(visibility: visibility);
      return Future.value();
    }
    _desired = visibility;
    _pendingSave ??= Completer<void>();
    final completion = _pendingSave!.future;
    state = BookmarkPreferencesState(
      visibility: visibility,
      isRestoring: _restoring,
      isSaving: true,
    );
    unawaited(_flush(repository, _generation, _scope));
    return completion;
  }

  Future<void> _restore(
    BookmarkPreferencesRepository repository,
    int generation,
    ArtworkAccountScope scope,
  ) async {
    BookmarkPreferencesFailure? failure;
    BookmarkVisibility? restored;
    try {
      restored = await repository.readVisibility(scope.accountScope);
    } catch (_) {
      failure = BookmarkPreferencesFailure.restore;
    }
    if (!_isCurrent(generation, scope)) return;
    _persisted = restored;
    _restoring = false;
    state = BookmarkPreferencesState(
      visibility: _revision == 0 ? restored : state.visibility,
      isSaving: _desired != null,
      failure: _desired == null ? failure : null,
    );
    await _flush(repository, generation, scope);
  }

  Future<void> _flush(
    BookmarkPreferencesRepository repository,
    int generation,
    ArtworkAccountScope scope,
  ) async {
    if (!_isCurrent(generation, scope) ||
        _restoring ||
        _writing ||
        _desired == null) {
      return;
    }
    _writing = true;
    try {
      while (_isCurrent(generation, scope) && _desired != null) {
        final desired = _desired!;
        final revision = _revision;
        _desired = null;
        try {
          await repository.writeVisibility(scope.accountScope, desired);
          if (!_isCurrent(generation, scope)) return;
          _persisted = desired;
          if (revision == _revision) {
            state = BookmarkPreferencesState(visibility: desired);
          }
        } catch (_) {
          if (!_isCurrent(generation, scope)) return;
          if (revision == _revision) {
            state = BookmarkPreferencesState(
              visibility: _persisted,
              failure: BookmarkPreferencesFailure.save,
            );
          }
        }
      }
    } finally {
      if (_isCurrent(generation, scope)) {
        _writing = false;
        _complete();
      }
    }
  }

  bool _isCurrent(int generation, ArtworkAccountScope scope) =>
      ref.mounted &&
      generation == _generation &&
      scope == ref.read(artworkAccountScopeProvider) &&
      identical(_repository, ref.read(bookmarkPreferencesRepositoryProvider));

  void _complete() {
    final completion = _pendingSave;
    _pendingSave = null;
    if (completion != null && !completion.isCompleted) completion.complete();
  }
}

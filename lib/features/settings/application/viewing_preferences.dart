import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/viewing_preferences_repository.dart';

/// Null selects the existing in-memory mode for isolated previews and tests.
/// The application composition supplies its persistent implementation.
final viewingPreferencesRepositoryProvider =
    Provider<ViewingPreferencesRepository?>((ref) => null);

enum ViewingPreferencesFailure { restore, save }

final class ViewingPreferencesState {
  const ViewingPreferencesState({
    this.immersiveArtwork = true,
    this.isRestoring = false,
    this.isSaving = false,
    this.failure,
  });

  final bool immersiveArtwork;
  final bool isRestoring;
  final bool isSaving;
  final ViewingPreferencesFailure? failure;
}

final viewingPreferencesProvider =
    NotifierProvider<ViewingPreferencesController, ViewingPreferencesState>(
      ViewingPreferencesController.new,
    );

final immersiveArtworkProvider = NotifierProvider<ImmersiveArtwork, bool>(
  ImmersiveArtwork.new,
);

/// Preserves the boolean interface used by picture pages.
class ImmersiveArtwork extends Notifier<bool> {
  @override
  bool build() => ref.watch(
    viewingPreferencesProvider.select((value) => value.immersiveArtwork),
  );

  Future<void> setEnabled(bool enabled) =>
      ref.read(viewingPreferencesProvider.notifier).setEnabled(enabled);
}

final class ViewingPreferencesController
    extends Notifier<ViewingPreferencesState> {
  ViewingPreferencesRepository? _repository;
  int _generation = 0;
  int _revision = 0;
  bool _persisted = true;
  bool _restoring = false;
  bool _writing = false;
  bool? _desired;
  Completer<void>? _pendingSave;

  @override
  ViewingPreferencesState build() {
    final repository = ref.watch(viewingPreferencesRepositoryProvider);
    _repository = repository;
    final generation = ++_generation;
    _revision = 0;
    _persisted = true;
    _restoring = repository != null;
    _writing = false;
    _desired = null;
    _pendingSave = null;
    ref.onDispose(() {
      _generation++;
      _completeSave();
    });
    if (repository != null) {
      scheduleMicrotask(() {
        if (_isCurrent(generation)) {
          unawaited(_restore(repository, generation));
        }
      });
    }
    return ViewingPreferencesState(isRestoring: _restoring);
  }

  Future<void> setEnabled(bool enabled) {
    if (!ref.mounted) return Future.value();
    _revision++;
    final repository = _repository;
    if (repository == null) {
      _persisted = enabled;
      state = ViewingPreferencesState(immersiveArtwork: enabled);
      return Future.value();
    }

    _desired = enabled;
    _pendingSave ??= Completer<void>();
    final completion = _pendingSave!.future;
    state = ViewingPreferencesState(
      immersiveArtwork: enabled,
      isRestoring: _restoring,
      isSaving: true,
    );
    unawaited(_flush(repository, _generation));
    return completion;
  }

  Future<void> _restore(
    ViewingPreferencesRepository repository,
    int generation,
  ) async {
    ViewingPreferencesFailure? failure;
    var restored = true;
    try {
      restored = await repository.readImmersiveArtwork() ?? true;
    } catch (_) {
      failure = ViewingPreferencesFailure.restore;
    }
    if (!_isCurrent(generation)) return;
    _persisted = restored;
    _restoring = false;
    state = ViewingPreferencesState(
      immersiveArtwork: _revision == 0 ? restored : state.immersiveArtwork,
      isSaving: _desired != null,
      failure: _desired == null ? failure : null,
    );
    await _flush(repository, generation);
  }

  Future<void> _flush(
    ViewingPreferencesRepository repository,
    int generation,
  ) async {
    if (!_isCurrent(generation) || _restoring || _writing || _desired == null) {
      return;
    }
    _writing = true;
    try {
      while (_isCurrent(generation) && _desired != null) {
        final value = _desired!;
        final revision = _revision;
        _desired = null;
        try {
          await repository.writeImmersiveArtwork(value);
          if (!_isCurrent(generation)) return;
          _persisted = value;
          if (revision == _revision) {
            state = ViewingPreferencesState(immersiveArtwork: value);
          }
        } catch (_) {
          if (!_isCurrent(generation)) return;
          // A failure for an older intent cannot roll back a newer selection.
          if (revision == _revision) {
            state = ViewingPreferencesState(
              immersiveArtwork: _persisted,
              failure: ViewingPreferencesFailure.save,
            );
          }
        }
      }
    } finally {
      if (_isCurrent(generation)) {
        _writing = false;
        _completeSave();
      }
    }
  }

  bool _isCurrent(int generation) =>
      ref.mounted &&
      generation == _generation &&
      identical(_repository, ref.read(viewingPreferencesRepositoryProvider));

  void _completeSave() {
    final completion = _pendingSave;
    _pendingSave = null;
    if (completion != null && !completion.isCompleted) completion.complete();
  }
}

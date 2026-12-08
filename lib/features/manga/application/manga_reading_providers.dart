import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/errors/app_failure.dart';
import '../../artworks/application/artwork_account_scope.dart';
import '../../auth/application/auth_providers.dart';
import '../../history/application/local_storage_providers.dart';
import '../data/stored_manga_reading_repository.dart';
import '../domain/manga_reading.dart';

final mangaReadingRepositoryProvider = Provider<MangaReadingRepository>(
  (ref) => StoredMangaReadingRepository(ref.watch(localStorageSessionProvider)),
);
final mangaReadingProvider =
    NotifierProvider<MangaReadingController, MangaReadingState>(
      MangaReadingController.new,
    );

final class MangaReadingState {
  const MangaReadingState({
    this.library,
    this.isLoading = false,
    this.failure,
    this.unsavedIds = const {},
  });
  final MangaReadingLibrary? library;
  final bool isLoading;
  final AppFailure? failure;
  final Set<String> unsavedIds;
}

final class MangaReadingController extends Notifier<MangaReadingState> {
  int _generation = 0;
  Future<void> _tail = Future.value();
  @override
  MangaReadingState build() {
    final repository = ref.watch(mangaReadingRepositoryProvider);
    ref.watch(artworkAccountScopeProvider);
    ref.watch(currentUserIdProvider);
    final generation = ++_generation;
    _tail = Future.value();
    ref.onDispose(() => _generation++);
    scheduleMicrotask(() async {
      try {
        final library = await repository.read().timeout(
          const Duration(seconds: 20),
        );
        if (_current(generation)) state = MangaReadingState(library: library);
      } catch (error) {
        if (_current(generation)) {
          state = MangaReadingState(failure: _failure(error));
        }
      }
    });
    return const MangaReadingState(isLoading: true);
  }

  Future<bool> _enqueue(
    Future<void> Function(MangaReadingRepository repository) action, {
    bool Function()? isCurrent,
  }) {
    final generation = _generation;
    final repository = ref.read(mangaReadingRepositoryProvider);
    final result = _tail.then((_) async {
      if (!_current(generation) ||
          state.library == null ||
          isCurrent?.call() == false) {
        return false;
      }
      try {
        await action(repository);
        return _current(generation) && isCurrent?.call() != false;
      } catch (error) {
        if (_current(generation) && isCurrent?.call() != false) {
          state = MangaReadingState(
            library: state.library,
            failure: _failure(error),
            unsavedIds: state.unsavedIds,
          );
        }
        return false;
      }
    });
    _tail = result.then((_) {});
    return result;
  }

  Future<bool> record(
    MangaReadingProgress value, {
    bool Function()? isCurrent,
  }) => _enqueue((repository) async {
    final generation = _generation;
    final library = state.library!;
    if (!library.preferences.rememberPosition) return;
    final entries = [
      value,
      ...library.entries.where((entry) => entry.artwork.id != value.artwork.id),
    ].take(200).toList();
    state = MangaReadingState(
      library: MangaReadingLibrary(
        preferences: library.preferences,
        entries: entries,
      ),
      unsavedIds: {...state.unsavedIds, value.artwork.id},
    );
    await repository.saveProgress(value);
    if (_current(generation) && isCurrent?.call() != false) {
      state = MangaReadingState(
        library: state.library,
        unsavedIds: {...state.unsavedIds}..remove(value.artwork.id),
      );
    }
  }, isCurrent: isCurrent);

  Future<bool> savePreferences(
    MangaReadingPreferences preferences, {
    bool Function()? isCurrent,
  }) => _enqueue((repository) async {
    if (isCurrent?.call() == false) return;
    final generation = _generation;
    await repository.savePreferences(preferences);
    if (_current(generation) && isCurrent?.call() != false) {
      state = MangaReadingState(
        library: MangaReadingLibrary(
          preferences: preferences,
          entries: state.library!.entries,
        ),
        unsavedIds: state.unsavedIds,
      );
    }
  }, isCurrent: isCurrent);

  Future<bool> remove(String artworkId) => _enqueue((repository) async {
    final generation = _generation;
    await repository.removeProgress(artworkId);
    if (_current(generation)) {
      state = MangaReadingState(
        library: MangaReadingLibrary(
          preferences: state.library!.preferences,
          entries: state.library!.entries
              .where((entry) => entry.artwork.id != artworkId)
              .toList(),
        ),
        unsavedIds: {...state.unsavedIds}..remove(artworkId),
      );
    }
  });

  bool _current(int generation) => ref.mounted && generation == _generation;
}

AppFailure _failure(Object error) => error is AppFailure
    ? error
    : AppFailure(
        error is TimeoutException
            ? AppFailureKind.timeout
            : AppFailureKind.storage,
      );

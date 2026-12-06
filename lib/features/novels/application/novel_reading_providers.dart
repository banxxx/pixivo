import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/errors/app_failure.dart';
import '../../artworks/application/artwork_account_scope.dart';
import '../../history/application/local_storage_providers.dart';
import '../data/stored_novel_reading_repository.dart';
import '../domain/novel_reading.dart';

final novelReadingRepositoryProvider = Provider<NovelReadingRepository>(
  (ref) => StoredNovelReadingRepository(ref.watch(localStorageSessionProvider)),
);
final novelReadingProvider =
    NotifierProvider<NovelReadingController, NovelReadingState>(
      NovelReadingController.new,
    );

final class NovelReadingState {
  const NovelReadingState({
    this.library,
    this.isLoading = false,
    this.failure,
    this.unsavedIds = const {},
  });
  final NovelLibrary? library;
  final bool isLoading;
  final AppFailure? failure;
  final Set<String> unsavedIds;
}

final class NovelReadingController extends Notifier<NovelReadingState> {
  int _generation = 0;
  Future<void> _tail = Future.value();
  @override
  NovelReadingState build() {
    final repository = ref.watch(novelReadingRepositoryProvider);
    ref.watch(artworkAccountScopeProvider);
    final generation = ++_generation;
    _tail = Future.value();
    ref.onDispose(() => _generation++);
    scheduleMicrotask(() async {
      try {
        final library = await repository.read();
        if (_current(generation)) state = NovelReadingState(library: library);
      } catch (error) {
        if (_current(generation)) {
          state = NovelReadingState(failure: _failure(error));
        }
      }
    });
    return const NovelReadingState(isLoading: true);
  }

  Future<bool> _enqueue(
    Future<void> Function(NovelReadingRepository repository) action,
  ) {
    final generation = _generation;
    final repository = ref.read(novelReadingRepositoryProvider);
    final result = _tail.then((_) async {
      if (!_current(generation) || state.library == null) return false;
      try {
        await action(repository);
        return _current(generation);
      } catch (error) {
        if (_current(generation)) {
          state = NovelReadingState(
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

  Future<bool> record(NovelProgress value) => _enqueue((repository) async {
    final generation = _generation;
    final library = state.library!;
    final entries = [
      value,
      ...library.entries.where((entry) => entry.novel.id != value.novel.id),
    ].take(200).toList();
    state = NovelReadingState(
      library: NovelLibrary(preferences: library.preferences, entries: entries),
      unsavedIds: {...state.unsavedIds, value.novel.id},
    );
    await repository.saveProgress(value);
    if (_current(generation)) {
      state = NovelReadingState(
        library: state.library,
        unsavedIds: {...state.unsavedIds}..remove(value.novel.id),
      );
    }
  });

  Future<bool> savePreferences(NovelReadingPreferences preferences) =>
      _enqueue((repository) async {
        final generation = _generation;
        await repository.savePreferences(preferences);
        if (_current(generation)) {
          state = NovelReadingState(
            library: NovelLibrary(
              preferences: preferences,
              entries: state.library!.entries,
            ),
            unsavedIds: state.unsavedIds,
          );
        }
      });

  Future<bool> remove(String novelId) => _enqueue((repository) async {
    final generation = _generation;
    await repository.removeProgress(novelId);
    if (_current(generation)) {
      state = NovelReadingState(
        library: NovelLibrary(
          preferences: state.library!.preferences,
          entries: state.library!.entries
              .where((entry) => entry.novel.id != novelId)
              .toList(),
        ),
        unsavedIds: {...state.unsavedIds}..remove(novelId),
      );
    }
  });

  bool _current(int generation) => ref.mounted && generation == _generation;
}

AppFailure _failure(Object error) =>
    error is AppFailure ? error : const AppFailure(AppFailureKind.storage);

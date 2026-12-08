import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/errors/app_failure.dart';
import '../../artworks/application/artwork_account_scope.dart';
import '../../auth/application/auth_providers.dart';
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
    this.loadFailure,
    this.preferencesFailure,
    this.progressFailures = const {},
    this.unsavedIds = const {},
    this.unsavedPreferences = false,
  });
  final NovelLibrary? library;
  final bool isLoading, unsavedPreferences;
  final AppFailure? loadFailure, preferencesFailure;
  final Map<String, AppFailure> progressFailures;
  final Set<String> unsavedIds;
  AppFailure? get failure =>
      loadFailure ?? preferencesFailure ?? progressFailures.values.firstOrNull;
}

final class NovelReadingController extends Notifier<NovelReadingState> {
  int _generation = 0;
  Future<void> _tail = Future.value();
  @override
  NovelReadingState build() {
    final repository = ref.watch(novelReadingRepositoryProvider);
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
        if (_current(generation)) state = NovelReadingState(library: library);
      } catch (error) {
        if (_current(generation)) {
          state = NovelReadingState(loadFailure: _failure(error));
        }
      }
    });
    return const NovelReadingState(isLoading: true);
  }

  Future<bool> _enqueue(
    Future<void> Function(NovelReadingRepository, int) action,
  ) {
    final generation = _generation;
    final repository = ref.read(novelReadingRepositoryProvider);
    final account = ref.read(artworkAccountScopeProvider);
    final user = ref.read(currentUserIdProvider);
    bool current() =>
        _current(generation) &&
        identical(repository, ref.read(novelReadingRepositoryProvider)) &&
        account == ref.read(artworkAccountScopeProvider) &&
        user == ref.read(currentUserIdProvider);
    final result = _tail.then((_) async {
      if (!current() || state.library == null) return false;
      try {
        await action(repository, generation);
        return current();
      } catch (_) {
        return false;
      }
    });
    _tail = result.then((_) {});
    return result;
  }

  Future<bool> record(NovelProgress value) {
    final library = state.library;
    if (library == null) return Future.value(false);
    _update(
      library: NovelLibrary(
        preferences: library.preferences,
        entries: [
          value,
          ...library.entries.where((e) => e.novel.id != value.novel.id),
        ].take(200).toList(),
      ),
      unsavedIds: {...state.unsavedIds, value.novel.id},
    );
    return _enqueue((repository, generation) async {
      try {
        await repository.saveProgress(value);
        if (_current(generation) &&
            identical(state.library?.forNovel(value.novel.id), value)) {
          _update(
            unsavedIds: {...state.unsavedIds}..remove(value.novel.id),
            progressFailures: {...state.progressFailures}
              ..remove(value.novel.id),
          );
        }
      } catch (error) {
        if (_current(generation)) {
          _update(
            progressFailures: {
              ...state.progressFailures,
              value.novel.id: _failure(error),
            },
          );
        }
        rethrow;
      }
    });
  }

  Future<bool> savePreferences(NovelReadingPreferences preferences) {
    final library = state.library;
    if (library == null) return Future.value(false);
    if (!preferences.fontSize.isFinite ||
        preferences.fontSize < 14 ||
        preferences.fontSize > 32 ||
        !preferences.lineHeight.isFinite ||
        preferences.lineHeight < 1.6 ||
        preferences.lineHeight > 2.2) {
      return Future.value(false);
    }
    _update(
      library: NovelLibrary(preferences: preferences, entries: library.entries),
      unsavedPreferences: true,
    );
    return _enqueue((repository, generation) async {
      try {
        await repository.savePreferences(preferences);
        if (_current(generation) &&
            identical(state.library?.preferences, preferences)) {
          _update(unsavedPreferences: false, clearPreferencesFailure: true);
        }
      } catch (error) {
        if (_current(generation)) _update(preferencesFailure: _failure(error));
        rethrow;
      }
    });
  }

  Future<bool> retryPreferences() => state.library == null
      ? Future.value(false)
      : savePreferences(state.library!.preferences);

  Future<bool> remove(String novelId) =>
      _enqueue((repository, generation) async {
        try {
          await repository.removeProgress(novelId);
          if (_current(generation)) {
            _update(
              library: NovelLibrary(
                preferences: state.library!.preferences,
                entries: state.library!.entries
                    .where((e) => e.novel.id != novelId)
                    .toList(),
              ),
              unsavedIds: {...state.unsavedIds}..remove(novelId),
              progressFailures: {...state.progressFailures}..remove(novelId),
            );
          }
        } catch (error) {
          if (_current(generation)) {
            _update(
              progressFailures: {
                ...state.progressFailures,
                novelId: _failure(error),
              },
            );
          }
          rethrow;
        }
      });

  void _update({
    NovelLibrary? library,
    Set<String>? unsavedIds,
    bool? unsavedPreferences,
    AppFailure? preferencesFailure,
    bool clearPreferencesFailure = false,
    Map<String, AppFailure>? progressFailures,
  }) {
    state = NovelReadingState(
      library: library ?? state.library,
      unsavedIds: unsavedIds ?? state.unsavedIds,
      unsavedPreferences: unsavedPreferences ?? state.unsavedPreferences,
      preferencesFailure: clearPreferencesFailure
          ? null
          : preferencesFailure ?? state.preferencesFailure,
      progressFailures: progressFailures ?? state.progressFailures,
    );
  }

  bool _current(int generation) => ref.mounted && generation == _generation;
}

AppFailure _failure(Object error) => error is AppFailure
    ? error
    : AppFailure(
        error is TimeoutException
            ? AppFailureKind.timeout
            : AppFailureKind.storage,
      );

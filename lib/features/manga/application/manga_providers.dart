import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/errors/app_failure.dart';
import '../../../core/network/cancellation_signal.dart';
import '../../../core/pagination/page_cursor.dart';
import '../../../core/pagination/page_list_controller.dart';
import '../../../core/pagination/page_list_state.dart';
import '../../artworks/application/artwork_account_scope.dart';
import '../../auth/application/auth_providers.dart';
import '../data/demo_manga_repository.dart';
import '../domain/manga_repository.dart';

final mangaRepositoryProvider = Provider<MangaRepository>(
  (ref) => DemoMangaRepository(),
);
final mangaSeriesProvider = NotifierProvider.autoDispose
    .family<MangaSeriesController, MangaSeriesState, String>(
      MangaSeriesController.new,
    );
final mangaWatchlistProvider =
    NotifierProvider<MangaWatchlistController, PageListState<MangaWatchEntry>>(
      MangaWatchlistController.new,
    );
final artistMangaSeriesProvider = NotifierProvider.autoDispose
    .family<ArtistMangaSeriesController, PageListState<MangaSeries>, String>(
      ArtistMangaSeriesController.new,
    );

final class ArtistMangaSeriesController
    extends PageListController<MangaSeries> {
  ArtistMangaSeriesController(this.artistId);
  final String artistId;
  @override
  PageListState<MangaSeries> build() {
    final repository = ref.watch(mangaRepositoryProvider);
    final scope = ref.watch(artworkAccountScopeProvider);
    return initialize(
      identity: (repository, scope, artistId),
      readIdentity: () => (
        ref.read(mangaRepositoryProvider),
        ref.read(artworkAccountScopeProvider),
        artistId,
      ),
      loadPage: ({cursor, cancellation}) => repository.fetchArtistSeries(
        artistId,
        cursor: cursor,
        cancellation: cancellation,
      ),
      itemId: (entry) => entry.id,
    );
  }
}

final mangaWatchProvider =
    NotifierProvider.family<MangaWatchController, MangaWatchState, String>(
      MangaWatchController.new,
    );
final _watchRevisionProvider = NotifierProvider<_WatchRevision, int>(
  _WatchRevision.new,
);

class _WatchRevision extends Notifier<int> {
  @override
  int build() => 0;
  void changed() => state++;
}

final class MangaSeriesState {
  const MangaSeriesState({
    this.series,
    this.chapters = const [],
    this.nextCursor,
    this.isLoading = false,
    this.isAppending = false,
    this.failure,
    this.cursorLoop = false,
    this.failureFromAppend = false,
  });
  final MangaSeries? series;
  final List<MangaChapter> chapters;
  final PageCursor? nextCursor;
  final bool isLoading;
  final bool isAppending;
  final AppFailure? failure;
  final bool cursorLoop;
  final bool failureFromAppend;
}

final class MangaSeriesController extends Notifier<MangaSeriesState> {
  MangaSeriesController(this.id);
  final String id;
  int _generation = 0;
  CancellationSignal? _request;
  final _consumed = <PageCursor>{};
  @override
  MangaSeriesState build() {
    ref.watch(mangaRepositoryProvider);
    ref.watch(artworkAccountScopeProvider);
    ref.watch(currentUserIdProvider);
    final generation = ++_generation;
    _request?.cancel();
    _consumed.clear();
    ref.onDispose(() {
      _generation++;
      _request?.cancel();
    });
    scheduleMicrotask(() {
      if (_current(generation)) unawaited(refresh());
    });
    return const MangaSeriesState(isLoading: true);
  }

  Future<void> refresh() => _load(false);
  Future<void> loadMore() async {
    if (state.isLoading ||
        state.isAppending ||
        state.nextCursor == null ||
        state.cursorLoop) {
      return;
    }
    await _load(true);
  }

  Future<void> _load(bool append) async {
    final previous = state;
    final generation = ++_generation;
    _request?.cancel();
    final cancellation = _request = CancellationSignal();
    final repository = ref.read(mangaRepositoryProvider);
    state = MangaSeriesState(
      series: previous.series,
      chapters: previous.chapters,
      nextCursor: previous.nextCursor,
      isLoading: !append,
      isAppending: append,
    );
    try {
      final page = await repository.fetchSeries(
        id,
        cursor: append ? previous.nextCursor : null,
        cancellation: cancellation,
      );
      if (!_current(generation)) return;
      if (!append) _consumed.clear();
      if (append && previous.nextCursor != null) {
        _consumed.add(previous.nextCursor!);
      }
      final loop =
          page.chapters.nextCursor != null &&
          _consumed.contains(page.chapters.nextCursor);
      final seen = <String>{};
      final chapters = [
        for (final chapter in [
          ...(append ? previous.chapters : <MangaChapter>[]),
          ...page.chapters.items,
        ])
          if (seen.add(chapter.id)) chapter,
      ];
      state = MangaSeriesState(
        series: append ? previous.series ?? page.series : page.series,
        chapters: List.unmodifiable(chapters),
        nextCursor: loop ? null : page.chapters.nextCursor,
        cursorLoop: loop,
      );
    } catch (error) {
      if (_current(generation)) {
        final failure = _failure(error);
        final unavailable =
            !append &&
            (failure.kind == AppFailureKind.permissionDenied ||
                failure.kind == AppFailureKind.notFound);
        state = MangaSeriesState(
          series: unavailable ? null : previous.series,
          chapters: unavailable ? const [] : previous.chapters,
          nextCursor: unavailable ? null : previous.nextCursor,
          failure: failure,
          failureFromAppend: append,
        );
      }
    }
  }

  bool _current(int generation) => ref.mounted && generation == _generation;
}

final class MangaWatchlistController
    extends PageListController<MangaWatchEntry> {
  @override
  PageListState<MangaWatchEntry> build() {
    final repository = ref.watch(mangaRepositoryProvider);
    final scope = ref.watch(artworkAccountScopeProvider);
    final revision = ref.watch(_watchRevisionProvider);
    final user = ref.watch(currentUserIdProvider);
    if (user == null) return PageListState(hasLoaded: true);
    return initialize(
      identity: (repository, scope, revision, user),
      readIdentity: () => (
        ref.read(mangaRepositoryProvider),
        ref.read(artworkAccountScopeProvider),
        ref.read(_watchRevisionProvider),
        ref.read(currentUserIdProvider),
      ),
      loadPage: repository.fetchWatchlist,
      itemId: (entry) => entry.id,
    );
  }
}

final class MangaWatchState {
  const MangaWatchState({
    this.watching,
    this.isBusy = false,
    this.needsVerification = false,
    this.failure,
  });
  final bool? watching;
  final bool isBusy;
  final bool needsVerification;
  final AppFailure? failure;
}

final class MangaWatchController extends Notifier<MangaWatchState> {
  MangaWatchController(this.id);
  final String id;
  int _generation = 0;
  CancellationSignal? _request;
  @override
  MangaWatchState build() {
    ref.watch(mangaRepositoryProvider);
    ref.watch(artworkAccountScopeProvider);
    final user = ref.watch(currentUserIdProvider);
    final generation = ++_generation;
    _request?.cancel();
    ref.onDispose(() {
      _generation++;
      _request?.cancel();
    });
    if (user != null) {
      scheduleMicrotask(() {
        if (_current(generation)) unawaited(_perform(null));
      });
    }
    return MangaWatchState(isBusy: user != null);
  }

  Future<void> verify() async {
    if (state.isBusy || ref.read(currentUserIdProvider) == null) return;
    await _perform(null);
  }

  Future<bool> setWatching(bool desired) async {
    if (state.isBusy ||
        state.needsVerification ||
        state.watching == null ||
        ref.read(currentUserIdProvider) == null) {
      return false;
    }
    if (desired == state.watching) return true;
    return _perform(desired);
  }

  Future<bool> _perform(bool? desired) async {
    final before = state;
    final generation = ++_generation;
    _request?.cancel();
    final cancellation = _request = CancellationSignal();
    final repository = ref.read(mangaRepositoryProvider);
    state = MangaWatchState(
      watching: before.watching,
      isBusy: true,
      needsVerification: before.needsVerification,
    );
    Object? writeError;
    if (desired != null) {
      try {
        await repository.setWatching(id, desired, cancellation: cancellation);
      } catch (error) {
        writeError = error;
      }
    }
    if (!_current(generation)) return false;
    try {
      final page = await repository.fetchSeries(id, cancellation: cancellation);
      if (!_current(generation)) return false;
      final actual = page.series.watchlistAdded;
      if (actual == null) throw const AppFailure(AppFailureKind.invalidData);
      final matches = desired == null || actual == desired;
      state = MangaWatchState(
        watching: actual,
        failure: matches
            ? null
            : _failure(
                writeError ?? const AppFailure(AppFailureKind.invalidData),
              ),
      );
      if (desired != null || before.needsVerification) {
        ref.read(_watchRevisionProvider.notifier).changed();
      }
      return matches;
    } catch (error) {
      if (_current(generation)) {
        state = MangaWatchState(
          watching: before.watching,
          needsVerification: desired != null || before.needsVerification,
          failure: _failure(error),
        );
      }
      return false;
    }
  }

  bool _current(int generation) => ref.mounted && generation == _generation;
}

AppFailure _failure(Object error) =>
    error is AppFailure ? error : const AppFailure(AppFailureKind.unknown);

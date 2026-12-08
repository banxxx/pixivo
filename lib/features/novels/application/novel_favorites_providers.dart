import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/errors/app_failure.dart';
import '../../../core/network/cancellation_signal.dart';
import '../../../core/pagination/page_list_controller.dart';
import '../../../core/pagination/page_list_state.dart';
import '../../artworks/domain/bookmark_tag.dart';
import '../../artworks/domain/bookmark_visibility.dart';
import '../domain/novel.dart';
import 'novel_action_scope.dart';
import 'novel_providers.dart';

Future<T> favoriteBounded<T>(
  Future<T> request,
  CancellationSignal? signal,
) async {
  try {
    return await request.timeout(const Duration(seconds: 20));
  } on TimeoutException {
    signal?.cancel();
    throw const AppFailure(AppFailureKind.timeout);
  }
}

bool favoriteRevoked(AppFailure? error) => {
  AppFailureKind.authenticationRequired,
  AppFailureKind.permissionDenied,
  AppFailureKind.notFound,
}.contains(error?.kind);

final novelFavoriteEditorProvider = Provider.autoDispose<NovelFavoriteEditor>(
  (ref) => NovelFavoriteEditor(ref, ref.watch(novelActionScopeProvider)),
);

/// Re-read permissions before opening a draft from a possibly stale list row.
class NovelFavoriteEditor {
  NovelFavoriteEditor(this.ref, this.scope) {
    ref.onDispose(() => _request?.cancel());
  }
  final Ref ref;
  final NovelActionScope scope;
  CancellationSignal? _request;

  Future<Novel> prepare(Novel novel) async {
    _request?.cancel();
    final request = _request = CancellationSignal();
    if (scope.user == null || ref.read(novelGateProvider(novel)) != null) {
      throw const AppFailure(AppFailureKind.permissionDenied);
    }
    final fresh = await favoriteBounded(
      scope.repository.detail(novel.id, cancellation: request),
      request,
    );
    request.throwIfCancelled();
    if (!ref.mounted || scope != ref.read(novelActionScopeProvider)) {
      throw const AppFailure(AppFailureKind.authenticationRequired);
    }
    if (fresh.id != novel.id) {
      throw const AppFailure(AppFailureKind.invalidData);
    }
    if (ref.read(novelGateProvider(novel)) != null ||
        ref.read(novelGateProvider(fresh)) != null) {
      throw const AppFailure(AppFailureKind.permissionDenied);
    }
    return fresh;
  }
}

final novelFavoritesFeedProvider = NotifierProvider.autoDispose
    .family<NovelFavoritesFeed, PageListState<Novel>, NovelQuery>(
      NovelFavoritesFeed.new,
    );

class NovelFavoritesFeed extends PageListController<Novel> {
  NovelFavoritesFeed(this.query);
  final NovelQuery query;
  @override
  PageListState<Novel> build() {
    final scope = ref.watch(novelActionScopeProvider);
    if (scope.user == null) return PageListState(hasLoaded: true);
    return initialize(
      identity: scope,
      readIdentity: () => ref.read(novelActionScopeProvider),
      itemId: (n) => n.id,
      loadPage: ({cursor, cancellation}) {
        if (query.kind != NovelFeedKind.bookmarks ||
            query.userId != scope.user) {
          throw const AppFailure(AppFailureKind.invalidData);
        }
        return favoriteBounded(
          scope.repository.fetch(
            query,
            cursor: cursor,
            cancellation: cancellation,
          ),
          cancellation,
        );
      },
    );
  }

  Future<void> _checked(Future<void> Function() action) async {
    final scope = ref.read(novelActionScopeProvider);
    if (scope.user == null) return;
    await action();
    if (!ref.mounted || scope != ref.read(novelActionScopeProvider)) return;
    final error =
        state.initialError ?? state.refreshError ?? state.loadMoreError;
    if (favoriteRevoked(error)) state = PageListState(initialError: error);
  }

  @override
  Future<void> refresh() => _checked(super.refresh);
  @override
  Future<void> loadMore({bool automatic = false}) =>
      _checked(() => super.loadMore(automatic: automatic));
}

final novelFavoriteTagsProvider = NotifierProvider.autoDispose
    .family<NovelFavoriteTags, PageListState<BookmarkTag>, BookmarkVisibility>(
      NovelFavoriteTags.new,
    );

class NovelFavoriteTags extends PageListController<BookmarkTag> {
  NovelFavoriteTags(this.visibility);
  final BookmarkVisibility visibility;
  @override
  PageListState<BookmarkTag> build() {
    final scope = ref.watch(novelActionScopeProvider);
    final revision = ref.watch(novelRevisionProvider);
    if (scope.user == null) return PageListState(hasLoaded: true);
    return initialize(
      identity: (scope, revision),
      readIdentity: () =>
          (ref.read(novelActionScopeProvider), ref.read(novelRevisionProvider)),
      itemId: (t) => t.name,
      loadPage: ({cursor, cancellation}) => favoriteBounded(
        scope.repository.bookmarkTags(
          scope.user!,
          visibility,
          cursor: cursor,
          cancellation: cancellation,
        ),
        cancellation,
      ),
    );
  }

  @override
  Future<void> refresh() async {
    final scope = ref.read(novelActionScopeProvider);
    if (scope.user == null) return;
    await super.refresh();
    if (ref.mounted && scope == ref.read(novelActionScopeProvider)) {
      final error = state.initialError ?? state.refreshError;
      if (favoriteRevoked(error)) state = PageListState(initialError: error);
    }
  }

  @override
  Future<void> loadMore({bool automatic = false}) async {
    final scope = ref.read(novelActionScopeProvider);
    if (scope.user == null) return;
    await super.loadMore(automatic: automatic);
    if (ref.mounted &&
        scope == ref.read(novelActionScopeProvider) &&
        favoriteRevoked(state.loadMoreError)) {
      state = PageListState(initialError: state.loadMoreError);
    }
  }
}

enum NovelFavoriteResult { removed, failed, uncertain }

class NovelFavoriteBatchState {
  const NovelFavoriteBatchState({
    this.busy = false,
    this.results = const {},
    this.errors = const {},
  });
  final bool busy;
  final Map<String, NovelFavoriteResult> results;
  final Map<String, AppFailure> errors;
  Set<String> get removed => results.entries
      .where((e) => e.value == NovelFavoriteResult.removed)
      .map((e) => e.key)
      .toSet();
  Set<String> get remaining => results.keys.toSet().difference(removed);
}

final novelFavoriteBatchProvider =
    NotifierProvider.family<
      NovelFavoriteBatch,
      NovelFavoriteBatchState,
      NovelQuery
    >(NovelFavoriteBatch.new);

class NovelFavoriteBatch extends Notifier<NovelFavoriteBatchState> {
  NovelFavoriteBatch(this.query);
  final NovelQuery query;
  int _generation = 0;
  CancellationSignal? _preflight;
  final _entries = <String, Novel>{};
  List<Novel> get pendingEntries =>
      _entries.values.where((n) => state.remaining.contains(n.id)).toList();
  @override
  NovelFavoriteBatchState build() {
    ref.watch(novelActionScopeProvider);
    _generation++;
    _preflight?.cancel();
    _entries.clear();
    ref.onDispose(() {
      _generation++;
      _preflight?.cancel();
    });
    return const NovelFavoriteBatchState();
  }

  bool _valid(int g, NovelActionScope scope) =>
      ref.mounted &&
      g == _generation &&
      scope == ref.read(novelActionScopeProvider);
  void clearConfirmed() {
    if (state.busy) return;
    state = NovelFavoriteBatchState(
      results: {
        for (final e in state.results.entries)
          if (e.value != NovelFavoriteResult.removed) e.key: e.value,
      },
      errors: state.errors,
    );
  }

  void dismissFailures() {
    if (state.busy) return;
    state = NovelFavoriteBatchState(
      results: {
        for (final e in state.results.entries)
          if (e.value != NovelFavoriteResult.failed) e.key: e.value,
      },
      errors: {
        for (final e in state.errors.entries)
          if (state.results[e.key] == NovelFavoriteResult.uncertain)
            e.key: e.value,
      },
    );
  }

  void _result(String id, NovelFavoriteResult result, [AppFailure? error]) {
    state = NovelFavoriteBatchState(
      busy: state.busy,
      results: {...state.results, id: result},
      errors: {...state.errors}
        ..remove(id)
        ..addAll({id: ?error}),
    );
  }

  Future<void> remove(List<Novel> novels, {bool retry = false}) async {
    if (state.busy) return;
    final scope = ref.read(novelActionScopeProvider), generation = _generation;
    if (scope.user == null || scope.user != query.userId) return;
    final targets = {for (final n in novels) n.id: n}.values.toList();
    for (final n in targets) {
      _entries[n.id] = n;
    }
    state = NovelFavoriteBatchState(
      busy: true,
      results: state.results,
      errors: state.errors,
    );
    for (final n in targets) {
      if (!_valid(generation, scope)) return;
      if (state.results[n.id] == NovelFavoriteResult.removed) continue;
      if (retry && !state.remaining.contains(n.id)) continue;
      final key = (kind: NovelActionKind.bookmark, id: n.id),
          provider = novelActionProvider((
            kind: NovelActionKind.bookmark,
            id: n.id,
          ));
      final action = ref.read(provider.notifier);
      if (ref.read(provider).busy) {
        _result(
          n.id,
          NovelFavoriteResult.failed,
          const AppFailure(AppFailureKind.invalidData),
        );
        continue;
      }
      final verifyOnly =
          state.results[n.id] == NovelFavoriteResult.uncertain ||
          ref.read(provider).uncertain;
      try {
        if (ref.read(novelGateProvider(n)) != null) {
          throw const AppFailure(AppFailureKind.permissionDenied);
        }
        final signal = _preflight = CancellationSignal();
        final fresh = await favoriteBounded(
          scope.repository.detail(n.id, cancellation: signal),
          signal,
        );
        if (!_valid(generation, scope)) return;
        if (fresh.id != n.id) {
          throw const AppFailure(AppFailureKind.invalidData);
        }
        if (ref.read(novelGateProvider(fresh)) != null) {
          throw const AppFailure(AppFailureKind.permissionDenied);
        }
        if (!await action.verify()) {
          if (!_valid(generation, scope)) return;
          final s = ref.read(provider);
          _result(
            n.id,
            s.uncertain || verifyOnly
                ? NovelFavoriteResult.uncertain
                : NovelFavoriteResult.failed,
            s.failure,
          );
          continue;
        }
        if (!_valid(generation, scope)) return;
        if (ref.read(novelGateProvider(fresh)) != null ||
            ref.read(novelGateProvider(n)) != null) {
          throw const AppFailure(AppFailureKind.permissionDenied);
        }
        final current = ref.read(provider);
        if (current.value == false) {
          _result(n.id, NovelFavoriteResult.removed);
          continue;
        }
        if (verifyOnly) {
          _result(
            n.id,
            NovelFavoriteResult.failed,
            const AppFailure(AppFailureKind.invalidData),
          );
          continue;
        }
        if (current.detail?.visibility != query.visibility ||
            (query.tag != null && !current.detail!.tags.contains(query.tag))) {
          throw const AppFailure(AppFailureKind.invalidData);
        }
        final ok = await action.set(false);
        if (!_valid(generation, scope)) return;
        final after = ref.read(novelActionProvider(key));
        _result(
          n.id,
          ok
              ? NovelFavoriteResult.removed
              : after.uncertain
              ? NovelFavoriteResult.uncertain
              : NovelFavoriteResult.failed,
          after.failure,
        );
      } catch (error) {
        if (!_valid(generation, scope)) return;
        _result(
          n.id,
          verifyOnly
              ? NovelFavoriteResult.uncertain
              : NovelFavoriteResult.failed,
          novelFailure(error),
        );
      }
    }
    if (_valid(generation, scope)) {
      state = NovelFavoriteBatchState(
        results: state.results,
        errors: state.errors,
      );
    }
  }
}

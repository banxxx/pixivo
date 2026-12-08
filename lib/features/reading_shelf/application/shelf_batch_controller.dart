import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/errors/app_failure.dart';
import '../../../core/network/cancellation_signal.dart';
import '../../manga/application/manga_reading_providers.dart';
import '../../manga/application/manga_series_scope.dart';
import '../../manga/application/manga_providers.dart';
import '../../novels/application/novel_providers.dart';
import '../../novels/application/novel_series_detail_providers.dart';
import '../../novels/application/novel_reading_providers.dart';
import '../domain/shelf_entry.dart';
import 'shelf_providers.dart';

enum ShelfResult { removed, failed, uncertain }

class ShelfBatchState {
  const ShelfBatchState({
    this.busy = false,
    this.results = const {},
    this.errors = const {},
  });
  final bool busy;
  final Map<ShelfKey, ShelfResult> results;
  final Map<ShelfKey, AppFailure> errors;
  Set<ShelfKey> get removed => results.entries
      .where((e) => e.value == ShelfResult.removed)
      .map((e) => e.key)
      .toSet();
  Set<ShelfKey> get remaining => results.entries
      .where((e) => e.value != ShelfResult.removed)
      .map((e) => e.key)
      .toSet();
}

final shelfBatchProvider =
    NotifierProvider<ShelfBatchController, ShelfBatchState>(
      ShelfBatchController.new,
    );

class ShelfBatchController extends Notifier<ShelfBatchState> {
  int _generation = 0;
  final _signals = <CancellationSignal>{};
  final _localPending = <ShelfKey, Future<bool>>{};
  final _entries = <ShelfKey, ShelfEntry>{};
  List<ShelfEntry> get pendingEntries =>
      _entries.values.where((e) => state.remaining.contains(e.key)).toList();
  @override
  ShelfBatchState build() {
    ref.watch(shelfScopeProvider);
    _generation++;
    _entries.clear();
    for (final c in _signals) {
      c.cancel();
    }
    _signals.clear();
    _localPending.clear();
    ref.onDispose(() {
      _generation++;
      for (final c in _signals) {
        c.cancel();
      }
      _signals.clear();
    });
    return const ShelfBatchState();
  }

  bool _current(int generation, ShelfScope scope) =>
      ref.mounted &&
      generation == _generation &&
      scope == ref.read(shelfScopeProvider);
  void clearFailures() {
    if (state.busy) return;
    state = ShelfBatchState(
      results: {
        for (final e in state.results.entries)
          if (e.value != ShelfResult.failed) e.key: e.value,
      },
      errors: {
        for (final e in state.errors.entries)
          if (state.results[e.key] == ShelfResult.uncertain) e.key: e.value,
      },
    );
  }

  void clearConfirmed(ShelfTab tab) {
    if (state.busy) return;
    state = ShelfBatchState(
      results: {
        for (final e in state.results.entries)
          if (e.value != ShelfResult.removed ||
              (tab == ShelfTab.novels
                  ? e.key.kind != ShelfKind.novelWatch
                  : e.key.kind != ShelfKind.mangaWatch))
            e.key: e.value,
      },
      errors: state.errors,
    );
  }

  void _result(ShelfKey key, ShelfResult result, [AppFailure? error]) {
    if (result == ShelfResult.removed &&
        state.results[key] != ShelfResult.removed) {
      if (key.kind == ShelfKind.mangaWatch) {
        ref.invalidate(mangaWatchProvider(key.id));
        ref.invalidate(mangaWatchlistProvider);
        ref.invalidate(mangaSeriesProvider(key.id));
      } else if (key.kind == ShelfKind.novelWatch) {
        ref.invalidate(
          novelActionProvider((kind: NovelActionKind.watch, id: key.id)),
        );
        ref.invalidate(novelWatchlistProvider);
        ref.invalidate(novelSeriesDetailProvider(key.id));
      }
    }
    state = ShelfBatchState(
      busy: state.busy,
      results: {...state.results, key: result},
      errors: {...state.errors}
        ..remove(key)
        ..addAll({key: ?error}),
    );
  }

  Future<T> _request<T>(Future<T> Function(CancellationSignal) action) async {
    final signal = CancellationSignal();
    _signals.add(signal);
    try {
      return await shelfBounded(action(signal), signal);
    } finally {
      _signals.remove(signal);
    }
  }

  Future<bool> _watching(ShelfEntry entry, ShelfScope scope) => _request((
    cancel,
  ) async {
    if (entry.key.kind == ShelfKind.mangaWatch) {
      final p = await scope.manga.fetchSeries(
        entry.key.id,
        cancellation: cancel,
      );
      if (!ref.mounted || scope != ref.read(shelfScopeProvider)) {
        throw const RequestCancelled();
      }
      if (p.series.id != entry.key.id || p.series.watchlistAdded == null) {
        throw const AppFailure(AppFailureKind.invalidData);
      }
      if (ref.read(mangaSeriesGateProvider(p.series)) != null) {
        throw const AppFailure(AppFailureKind.permissionDenied);
      }
      return p.series.watchlistAdded!;
    }
    final p = await scope.novels.series(entry.key.id, cancellation: cancel);
    if (!ref.mounted || scope != ref.read(shelfScopeProvider)) {
      throw const RequestCancelled();
    }
    if (p.series.id != entry.key.id ||
        p.series.masked ||
        p.series.watching == null) {
      throw const AppFailure(AppFailureKind.invalidData);
    }
    if (p.chapters.items.isNotEmpty &&
        p.chapters.items.every((n) => ref.read(novelGateProvider(n)) != null)) {
      throw const AppFailure(AppFailureKind.permissionDenied);
    }
    return p.series.watching!;
  });
  Future<void> remove(List<ShelfEntry> entries, {bool retry = false}) async {
    if (state.busy) return;
    final scope = ref.read(shelfScopeProvider), generation = _generation;
    final targets = {for (final e in entries) e.key: e}.values.toList();
    for (final e in targets) {
      _entries[e.key] = e;
    }
    state = ShelfBatchState(
      busy: true,
      results: state.results,
      errors: state.errors,
    );
    for (final e in targets) {
      if (!_current(generation, scope)) return;
      if (!e.local && state.results[e.key] == ShelfResult.removed ||
          _localPending.containsKey(e.key)) {
        continue;
      }
      if (retry && !state.remaining.contains(e.key)) continue;
      if (ref.read(shelfEntryBlockedProvider(e))) {
        _result(
          e.key,
          ShelfResult.failed,
          const AppFailure(AppFailureKind.permissionDenied),
        );
        continue;
      }
      if (e.local) {
        final future = e.key.kind == ShelfKind.mangaLocal
            ? ref.read(mangaReadingProvider.notifier).remove(e.key.id)
            : ref.read(novelReadingProvider.notifier).remove(e.key.id);
        _localPending[e.key] = future;
        unawaited(
          future.then((ok) {
            if (!_current(generation, scope)) return;
            _localPending.remove(e.key);
            _result(
              e.key,
              ok ? ShelfResult.removed : ShelfResult.failed,
              ok ? null : const AppFailure(AppFailureKind.storage),
            );
          }),
        );
        try {
          await future.timeout(const Duration(seconds: 20));
        } on TimeoutException {
          if (_current(generation, scope)) {
            _result(
              e.key,
              ShelfResult.uncertain,
              const AppFailure(AppFailureKind.timeout),
            );
          }
        }
        continue;
      }
      if (scope.user == null) {
        _result(
          e.key,
          ShelfResult.failed,
          const AppFailure(AppFailureKind.authenticationRequired),
        );
        continue;
      }
      final verifyOnly = state.results[e.key] == ShelfResult.uncertain;
      bool wrote = false;
      try {
        final watching = await _watching(e, scope);
        if (!_current(generation, scope)) return;
        if (ref.read(shelfEntryBlockedProvider(e))) {
          throw const AppFailure(AppFailureKind.permissionDenied);
        }
        if (!watching) {
          _result(e.key, ShelfResult.removed);
          continue;
        }
        if (verifyOnly) {
          _result(
            e.key,
            ShelfResult.failed,
            const AppFailure(AppFailureKind.invalidData),
          );
          continue;
        }
        wrote = true;
        Object? writeError;
        try {
          await _request(
            (cancel) => e.key.kind == ShelfKind.mangaWatch
                ? scope.manga.setWatching(e.key.id, false, cancellation: cancel)
                : scope.novels.setWatching(
                    e.key.id,
                    false,
                    cancellation: cancel,
                  ),
          );
        } catch (error) {
          writeError = error;
          if (error is AppFailure && error.kind == AppFailureKind.timeout) {
            if (!_current(generation, scope)) return;
            _result(e.key, ShelfResult.uncertain, error);
            continue;
          }
        }
        if (!_current(generation, scope)) return;
        // After any ambiguous write, read only. Never replay inside this run.
        final actual = await _watching(e, scope);
        if (!_current(generation, scope)) return;
        _result(
          e.key,
          actual ? ShelfResult.failed : ShelfResult.removed,
          actual
              ? (writeError is AppFailure
                    ? writeError
                    : const AppFailure(AppFailureKind.invalidData))
              : null,
        );
      } catch (error) {
        if (!_current(generation, scope)) return;
        _result(
          e.key,
          wrote || verifyOnly ? ShelfResult.uncertain : ShelfResult.failed,
          error is AppFailure
              ? error
              : const AppFailure(AppFailureKind.unknown),
        );
      }
    }
    if (_current(generation, scope)) {
      state = ShelfBatchState(results: state.results, errors: state.errors);
    }
  }
}

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/images/image_cache_service_provider.dart';
import '../../artworks/application/artwork_account_scope.dart';
import '../../history/application/history_controller.dart';
import '../application/storage_usage_provider.dart';

enum CacheCleanupError { cache, history, expired }

class CacheCleanupState {
  const CacheCleanupState({
    this.busy = false,
    this.started = false,
    this.includeHistory = false,
    this.cacheDone = false,
    this.historyDone = false,
    this.error,
  });
  final bool busy, started, includeHistory, cacheDone, historyDone;
  final CacheCleanupError? error;
  bool get complete =>
      cacheDone && (!includeHistory || historyDone) && error == null;
}

final cacheCleanupProvider =
    NotifierProvider.autoDispose<CacheCleanupController, CacheCleanupState>(
      CacheCleanupController.new,
    );

/// Owns one confirmation and its retry. Completed stages are never repeated.
class CacheCleanupController extends Notifier<CacheCleanupState> {
  late ArtworkAccountScope _scope;
  Object? _repository;
  Object _session = Object();
  Object get session => _session;
  Object? _operation, _cacheService;
  ImageCacheReset? _reset;
  late Future<void> Function() _clearCache;
  late HistoryController _history;
  late int _historyGeneration;
  @override
  CacheCleanupState build() {
    _session = Object();
    _operation = null;
    _scope = ref.read(artworkAccountScopeProvider);
    _repository = ref.read(historyRepositoryProvider);
    _history = ref.read(historyControllerProvider.notifier);
    _historyGeneration = _history.generation;
    _cacheService = ref.read(imageCacheServiceProvider);
    _clearCache = ref.read(clearImageCacheProvider);
    _reset = ref.read(imageCacheResetProvider);
    ref.listen(artworkAccountScopeProvider, (_, _) => _expire());
    ref.listen(historyRepositoryProvider, (_, _) => _expire());
    ref.listen(historyControllerProvider, (_, _) {
      if (!_historyCurrent) _expire();
    });
    final session = _session;
    void verifyCache() => scheduleMicrotask(() {
      if (ref.mounted && identical(session, _session) && !_cacheCurrent) {
        _expire();
      }
    });
    ref.listen(clearImageCacheProvider, (_, _) => verifyCache());
    ref.listen(imageCacheServiceProvider, (_, _) => verifyCache());
    ref.onDispose(() {
      _session = Object();
      _operation = null;
    });
    return const CacheCleanupState();
  }

  void _expire() {
    if (!ref.mounted || state.error == CacheCleanupError.expired) return;
    _session = Object();
    _operation = null;
    state = CacheCleanupState(
      started: state.started,
      includeHistory: state.includeHistory,
      cacheDone: state.cacheDone,
      historyDone: state.historyDone,
      error: CacheCleanupError.expired,
    );
  }

  bool get _historyCurrent =>
      identical(_history, ref.read(historyControllerProvider.notifier)) &&
      _historyGeneration == _history.generation;

  bool get _cacheCurrent {
    final service = ref.read(imageCacheServiceProvider);
    final clear = ref.read(clearImageCacheProvider);
    if (identical(service, _cacheService) && identical(clear, _clearCache)) {
      return true;
    }
    final reset = ref.read(imageCacheResetProvider);
    if (_operation != null &&
        !identical(reset, _reset) &&
        identical(reset?.action, _clearCache)) {
      _cacheService = service;
      _clearCache = clear;
      _reset = reset;
      return true;
    }
    return false;
  }

  bool get _current =>
      ref.mounted &&
      _scope == ref.read(artworkAccountScopeProvider) &&
      identical(_repository, ref.read(historyRepositoryProvider)) &&
      _historyCurrent &&
      _cacheCurrent;

  void includeHistory(bool value) {
    if (!_current ||
        state.started ||
        state.error == CacheCleanupError.expired) {
      return;
    }
    state = CacheCleanupState(includeHistory: value);
  }

  Future<void> clear() async {
    if (!_current ||
        state.busy ||
        state.complete ||
        state.error == CacheCleanupError.expired) {
      return;
    }
    final include = state.includeHistory;
    final history = ref.read(historyControllerProvider);
    if (include && (history.isLoading || history.isSaving)) return;
    final operation = _operation = Object(), session = _session;
    bool current() =>
        ref.mounted &&
        identical(session, _session) &&
        identical(operation, _operation) &&
        _current;
    var cacheDone = state.cacheDone;
    state = CacheCleanupState(
      busy: true,
      started: true,
      includeHistory: include,
      cacheDone: cacheDone,
    );
    try {
      if (!cacheDone) {
        await _clearCache();
        if (!current()) return;
        cacheDone = true;
        state = CacheCleanupState(
          busy: true,
          started: true,
          includeHistory: include,
          cacheDone: true,
        );
        ref.invalidate(imageCacheUsageProvider);
      }
      if (include) {
        if (!current()) return;
        final success = await _history.clearBrowsingWithResult();
        if (!current()) return;
        if (!success) {
          state = CacheCleanupState(
            started: true,
            includeHistory: include,
            cacheDone: true,
            error: CacheCleanupError.history,
          );
          return;
        }
      }
      state = CacheCleanupState(
        started: true,
        includeHistory: include,
        cacheDone: true,
        historyDone: include,
      );
    } catch (_) {
      if (!current()) return;
      state = CacheCleanupState(
        started: true,
        includeHistory: include,
        cacheDone: cacheDone,
        error: cacheDone ? CacheCleanupError.history : CacheCleanupError.cache,
      );
    } finally {
      if (identical(operation, _operation)) _operation = null;
    }
  }
}

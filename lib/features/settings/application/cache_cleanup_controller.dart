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
  @override
  CacheCleanupState build() {
    _scope = ref.read(artworkAccountScopeProvider);
    _repository = ref.read(historyRepositoryProvider);
    void expire() => state = CacheCleanupState(
      started: state.started,
      includeHistory: state.includeHistory,
      cacheDone: state.cacheDone,
      historyDone: state.historyDone,
      error: CacheCleanupError.expired,
    );
    ref.listen(artworkAccountScopeProvider, (_, _) => expire());
    ref.listen(historyRepositoryProvider, (_, _) => expire());
    return const CacheCleanupState();
  }

  bool get _current =>
      ref.mounted &&
      _scope == ref.read(artworkAccountScopeProvider) &&
      identical(_repository, ref.read(historyRepositoryProvider));

  void includeHistory(bool value) {
    if (state.started || state.error == CacheCleanupError.expired) return;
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
    var cacheDone = state.cacheDone;
    state = CacheCleanupState(
      busy: true,
      started: true,
      includeHistory: include,
      cacheDone: cacheDone,
    );
    try {
      if (!cacheDone) {
        final clearCache = ref.read(clearImageCacheProvider);
        await clearCache();
        if (!_current) return;
        cacheDone = true;
        ref.invalidate(imageCacheUsageProvider);
      }
      if (include) {
        if (!_current) return;
        final success = await ref
            .read(historyControllerProvider.notifier)
            .clearBrowsingWithResult();
        if (!_current) return;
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
      if (!_current) return;
      state = CacheCleanupState(
        started: true,
        includeHistory: include,
        cacheDone: cacheDone,
        error: cacheDone ? CacheCleanupError.history : CacheCleanupError.cache,
      );
    }
  }
}

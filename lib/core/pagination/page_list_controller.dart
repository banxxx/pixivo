import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../errors/app_failure.dart';
import '../network/cancellation_signal.dart';
import '../network/rate_limit.dart';
import 'page_cursor.dart';
import 'page_list_state.dart';
import 'page_result.dart';

typedef PageLoader<T> = Future<PageResult<T>> Function({
  PageCursor? cursor,
  CancellationSignal? cancellation,
});

/// Shared request lifecycle for artwork feeds and author lists.
abstract class PageListController<T> extends Notifier<PageListState<T>> {
  late Object _identity;
  late Object Function() _readIdentity;
  late PageLoader<T> _loadPage;
  late String Function(T) _itemId;
  bool Function(T)? _includeItem;
  RateLimitGate? _rateLimit;
  bool get rateLimitBlocked => _rateLimit?.isWaiting ?? false;
  bool get _retainRateLimitWait =>
      rateLimitBlocked &&
      [
        state.initialError,
        state.refreshError,
        state.loadMoreError,
      ].any((failure) => failure?.kind == AppFailureKind.rateLimited);
  int _generation = 0;
  _PageRequest<T>? _active;
  final Set<PageCursor> _consumedCursors = {};

  PageListState<T> initialize({
    required Object identity,
    required Object Function() readIdentity,
    required PageLoader<T> loadPage,
    required String Function(T) itemId,
    bool Function(T)? includeItem,
    RateLimitGate? rateLimit,
  }) {
    _identity = identity;
    _readIdentity = readIdentity;
    _loadPage = loadPage;
    _itemId = itemId;
    _includeItem = includeItem;
    _rateLimit = rateLimit;
    final generation = ++_generation;
    _consumedCursors.clear();
    ref.onDispose(() {
      _generation++;
      _cancelActive();
    });
    scheduleMicrotask(() {
      if (ref.mounted && generation == _generation && _active == null) {
        unawaited(_rateLimit == null ? refresh() : _refresh(automatic: true));
      }
    });
    return PageListState<T>(isInitialLoading: true);
  }

  Future<void> refresh() => _refresh();

  Future<void> _refresh({bool automatic = false}) {
    if (!ref.mounted) return Future.value();
    if (_retainRateLimitWait) return Future.value();
    // A manual rate-limit recovery is a single attempt, including double taps.
    if (_rateLimit?.failure != null && _active != null) {
      return _active!.completion.future;
    }
    _cancelActive();
    return _start(append: false, automatic: automatic);
  }

  Future<void> loadMore({bool automatic = false}) {
    if (!ref.mounted) return Future.value();
    if (_retainRateLimitWait) return Future.value();
    if (_active != null) return _active!.completion.future;
    if (!state.canLoadMore || (automatic && !state.canAutoLoadMore)) {
      return Future.value();
    }
    return _start(append: true, automatic: automatic);
  }

  Future<void> _start({required bool append, required bool automatic}) {
    final previous = state;
    final request = _PageRequest<T>(
      generation: ++_generation,
      identity: _identity,
      loadPage: _loadPage,
      rateLimit: _rateLimit,
    );
    _active = request;
    state = PageListState<T>(
      items: previous.items,
      nextCursor: previous.nextCursor,
      hasLoaded: previous.hasLoaded,
      isInitialLoading: !append && !previous.hasLoaded,
      isRefreshing: !append && previous.hasLoaded,
      isLoadingMore: append,
      refreshError: append ? previous.refreshError : null,
      requiresManualLoad: previous.requiresManualLoad,
      cursorLoopDetected: previous.cursorLoopDetected,
      snapshotSavedAt: previous.snapshotSavedAt,
    );
    unawaited(_run(request, previous, append: append, automatic: automatic));
    return request.completion.future;
  }

  Future<void> _run(
    _PageRequest<T> request,
    PageListState<T> previous, {
    required bool append,
    required bool automatic,
  }) async {
    try {
      Future<PageResult<T>> load() => request.loadPage(
        cursor: append ? previous.nextCursor : null,
        cancellation: request.cancellation,
      );
      final page = request.rateLimit == null
          ? await load()
          : await request.rateLimit!.run(
              load,
              automatic: automatic,
              isCurrent: () => _isCurrent(request),
            );
      if (!_isCurrent(request)) return;
      request.cancellation.throwIfCancelled();
      _accept(page, previous, append: append);
    } catch (error) {
      if (!_isCurrent(request)) return;
      final cancelled = error is RequestCancelled;
      final failure = error is AppFailure
          ? error
          : const AppFailure(AppFailureKind.unknown);
      state = PageListState<T>(
        items: previous.items,
        nextCursor: previous.nextCursor,
        hasLoaded: previous.hasLoaded,
        initialError: !cancelled && !previous.hasLoaded ? failure : null,
        refreshError: !cancelled && !append && previous.hasLoaded
            ? failure
            : previous.refreshError,
        loadMoreError: !cancelled && append ? failure : previous.loadMoreError,
        requiresManualLoad: previous.requiresManualLoad,
        cursorLoopDetected: previous.cursorLoopDetected,
        snapshotSavedAt: previous.snapshotSavedAt,
      );
    } finally {
      if (_isCurrent(request)) _active = null;
      request.complete();
    }
  }

  void _accept(
    PageResult<T> page,
    PageListState<T> previous, {
    required bool append,
  }) {
    if (!append && page.snapshotSavedAt != null && previous.hasLoaded) {
      state = PageListState<T>(
        items: previous.items,
        hasLoaded: true,
        snapshotSavedAt: page.snapshotSavedAt,
      );
      return;
    }
    if (!append) _consumedCursors.clear();
    if (append) _consumedCursors.add(previous.nextCursor!);
    final items = <String, T>{
      if (append)
        for (final item in previous.items) _itemId(item): item,
    };
    final previousLength = items.length;
    for (final item in page.items) {
      if (_includeItem != null && !_includeItem!(item)) continue;
      items.putIfAbsent(_itemId(item), () => item);
    }
    final loop =
        page.nextCursor != null && _consumedCursors.contains(page.nextCursor);
    state = PageListState<T>(
      items: items.values.toList(growable: false),
      nextCursor: page.nextCursor,
      hasLoaded: true,
      loadMoreError: loop ? const AppFailure(AppFailureKind.invalidData) : null,
      requiresManualLoad:
          page.nextCursor != null && items.length == previousLength && !loop,
      cursorLoopDetected: loop,
      snapshotSavedAt: page.snapshotSavedAt,
    );
  }

  bool _isCurrent(_PageRequest<T> request) =>
      ref.mounted &&
      identical(_active, request) &&
      request.generation == _generation &&
      request.identity == _readIdentity();

  void _cancelActive() {
    final request = _active;
    _active = null;
    if (request == null) return;
    request.cancellation.cancel();
    request.complete();
  }
}

final class _PageRequest<T> {
  _PageRequest({
    required this.generation,
    required this.identity,
    required this.loadPage,
    required this.rateLimit,
  });

  final int generation;
  final Object identity;
  final PageLoader<T> loadPage;
  final RateLimitGate? rateLimit;
  final CancellationSignal cancellation = CancellationSignal();
  final Completer<void> completion = Completer<void>();

  void complete() {
    if (!completion.isCompleted) completion.complete();
  }
}

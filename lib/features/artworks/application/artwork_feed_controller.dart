import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/errors/app_failure.dart';
import '../../../core/network/cancellation_signal.dart';
import '../../../core/pagination/page_cursor.dart';
import '../../../core/pagination/page_result.dart';
import '../domain/artwork.dart';
import '../domain/artwork_repository.dart';
import '../domain/feed_query.dart';
import 'artwork_account_scope.dart';
import 'artwork_feed_state.dart';
import 'artwork_providers.dart';

final artworkFeedProvider = NotifierProvider.autoDispose
    .family<ArtworkFeedController, ArtworkFeedState, FeedQuery>(
      ArtworkFeedController.new,
    );

final class ArtworkFeedController extends Notifier<ArtworkFeedState> {
  ArtworkFeedController(this.query);

  final FeedQuery query;
  late ArtworkRepository _repository;
  late ArtworkAccountScope _scope;
  int _generation = 0;
  _FeedRequest? _active;
  final Set<PageCursor> _consumedCursors = {};

  @override
  ArtworkFeedState build() {
    _repository = ref.watch(artworkRepositoryProvider);
    _scope = ref.watch(artworkAccountScopeProvider);
    final generation = ++_generation;
    _consumedCursors.clear();
    ref.onDispose(() {
      _generation++;
      _cancelActive();
    });
    // Publish the initial state before starting even a synchronous fake.
    scheduleMicrotask(() {
      if (ref.mounted && generation == _generation && _active == null) {
        unawaited(refresh());
      }
    });
    return ArtworkFeedState(isInitialLoading: true);
  }

  Future<void> refresh() {
    if (!ref.mounted) return Future.value();
    _cancelActive();
    return _start(append: false);
  }

  Future<void> loadMore({bool automatic = false}) {
    if (!ref.mounted) return Future.value();
    if (_active != null) return _active!.completion.future;
    if (!state.canLoadMore || (automatic && !state.canAutoLoadMore)) {
      return Future.value();
    }
    return _start(append: true);
  }

  Future<void> _start({required bool append}) {
    final previous = state;
    final request = _FeedRequest(
      generation: ++_generation,
      scope: _scope,
      repository: _repository,
    );
    _active = request;
    state = ArtworkFeedState(
      items: previous.items,
      nextCursor: previous.nextCursor,
      hasLoaded: previous.hasLoaded,
      isInitialLoading: !append && !previous.hasLoaded,
      isRefreshing: !append && previous.hasLoaded,
      isLoadingMore: append,
      refreshError: append ? previous.refreshError : null,
      requiresManualLoad: previous.requiresManualLoad,
      cursorLoopDetected: previous.cursorLoopDetected,
    );
    unawaited(_run(request, previous, append: append));
    return request.completion.future;
  }

  Future<void> _run(
    _FeedRequest request,
    ArtworkFeedState previous, {
    required bool append,
  }) async {
    try {
      final page = await request.repository.fetchFeed(
        query,
        cursor: append ? previous.nextCursor : null,
        cancellation: request.cancellation,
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
      state = ArtworkFeedState(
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
      );
    } finally {
      if (_isCurrent(request)) _active = null;
      request.complete();
    }
  }

  void _accept(
    PageResult<Artwork> page,
    ArtworkFeedState previous, {
    required bool append,
  }) {
    if (!append) _consumedCursors.clear();
    if (append) _consumedCursors.add(previous.nextCursor!);
    final works = <String, Artwork>{
      if (append)
        for (final item in previous.items) item.id: item,
    };
    final previousLength = works.length;
    for (final item in page.items) {
      if (query case RelatedFeedQuery(:final artworkId)
          when item.id == artworkId) {
        continue;
      }
      // Keep the displayed snapshot and its position for duplicate IDs.
      works.putIfAbsent(item.id, () => item);
    }
    final loop =
        page.nextCursor != null && _consumedCursors.contains(page.nextCursor);
    state = ArtworkFeedState(
      items: works.values.toList(growable: false),
      nextCursor: page.nextCursor,
      hasLoaded: true,
      loadMoreError: loop ? const AppFailure(AppFailureKind.invalidData) : null,
      requiresManualLoad:
          page.nextCursor != null && works.length == previousLength && !loop,
      cursorLoopDetected: loop,
    );
  }

  bool _isCurrent(_FeedRequest request) =>
      ref.mounted &&
      identical(_active, request) &&
      request.generation == _generation &&
      request.scope == ref.read(artworkAccountScopeProvider) &&
      identical(request.repository, ref.read(artworkRepositoryProvider));

  void _cancelActive() {
    final request = _active;
    _active = null;
    if (request == null) return;
    request.cancellation.cancel();
    request.complete();
  }
}

final class _FeedRequest {
  _FeedRequest({
    required this.generation,
    required this.scope,
    required this.repository,
  });

  final int generation;
  final ArtworkAccountScope scope;
  final ArtworkRepository repository;
  final CancellationSignal cancellation = CancellationSignal();
  final Completer<void> completion = Completer<void>();

  void complete() {
    if (!completion.isCompleted) completion.complete();
  }
}

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/errors/app_failure.dart';
import '../../../core/network/cancellation_signal.dart';
import '../../artworks/application/artwork_account_scope.dart';
import '../../artworks/application/artwork_feed_controller.dart';
import '../../artworks/domain/artist.dart';
import '../../artworks/domain/bookmark_visibility.dart';
import '../../artworks/domain/feed_query.dart';
import '../../auth/application/auth_providers.dart';
import '../../novels/application/novel_providers.dart';
import '../../novels/domain/novel.dart';
import '../domain/artist_query.dart';
import '../domain/artist_repository.dart';
import 'artist_list_controller.dart';
import 'artist_providers.dart';

final class ArtistFollowState {
  const ArtistFollowState({
    this.hasSnapshot = false,
    this.isFollowed,
    this.confirmedFollowed,
    this.visibility,
    this.isSaving = false,
    this.isReconciling = false,
    this.needsConfirmation = false,
    this.error,
    this.revision = 0,
  });

  final bool hasSnapshot;
  final bool? isFollowed;
  final bool? confirmedFollowed;
  // A Boolean relationship snapshot cannot reveal public/private visibility.
  final BookmarkVisibility? visibility;
  final bool isSaving;
  final bool isReconciling;
  final bool needsConfirmation;
  final AppFailure? error;
  final int revision;
}

final artistFollowControllerProvider =
    NotifierProvider<ArtistFollowController, Map<String, ArtistFollowState>>(
      ArtistFollowController.new,
    );

final artistFollowProvider = Provider.family<ArtistFollowState, String>(
  (ref, id) => ref.watch(
    artistFollowControllerProvider.select(
      (states) => states[id] ?? const ArtistFollowState(),
    ),
  ),
);

final class ArtistFollowController
    extends Notifier<Map<String, ArtistFollowState>> {
  final Map<String, _FollowOperation> _operations = {};
  late ArtistRepository _repository;
  late ArtworkAccountScope _scope;
  int _generation = 0;
  int _revision = 0;

  int get snapshotRevision => _revision;

  @override
  Map<String, ArtistFollowState> build() {
    _repository = ref.watch(artistRepositoryProvider);
    _scope = ref.watch(artworkAccountScopeProvider);
    ref.watch(currentUserIdProvider);
    _generation++;
    _revision = 0;
    ref.onDispose(() {
      _generation++;
      for (final operation in _operations.values) {
        operation.cancellation.cancel();
        operation.complete();
      }
      _operations.clear();
    });
    return const {};
  }

  /// Card summaries can initialize a state without replacing newer changes.
  void seed(Artist artist) {
    final id = artist.id;
    if (id == null || id.isEmpty || state.containsKey(id)) return;
    acceptSnapshot(artist, requestRevision: _revision);
  }

  void acceptSnapshot(Artist artist, {required int requestRevision}) {
    final id = artist.id;
    if (!ref.mounted || id == null || id.isEmpty) return;
    final previous = state[id];
    if (_operations.containsKey(id) ||
        (previous != null && previous.revision > requestRevision)) {
      return;
    }
    // Missing fields do not erase a known relationship obtained elsewhere.
    if (artist.isFollowed == null && previous != null) return;
    _put(
      id,
      ArtistFollowState(
        hasSnapshot: true,
        isFollowed: artist.isFollowed,
        confirmedFollowed: artist.isFollowed,
        visibility:
            artist.isFollowed == true && previous?.confirmedFollowed == true
            ? previous?.visibility
            : null,
        revision: previous?.revision ?? 0,
      ),
    );
  }

  Future<void> setFollowed(
    String artistId,
    bool followed, {
    BookmarkVisibility visibility = BookmarkVisibility.public,
  }) {
    if (!ref.mounted) return Future.value();
    if (!_canWrite(artistId)) return Future.value();
    final existing = _operations[artistId];
    if (existing != null) {
      existing.desired = followed;
      existing.desiredVisibility = visibility;
      existing.revision = ++_revision;
      _publish(existing);
      return existing.completion.future;
    }
    final operation = _createOperation(artistId, followed, visibility);
    _publish(operation);
    unawaited(_runWrites(operation));
    return operation.completion.future;
  }

  Future<void> reconcile(String artistId) {
    if (!ref.mounted) return Future.value();
    if (artistId.trim().isEmpty) return Future.value();
    final active = _operations[artistId];
    if (active != null) return active.completion.future;
    final previous = state[artistId] ?? const ArtistFollowState();
    final operation = _createOperation(
      artistId,
      previous.isFollowed ?? false,
      previous.visibility ?? BookmarkVisibility.public,
    );
    final revision = operation.revision;
    _publish(operation, reconciling: true, showConfirmed: true);
    unawaited(_runReconciliation(operation, revision));
    return operation.completion.future;
  }

  bool _canWrite(String id) {
    final kind = id.trim().isEmpty
        ? AppFailureKind.invalidData
        : id == ref.read(currentUserIdProvider)
        ? AppFailureKind.permissionDenied
        : null;
    if (kind == null) return true;
    final previous = state[id] ?? const ArtistFollowState();
    _put(
      id,
      ArtistFollowState(
        hasSnapshot: previous.hasSnapshot,
        isFollowed: previous.confirmedFollowed,
        confirmedFollowed: previous.confirmedFollowed,
        visibility: previous.visibility,
        error: AppFailure(kind),
        revision: ++_revision,
      ),
    );
    return false;
  }

  _FollowOperation _createOperation(
    String id,
    bool followed,
    BookmarkVisibility visibility,
  ) {
    final previous = state[id] ?? const ArtistFollowState();
    final operation = _FollowOperation(
      artistId: id,
      repository: _repository,
      scope: _scope,
      generation: _generation,
      confirmed: previous.confirmedFollowed,
      confirmedVisibility: previous.visibility,
      desired: followed,
      desiredVisibility: visibility,
      revision: ++_revision,
    );
    _operations[id] = operation;
    return operation;
  }

  Future<void> _runWrites(_FollowOperation operation) async {
    try {
      while (_isCurrent(operation)) {
        final desired = operation.desired;
        final visibility = operation.desiredVisibility;
        final revision = operation.revision;
        if (operation.confirmed == desired &&
            (!desired || operation.confirmedVisibility == visibility)) {
          _finish(operation);
          return;
        }
        try {
          if (desired) {
            await operation.repository.addFollow(
              operation.artistId,
              visibility: visibility,
              cancellation: operation.cancellation,
            );
          } else {
            await operation.repository.removeFollow(
              operation.artistId,
              cancellation: operation.cancellation,
            );
          }
          if (!_isCurrent(operation)) return;
          operation.confirmed = desired;
          operation.confirmedVisibility = desired ? visibility : null;
          _publish(operation);
          _invalidateRelationships(operation.artistId);
        } catch (error) {
          if (!_isCurrent(operation)) return;
          final failure = _failure(error);
          if (_mayHaveCommitted(error)) {
            operation.confirmed = null;
            operation.confirmedVisibility = null;
            _publish(operation, reconciling: true, showConfirmed: true);
            final verificationFailure = await _verify(operation);
            if (!_isCurrent(operation)) return;
            _invalidateRelationships(operation.artistId);
            if (verificationFailure != null || operation.confirmed == null) {
              _finish(
                operation,
                error: verificationFailure ?? failure,
                needsConfirmation: true,
              );
              return;
            }
            // Re-reading resolves an uncertain request without replaying it.
            if (revision == operation.revision) {
              _finish(operation, error: failure);
              return;
            }
          } else if (revision == operation.revision) {
            _finish(operation, error: failure);
            return;
          }
        }
      }
    } finally {
      if (_isCurrent(operation)) _finish(operation);
      operation.complete();
    }
  }

  Future<void> _runReconciliation(
    _FollowOperation operation,
    int revision,
  ) async {
    try {
      final failure = await _verify(operation);
      if (!_isCurrent(operation)) return;
      if (failure != null || operation.confirmed == null) {
        _finish(operation, error: failure, needsConfirmation: true);
      } else if (operation.revision != revision) {
        _publish(operation);
        await _runWrites(operation);
      } else {
        _finish(operation);
      }
    } finally {
      if (_isCurrent(operation)) _finish(operation);
      operation.complete();
    }
  }

  Future<AppFailure?> _verify(_FollowOperation operation) async {
    try {
      final detail = await operation.repository.getDetail(
        operation.artistId,
        cancellation: operation.cancellation,
      );
      if (!_isCurrent(operation)) return null;
      operation.confirmed = detail.artist.isFollowed;
      operation.confirmedVisibility = null;
      return detail.artist.isFollowed == null
          ? const AppFailure(AppFailureKind.invalidData)
          : null;
    } catch (error) {
      if (!_isCurrent(operation)) return null;
      operation.confirmed = null;
      operation.confirmedVisibility = null;
      return _failure(error);
    }
  }

  void _publish(
    _FollowOperation operation, {
    bool reconciling = false,
    bool showConfirmed = false,
  }) {
    _put(
      operation.artistId,
      ArtistFollowState(
        hasSnapshot: true,
        isFollowed: showConfirmed ? operation.confirmed : operation.desired,
        confirmedFollowed: operation.confirmed,
        visibility: operation.confirmedVisibility,
        isSaving: !reconciling,
        isReconciling: reconciling,
        needsConfirmation: reconciling && operation.confirmed == null,
        revision: operation.revision,
      ),
    );
  }

  void _finish(
    _FollowOperation operation, {
    AppFailure? error,
    bool needsConfirmation = false,
  }) {
    if (!_isCurrent(operation)) return;
    _operations.remove(operation.artistId);
    _put(
      operation.artistId,
      ArtistFollowState(
        hasSnapshot: true,
        isFollowed: operation.confirmed,
        confirmedFollowed: operation.confirmed,
        visibility: operation.confirmedVisibility,
        needsConfirmation: needsConfirmation,
        error: error,
        // Reads started while the mutation was running must remain stale.
        revision: ++_revision,
      ),
    );
    operation.complete();
  }

  void _invalidateRelationships(String artistId) {
    for (final visibility in BookmarkVisibility.values) {
      ref.invalidate(
        novelFeedProvider(
          NovelQuery(kind: NovelFeedKind.following, visibility: visibility),
        ),
      );
    }
    final userId = ref.read(currentUserIdProvider);
    if (userId != null) {
      for (final visibility in BookmarkVisibility.values) {
        ref.invalidate(
          artistListProvider(
            ArtistQuery.following(userId: userId, visibility: visibility),
          ),
        );
      }
      ref.invalidate(artistDetailProvider(userId));
    }
    ref.invalidate(artistListProvider(ArtistQuery.followers(artistId)));
    ref.invalidate(artworkFeedProvider(const FeedQuery.following()));
    ref.invalidate(
      artworkFeedProvider(
        const FeedQuery.following(visibility: BookmarkVisibility.private),
      ),
    );
  }

  void _put(String id, ArtistFollowState value) {
    state = Map.unmodifiable({...state, id: value});
  }

  bool _isCurrent(_FollowOperation operation) =>
      ref.mounted &&
      operation.generation == _generation &&
      identical(_operations[operation.artistId], operation) &&
      operation.scope == ref.read(artworkAccountScopeProvider) &&
      identical(operation.repository, ref.read(artistRepositoryProvider));

  AppFailure _failure(Object error) =>
      error is AppFailure ? error : const AppFailure(AppFailureKind.unknown);

  bool _mayHaveCommitted(Object error) => switch (error) {
    AppFailure(:final kind) => const {
      AppFailureKind.network,
      AppFailureKind.timeout,
      AppFailureKind.serviceUnavailable,
      AppFailureKind.invalidData,
      AppFailureKind.unknown,
    }.contains(kind),
    _ => true,
  };
}

final class _FollowOperation {
  _FollowOperation({
    required this.artistId,
    required this.repository,
    required this.scope,
    required this.generation,
    required this.confirmed,
    required this.confirmedVisibility,
    required this.desired,
    required this.desiredVisibility,
    required this.revision,
  });

  final String artistId;
  final ArtistRepository repository;
  final ArtworkAccountScope scope;
  final int generation;
  final cancellation = CancellationSignal();
  final completion = Completer<void>();
  bool? confirmed;
  BookmarkVisibility? confirmedVisibility;
  bool desired;
  BookmarkVisibility desiredVisibility;
  int revision;

  void complete() {
    if (!completion.isCompleted) completion.complete();
  }
}

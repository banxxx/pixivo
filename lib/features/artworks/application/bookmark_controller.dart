import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/app_data_mode.dart';
import '../../../core/errors/app_failure.dart';
import '../../../core/network/cancellation_signal.dart';
import '../../artists/application/artist_providers.dart';
import '../../auth/application/auth_providers.dart';
import '../../settings/application/interaction_preferences_provider.dart';
import '../domain/artwork.dart';
import '../domain/artwork_repository.dart';
import '../domain/bookmark_detail.dart';
import '../domain/bookmark_visibility.dart';
import 'artwork_account_scope.dart';
import 'artwork_providers.dart';

final class BookmarkState {
  BookmarkState({
    this.hasSnapshot = false,
    this.isBookmarked,
    this.confirmedBookmarked,
    this.hasDetail = false,
    this.visibility,
    List<String>? tags,
    this.bookmarkCount,
    this.isSaving = false,
    this.isReconciling = false,
    this.needsConfirmation = false,
    this.error,
    this.revision = 0,
  }) : tags = tags == null ? null : List.unmodifiable(tags);

  final bool hasSnapshot;
  final bool? isBookmarked;
  final bool? confirmedBookmarked;
  final bool hasDetail;
  final BookmarkVisibility? visibility;
  final List<String>? tags;
  final int? bookmarkCount;
  final bool isSaving;
  final bool isReconciling;
  final bool needsConfirmation;
  final AppFailure? error;
  final int revision;
}

final bookmarkControllerProvider =
    NotifierProvider<BookmarkController, Map<String, BookmarkState>>(
      BookmarkController.new,
    );

final _emptyBookmarkState = BookmarkState();

final bookmarkProvider = Provider.family<BookmarkState, String>(
  (ref, id) => ref.watch(
    bookmarkControllerProvider.select(
      (states) => states[id] ?? _emptyBookmarkState,
    ),
  ),
);

/// Collection pages refresh after writes without resetting unrelated feeds.
final bookmarkCollectionsRevisionProvider =
    NotifierProvider<BookmarkCollectionsRevision, int>(
      BookmarkCollectionsRevision.new,
    );

final class BookmarkCollectionsRevision extends Notifier<int> {
  @override
  int build() {
    ref.watch(artworkAccountScopeProvider);
    return 0;
  }

  void changed() => state++;
}

final class BookmarkBatchResult {
  BookmarkBatchResult({
    required List<String> successfulIds,
    required Map<String, AppFailure> failures,
    this.cancelled = false,
  }) : successfulIds = List.unmodifiable(successfulIds),
       failures = Map.unmodifiable(failures);

  final List<String> successfulIds;
  final Map<String, AppFailure> failures;
  final bool cancelled;
}

final class BookmarkController extends Notifier<Map<String, BookmarkState>> {
  final Map<String, _BookmarkOperation> _operations = {};
  late ArtworkRepository _repository;
  late ArtworkAccountScope _scope;
  int _generation = 0;
  int _revision = 0;

  int get snapshotRevision => _revision;

  @override
  Map<String, BookmarkState> build() {
    _repository = ref.watch(artworkRepositoryProvider);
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

  void seed(Artwork artwork) {
    if (!state.containsKey(artwork.id)) {
      acceptSnapshot(artwork, requestRevision: _revision);
    }
  }

  void acceptSnapshot(Artwork artwork, {required int requestRevision}) {
    if (!_accepts(artwork.id, requestRevision)) return;
    final previous = state[artwork.id];
    final saved = artwork.isBookmarked ?? previous?.confirmedBookmarked;
    final sameSaved = saved == true && previous?.confirmedBookmarked == true;
    _put(
      artwork.id,
      BookmarkState(
        hasSnapshot: true,
        isBookmarked: saved,
        confirmedBookmarked: saved,
        hasDetail: saved == false || (sameSaved && previous!.hasDetail),
        visibility: sameSaved ? previous?.visibility : null,
        tags: saved == false
            ? const []
            : sameSaved
            ? previous?.tags
            : null,
        bookmarkCount: artwork.bookmarkCount ?? previous?.bookmarkCount,
        needsConfirmation:
            previous?.needsConfirmation == true && saved != false,
        error: previous?.needsConfirmation == true && saved != false
            ? previous?.error
            : null,
        revision: previous?.revision ?? 0,
      ),
    );
  }

  void acceptTagEdits(Map<String, BookmarkDetail> changes) {
    final next = {...state};
    final revision = ++_revision;
    for (final entry in changes.entries) {
      final previous = state[entry.key];
      if (_operations.containsKey(entry.key) ||
          previous?.needsConfirmation == true) {
        continue;
      }
      next[entry.key] = BookmarkState(
        hasSnapshot: true,
        hasDetail: true,
        isBookmarked: true,
        confirmedBookmarked: true,
        visibility: entry.value.visibility,
        tags: entry.value.tags,
        bookmarkCount: previous?.bookmarkCount,
        revision: revision,
      );
    }
    state = next;
    ref.read(bookmarkCollectionsRevisionProvider.notifier).changed();
  }

  void acceptDetail(
    String id,
    BookmarkDetail detail, {
    required int requestRevision,
  }) {
    if (!_accepts(id, requestRevision)) return;
    final previous = state[id];
    _put(
      id,
      BookmarkState(
        hasSnapshot: true,
        isBookmarked: detail.isBookmarked,
        confirmedBookmarked: detail.isBookmarked,
        hasDetail: true,
        visibility: detail.isBookmarked ? detail.visibility : null,
        tags: detail.isBookmarked ? detail.tags : const [],
        bookmarkCount: _countAfter(
          previous?.bookmarkCount,
          previous?.confirmedBookmarked,
          detail.isBookmarked,
        ),
        revision: previous?.revision ?? 0,
      ),
    );
  }

  bool _accepts(String id, int revision) =>
      ref.mounted &&
      !_operations.containsKey(id) &&
      (state[id]?.revision ?? 0) <= revision;

  Future<void> setBookmarked(
    String id,
    bool bookmarked, {
    BookmarkVisibility visibility = BookmarkVisibility.public,
    List<String>? tags,
    bool Function()? allowAdditionFeedback,
  }) {
    if (!ref.mounted || !_canWrite(id)) return Future.value();
    final desiredTags = tags == null
        ? null
        : List<String>.unmodifiable({...tags});
    final existing = _operations[id];
    if (existing != null) {
      existing.desired = bookmarked;
      existing.desiredVisibility = visibility;
      existing.desiredTags = desiredTags;
      existing.allowAdditionFeedback = allowAdditionFeedback;
      existing.revision = ++_revision;
      _publish(existing);
      return existing.completion.future;
    }
    final operation = _create(id, bookmarked, visibility, desiredTags)
      ..allowAdditionFeedback = allowAdditionFeedback;
    _publish(operation);
    unawaited(_runWrites(operation));
    return operation.completion.future;
  }

  Future<void> reconcile(String id) {
    if (!ref.mounted || id.trim().isEmpty) return Future.value();
    final existing = _operations[id];
    if (existing != null) return existing.completion.future;
    final previous = state[id];
    final operation = _create(
      id,
      previous?.confirmedBookmarked ?? false,
      previous?.visibility ?? BookmarkVisibility.public,
      previous?.tags,
    );
    final revision = operation.revision;
    _publish(operation, reconciling: true);
    unawaited(_runReconciliation(operation, revision));
    return operation.completion.future;
  }

  Future<BookmarkBatchResult> addTagToBookmarks(
    Iterable<String> ids,
    String name, {
    BookmarkVisibility? requiredVisibility,
  }) async {
    final selected = ids.toSet().toList(growable: false);
    final tag = name.trim();
    final successful = <String>[];
    final failures = <String, AppFailure>{};
    final generation = _generation;
    final scope = _scope;
    var cancelled = false;
    for (final id in selected) {
      if (!ref.mounted ||
          generation != _generation ||
          scope != ref.read(artworkAccountScopeProvider)) {
        cancelled = true;
        failures[id] = const AppFailure(AppFailureKind.authenticationRequired);
        continue;
      }
      if (tag.isEmpty || RegExp(r'\s').hasMatch(tag)) {
        failures[id] = const AppFailure(AppFailureKind.invalidData);
        continue;
      }
      await reconcile(id);
      if (!ref.mounted ||
          generation != _generation ||
          scope != ref.read(artworkAccountScopeProvider)) {
        cancelled = true;
        failures[id] = const AppFailure(AppFailureKind.authenticationRequired);
        continue;
      }
      final current = state[id];
      if (current?.error != null || current?.needsConfirmation == true) {
        failures[id] =
            current?.error ?? const AppFailure(AppFailureKind.invalidData);
        continue;
      }
      if (current?.confirmedBookmarked != true ||
          current?.visibility == null ||
          (requiredVisibility != null &&
              current?.visibility != requiredVisibility) ||
          current?.tags == null) {
        failures[id] = const AppFailure(AppFailureKind.invalidData);
        continue;
      }
      if (current!.tags!.contains(tag)) {
        successful.add(id);
        continue;
      }
      if (current.tags!.length >= 10) {
        failures[id] = const AppFailure(AppFailureKind.invalidData);
        continue;
      }
      await setBookmarked(
        id,
        true,
        visibility: current.visibility!,
        tags: [...current.tags!, tag],
      );
      if (!ref.mounted ||
          generation != _generation ||
          scope != ref.read(artworkAccountScopeProvider)) {
        cancelled = true;
        failures[id] = const AppFailure(AppFailureKind.authenticationRequired);
        continue;
      }
      final result = state[id]!;
      if (result.error == null &&
          !result.needsConfirmation &&
          result.confirmedBookmarked == true &&
          result.tags?.contains(tag) == true) {
        successful.add(id);
      } else {
        failures[id] = result.error ?? const AppFailure(AppFailureKind.unknown);
      }
    }
    return BookmarkBatchResult(
      successfulIds: successful,
      failures: failures,
      cancelled: cancelled,
    );
  }

  bool _canWrite(String id) {
    final online = ref.read(appDataModeProvider) == AppDataMode.online;
    final failure = id.trim().isEmpty
        ? const AppFailure(AppFailureKind.invalidData)
        : online && !ref.read(authStateProvider).hasSession
        ? const AppFailure(AppFailureKind.authenticationRequired)
        : null;
    if (failure == null) return true;
    final previous = state[id];
    _put(
      id,
      BookmarkState(
        hasSnapshot: previous?.hasSnapshot ?? false,
        isBookmarked: previous?.confirmedBookmarked,
        confirmedBookmarked: previous?.confirmedBookmarked,
        hasDetail: previous?.hasDetail ?? false,
        visibility: previous?.visibility,
        tags: previous?.tags,
        bookmarkCount: previous?.bookmarkCount,
        error: failure,
        revision: ++_revision,
      ),
    );
    return false;
  }

  _BookmarkOperation _create(
    String id,
    bool bookmarked,
    BookmarkVisibility visibility,
    List<String>? tags,
  ) {
    final previous = state[id];
    final operation = _BookmarkOperation(
      id: id,
      repository: _repository,
      scope: _scope,
      generation: _generation,
      confirmed: previous?.confirmedBookmarked,
      confirmedVisibility: previous?.visibility,
      confirmedTags: previous?.tags,
      confirmedCount: previous?.bookmarkCount,
      desired: bookmarked,
      desiredVisibility: visibility,
      desiredTags: tags,
      revision: ++_revision,
    );
    _operations[id] = operation;
    return operation;
  }

  Future<void> _runWrites(_BookmarkOperation operation) async {
    try {
      while (_isCurrent(operation)) {
        // Preserve existing tags when only the visibility or saved state changes.
        if (operation.desired &&
            operation.desiredTags == null &&
            operation.confirmed != false &&
            operation.confirmedTags == null) {
          _publish(operation, reconciling: true);
          final failure = await _verify(operation);
          if (!_isCurrent(operation)) return;
          if (failure != null) {
            _finish(operation, error: failure, needsConfirmation: true);
            return;
          }
        }
        final desired = operation.desired;
        final visibility = operation.desiredVisibility;
        final tags =
            operation.desiredTags ?? operation.confirmedTags ?? const [];
        final revision = operation.revision;
        if (operation.confirmed == desired &&
            (!desired ||
                operation.confirmedVisibility == visibility &&
                    _sameTags(operation.confirmedTags, tags))) {
          _finish(operation);
          return;
        }
        _publish(operation);
        try {
          if (desired) {
            await operation.repository.addBookmark(
              operation.id,
              visibility: visibility,
              tags: tags,
              cancellation: operation.cancellation,
            );
          } else {
            await operation.repository.removeBookmark(
              operation.id,
              cancellation: operation.cancellation,
            );
          }
          if (!_isCurrent(operation)) return;
          operation.confirmedCount = _countAfter(
            operation.confirmedCount,
            operation.confirmed,
            desired,
          );
          if (desired && operation.confirmed == false) operation.added = true;
          operation.confirmed = desired;
          operation.confirmedVisibility = desired ? visibility : null;
          operation.confirmedTags = desired ? tags : const [];
          _publish(operation);
          _collectionsChanged();
        } catch (error) {
          if (!_isCurrent(operation)) return;
          operation.uncertain = true;
          final failure = _failure(error);
          if (_mayHaveCommitted(error)) {
            _publish(operation, reconciling: true);
            final verificationFailure = await _verify(operation);
            if (!_isCurrent(operation)) return;
            _collectionsChanged();
            if (verificationFailure != null) {
              operation.confirmed = null;
              operation.confirmedVisibility = null;
              operation.confirmedTags = null;
              operation.confirmedCount = null;
              _finish(
                operation,
                error: verificationFailure,
                needsConfirmation: true,
              );
              return;
            }
            if (revision == operation.revision) {
              final matched =
                  operation.confirmed == desired &&
                  (!desired ||
                      operation.confirmedVisibility == visibility &&
                          _sameTags(operation.confirmedTags, tags));
              _finish(operation, error: matched ? null : failure);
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
    _BookmarkOperation operation,
    int revision,
  ) async {
    try {
      final failure = await _verify(operation);
      if (!_isCurrent(operation)) return;
      if (failure != null) {
        _finish(operation, error: failure, needsConfirmation: true);
      } else if (revision != operation.revision) {
        await _runWrites(operation);
      } else {
        _finish(operation);
        _collectionsChanged();
      }
    } finally {
      if (_isCurrent(operation)) _finish(operation);
      operation.complete();
    }
  }

  Future<AppFailure?> _verify(_BookmarkOperation operation) async {
    try {
      final detail = await operation.repository.getBookmarkDetail(
        operation.id,
        cancellation: operation.cancellation,
      );
      if (!_isCurrent(operation)) return null;
      operation.confirmedCount = _countAfter(
        operation.confirmedCount,
        operation.confirmed,
        detail.isBookmarked,
      );
      operation.confirmed = detail.isBookmarked;
      operation.confirmedVisibility = detail.isBookmarked
          ? detail.visibility
          : null;
      operation.confirmedTags = detail.isBookmarked ? detail.tags : const [];
      return null;
    } catch (error) {
      return _failure(error);
    }
  }

  void _publish(_BookmarkOperation operation, {bool reconciling = false}) {
    _put(
      operation.id,
      BookmarkState(
        hasSnapshot: true,
        isBookmarked: reconciling ? operation.confirmed : operation.desired,
        confirmedBookmarked: operation.confirmed,
        hasDetail: operation.confirmedTags != null,
        visibility: operation.confirmedVisibility,
        tags: operation.confirmedTags,
        bookmarkCount: reconciling
            ? operation.confirmedCount
            : _countAfter(
                operation.confirmedCount,
                operation.confirmed,
                operation.desired,
              ),
        isSaving: !reconciling,
        isReconciling: reconciling,
        revision: operation.revision,
      ),
    );
  }

  void _finish(
    _BookmarkOperation operation, {
    AppFailure? error,
    bool needsConfirmation = false,
  }) {
    if (!_isCurrent(operation)) return;
    _operations.remove(operation.id);
    if (error == null &&
        !needsConfirmation &&
        operation.added &&
        !operation.uncertain &&
        operation.confirmed == true &&
        operation.desired &&
        (operation.allowAdditionFeedback?.call() ?? true)) {
      ref
          .read(bookmarkFeedbackProvider.notifier)
          .confirmedAddition(visibility: operation.confirmedVisibility);
    }
    _put(
      operation.id,
      BookmarkState(
        hasSnapshot: true,
        isBookmarked: operation.confirmed,
        confirmedBookmarked: operation.confirmed,
        hasDetail: operation.confirmedTags != null,
        visibility: operation.confirmedVisibility,
        tags: operation.confirmedTags,
        bookmarkCount: operation.confirmedCount,
        needsConfirmation: needsConfirmation,
        error: error,
        revision: ++_revision,
      ),
    );
    operation.complete();
  }

  void _collectionsChanged() {
    ref.read(bookmarkCollectionsRevisionProvider.notifier).changed();
    final userId = ref.read(currentUserIdProvider);
    if (userId != null) ref.invalidate(artistDetailProvider(userId));
  }

  void _put(String id, BookmarkState value) =>
      state = Map.unmodifiable({...state, id: value});

  bool _isCurrent(_BookmarkOperation operation) =>
      ref.mounted &&
      operation.generation == _generation &&
      identical(_operations[operation.id], operation) &&
      operation.scope == ref.read(artworkAccountScopeProvider) &&
      identical(operation.repository, ref.read(artworkRepositoryProvider));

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

int? _countAfter(int? count, bool? before, bool after) {
  if (count == null || before == null || before == after) return count;
  final updated = count + (after ? 1 : -1);
  return updated < 0 ? 0 : updated;
}

bool _sameTags(List<String>? first, List<String> second) =>
    first != null &&
    first.length == second.length &&
    first.every(second.contains);

final class _BookmarkOperation {
  _BookmarkOperation({
    required this.id,
    required this.repository,
    required this.scope,
    required this.generation,
    required this.confirmed,
    required this.confirmedVisibility,
    required this.confirmedTags,
    required this.confirmedCount,
    required this.desired,
    required this.desiredVisibility,
    required this.desiredTags,
    required this.revision,
  });

  final String id;
  final ArtworkRepository repository;
  final ArtworkAccountScope scope;
  final int generation;
  final cancellation = CancellationSignal();
  final completion = Completer<void>();
  bool? confirmed;
  BookmarkVisibility? confirmedVisibility;
  List<String>? confirmedTags;
  int? confirmedCount;
  bool desired;
  BookmarkVisibility desiredVisibility;
  List<String>? desiredTags;
  int revision;
  // An expired editor still commits the write, but no longer owns feedback.
  bool Function()? allowAdditionFeedback;
  bool added = false;
  bool uncertain = false;

  void complete() {
    if (!completion.isCompleted) completion.complete();
  }
}

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/errors/app_failure.dart';
import '../../../core/network/cancellation_signal.dart';
import '../../../core/pagination/page_cursor.dart';
import '../../../core/pagination/page_list_controller.dart';
import '../../../core/pagination/page_list_state.dart';
import '../../artworks/application/artwork_account_scope.dart';
import '../../auth/application/auth_providers.dart';
import '../data/demo_comment_repository.dart';
import '../domain/comment.dart';
import '../domain/comment_repository.dart';

final commentRepositoryProvider = Provider<CommentRepository>(
  (ref) => DemoCommentRepository(),
);

final commentsProvider = NotifierProvider.autoDispose
    .family<CommentsController, PageListState<Comment>, CommentQuery>(
      CommentsController.new,
    );

final class CommentsController extends PageListController<Comment> {
  CommentsController(this.query);
  final CommentQuery query;
  @override
  PageListState<Comment> build() {
    final repository = ref.watch(commentRepositoryProvider);
    final scope = ref.watch(artworkAccountScopeProvider);
    return initialize(
      identity: (repository, scope),
      readIdentity: () => (
        ref.read(commentRepositoryProvider),
        ref.read(artworkAccountScopeProvider),
      ),
      loadPage: ({cursor, cancellation}) => repository.fetchComments(
        query,
        cursor: cursor,
        cancellation: cancellation,
      ),
      itemId: (comment) => comment.id,
    );
  }
}

final commentStampsProvider = FutureProvider.autoDispose<List<CommentStamp>>((
  ref,
) {
  ref.watch(artworkAccountScopeProvider);
  final cancellation = CancellationSignal();
  ref.onDispose(cancellation.cancel);
  return ref
      .watch(commentRepositoryProvider)
      .fetchStamps(cancellation: cancellation);
}, retry: (_, _) => null);

enum CommentSubmissionPhase {
  idle,
  preparing,
  sending,
  checking,
  sent,
  failed,
  uncertain,
}

final class CommentSubmissionState {
  const CommentSubmissionState({
    this.phase = CommentSubmissionPhase.idle,
    this.draft = const CommentDraft(),
    this.failure,
    this.posted,
  });
  final CommentSubmissionPhase phase;
  final CommentDraft draft;
  final AppFailure? failure;
  final Comment? posted;
  bool get isBusy =>
      phase == CommentSubmissionPhase.preparing ||
      phase == CommentSubmissionPhase.sending ||
      phase == CommentSubmissionPhase.checking;
  bool get isUncertain => phase == CommentSubmissionPhase.uncertain;
  bool get canEdit => !isBusy && !isUncertain;
}

/// Pending outcomes and drafts survive leaving the page, within this account.
final commentSubmissionProvider =
    NotifierProvider.family<
      CommentSubmissionController,
      CommentSubmissionState,
      CommentQuery
    >(CommentSubmissionController.new);

final class CommentSubmissionController
    extends Notifier<CommentSubmissionState> {
  CommentSubmissionController(this.query);
  final CommentQuery query;
  late CommentRepository _repository;
  late ArtworkAccountScope _scope;
  CancellationSignal? _active;
  Set<String> _baseline = {};
  DateTime? _startedAt;
  String? _authorId;
  int _generation = 0;

  @override
  CommentSubmissionState build() {
    _repository = ref.watch(commentRepositoryProvider);
    _scope = ref.watch(artworkAccountScopeProvider);
    ref.watch(currentUserIdProvider);
    _generation++;
    _active?.cancel();
    _baseline = {};
    _startedAt = null;
    _authorId = null;
    ref.onDispose(() {
      _generation++;
      _active?.cancel();
    });
    return const CommentSubmissionState();
  }

  void setDraft(CommentDraft draft) {
    if (!state.canEdit) return;
    state = CommentSubmissionState(draft: draft);
  }

  Future<void> submit() async {
    if (!state.canEdit || !state.draft.isValid) return;
    _authorId = ref.read(currentUserIdProvider);
    if (_authorId == null) {
      state = CommentSubmissionState(
        phase: CommentSubmissionPhase.failed,
        draft: state.draft,
        failure: const AppFailure(AppFailureKind.authenticationRequired),
      );
      return;
    }
    final generation = ++_generation;
    final cancellation = CancellationSignal();
    _active = cancellation;
    final draft = state.draft;
    state = CommentSubmissionState(
      phase: CommentSubmissionPhase.preparing,
      draft: draft,
    );
    try {
      final before = await _repository.fetchComments(
        query,
        cancellation: cancellation,
      );
      if (!_current(generation)) return;
      _baseline = {for (final comment in before.items) comment.id};
    } catch (error) {
      if (_current(generation)) _failed(draft, error);
      return; // Nothing was posted: retrying this draft is safe.
    }
    _startedAt = DateTime.now().toUtc();
    state = CommentSubmissionState(
      phase: CommentSubmissionPhase.sending,
      draft: draft,
    );
    try {
      final posted = await _repository.addComment(
        query,
        draft,
        cancellation: cancellation,
      );
      if (!_current(generation)) return;
      if (!draft.matches(posted) ||
          posted.author.id != _authorId ||
          _baseline.contains(posted.id)) {
        throw const AppFailure(AppFailureKind.invalidData);
      }
      _confirmed(posted);
    } catch (error) {
      if (!_current(generation)) return;
      if (error is AppFailure &&
          {
            AppFailureKind.authenticationRequired,
            AppFailureKind.permissionDenied,
            AppFailureKind.notFound,
            AppFailureKind.rateLimited,
          }.contains(error.kind)) {
        _failed(draft, error);
      } else {
        state = CommentSubmissionState(
          phase: CommentSubmissionPhase.uncertain,
          draft: draft,
          failure: _failure(error),
        );
        await checkOutcome();
      }
    }
  }

  Future<void> checkOutcome() async {
    if (!state.isUncertain || _startedAt == null) return;
    final generation = _generation;
    final draft = state.draft;
    final cancellation = _active ??= CancellationSignal();
    state = CommentSubmissionState(
      phase: CommentSubmissionPhase.checking,
      draft: draft,
    );
    try {
      PageCursor? cursor;
      final seen = <PageCursor>{};
      final candidates = <String, Comment>{};
      // Bounded read-only reconciliation. A miss never permits automatic POST.
      for (var page = 0; page < 5; page++) {
        final result = await _repository.fetchComments(
          query,
          cursor: cursor,
          cancellation: cancellation,
        );
        if (!_current(generation)) return;
        for (final item in result.items) {
          if (!_baseline.contains(item.id) &&
              item.author.id == _authorId &&
              draft.matches(item) &&
              item.createdAt != null &&
              !item.createdAt!.isBefore(
                _startedAt!.subtract(const Duration(seconds: 30)),
              )) {
            candidates[item.id] = item;
          }
        }
        cursor = result.nextCursor;
        if (cursor == null || !seen.add(cursor)) break;
      }
      if (candidates.length == 1) {
        _confirmed(candidates.values.single);
        return;
      }
    } catch (error) {
      if (!_current(generation)) return;
      state = CommentSubmissionState(
        phase: CommentSubmissionPhase.uncertain,
        draft: draft,
        failure: _failure(error),
      );
      return;
    }
    if (_current(generation)) {
      state = CommentSubmissionState(
        phase: CommentSubmissionPhase.uncertain,
        draft: draft,
      );
    }
  }

  /// Called only after the user explicitly acknowledges the duplicate risk.
  void acknowledgeUnknownOutcome() {
    if (!state.isUncertain) return;
    state = CommentSubmissionState(draft: state.draft);
  }

  void _confirmed(Comment posted) {
    state = CommentSubmissionState(
      phase: CommentSubmissionPhase.sent,
      posted: posted,
    );
    ref.invalidate(commentsProvider(query));
    if (query.parentId != null) {
      ref.invalidate(commentsProvider(query.root));
    }
  }

  void _failed(CommentDraft draft, Object error) =>
      state = CommentSubmissionState(
        phase: CommentSubmissionPhase.failed,
        draft: draft,
        failure: _failure(error),
      );
  bool _current(int generation) =>
      ref.mounted &&
      generation == _generation &&
      _scope == ref.read(artworkAccountScopeProvider) &&
      _active?.isCancelled != true;
}

AppFailure _failure(Object error) =>
    error is AppFailure ? error : const AppFailure(AppFailureKind.unknown);

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/demo_interactions.dart';
import '../../../core/errors/app_failure.dart';
import '../../../core/network/cancellation_signal.dart';
import '../../../core/pagination/page_cursor.dart';
import '../../../core/pagination/page_list_controller.dart';
import '../../../core/pagination/page_list_state.dart';
import '../../artworks/application/artwork_account_scope.dart';
import '../../artworks/application/artwork_providers.dart';
import '../../content_control/application/demo_blocks.dart';
import '../../auth/application/auth_providers.dart';
import '../../novels/application/novel_providers.dart';
import '../data/demo_comment_repository.dart';
import '../domain/comment.dart';
import '../domain/comment_repository.dart';

final commentRepositoryProvider = Provider<CommentRepository>((ref) {
  final demo = ref.watch(demoInteractionsProvider);
  if (demo) {
    ref.watch(artworkAccountScopeProvider);
    ref.watch(currentUserIdProvider);
  }
  return DemoCommentRepository(sampleNovelComments: demo);
});

final commentWriteAccessProvider = Provider.autoDispose
    .family<bool, CommentQuery>((ref, query) {
      if (query.resource != CommentResource.novel) {
        final blocked = ref.watch(demoBlocksProvider);
        if (blocked == null || blocked.isEmpty) return true;
        final id = ref
            .watch(artworkProvider(query.artworkId))
            .asData
            ?.value
            .artwork
            .artist
            .id;
        return id != null && !blocked.containsKey(id);
      }
      final novel = ref
          .watch(novelDetailProvider(query.artworkId))
          .asData
          ?.value;
      return novel != null && ref.watch(novelGateProvider(novel)) == null;
    });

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
    final user = ref.watch(currentUserIdProvider);
    return initialize(
      identity: (repository, scope, user),
      readIdentity: () => (
        ref.read(commentRepositoryProvider),
        ref.read(artworkAccountScopeProvider),
        ref.read(currentUserIdProvider),
      ),
      loadPage: ({cursor, cancellation}) => repository
          .fetchComments(query, cursor: cursor, cancellation: cancellation)
          .timeout(
            const Duration(seconds: 20),
            onTimeout: () {
              cancellation?.cancel();
              throw const AppFailure(AppFailureKind.timeout);
            },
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
      .fetchStamps(cancellation: cancellation)
      .timeout(
        const Duration(seconds: 20),
        onTimeout: () {
          cancellation.cancel();
          throw const AppFailure(AppFailureKind.timeout);
        },
      );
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
  String _retainedText = '';
  String get textDraft =>
      state.draft.stampId == null ? state.draft.text : _retainedText;

  @override
  CommentSubmissionState build() {
    _repository = ref.watch(commentRepositoryProvider);
    _scope = ref.watch(artworkAccountScopeProvider);
    ref.watch(currentUserIdProvider);
    if (query.resource == CommentResource.novel) {
      ref.watch(novelRepositoryProvider);
      ref.listen(commentWriteAccessProvider(query), (_, allowed) {
        if (!allowed) suspend();
      });
    }
    _generation++;
    _active?.cancel();
    _baseline = {};
    _startedAt = null;
    _authorId = null;
    _retainedText = '';
    ref.onDispose(() {
      _generation++;
      _active?.cancel();
    });
    return const CommentSubmissionState();
  }

  void setDraft(CommentDraft draft) {
    if (!state.canEdit) return;
    if (draft.stampId == null) _retainedText = draft.text;
    state = CommentSubmissionState(draft: draft);
  }

  void selectStamp(String id) {
    if (!state.canEdit || id.isEmpty) return;
    if (state.draft.stampId == null) _retainedText = state.draft.text;
    setDraft(CommentDraft(stampId: id));
  }

  void useTextDraft() {
    if (state.canEdit) setDraft(CommentDraft(text: _retainedText));
  }

  void discardDraft() {
    if (!state.canEdit) return;
    _retainedText = '';
    state = const CommentSubmissionState();
  }

  /// A content gate can close while a write is in flight. Do not replay it
  /// after the user reveals the work; a late response no longer owns state.
  void suspend() {
    if (!state.isBusy) return;
    final mayHaveWritten = state.phase != CommentSubmissionPhase.preparing;
    ++_generation;
    _active?.cancel();
    state = CommentSubmissionState(
      phase: mayHaveWritten
          ? CommentSubmissionPhase.uncertain
          : CommentSubmissionPhase.failed,
      draft: state.draft,
      failure: const AppFailure(AppFailureKind.permissionDenied),
    );
  }

  Future<void> submit() async {
    if (!state.canEdit || !state.draft.isValid) return;
    if (!ref.read(commentWriteAccessProvider(query))) {
      _failed(state.draft, const AppFailure(AppFailureKind.permissionDenied));
      return;
    }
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
      final before = await _repository
          .fetchComments(query, cancellation: cancellation)
          .timeout(
            const Duration(seconds: 20),
            onTimeout: () {
              cancellation.cancel();
              throw const AppFailure(AppFailureKind.timeout);
            },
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
      final posted = await _repository
          .addComment(query, draft, cancellation: cancellation)
          .timeout(
            const Duration(seconds: 30),
            onTimeout: () {
              cancellation.cancel();
              throw const AppFailure(AppFailureKind.timeout);
            },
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
    if (!state.isUncertain ||
        _startedAt == null ||
        !ref.read(commentWriteAccessProvider(query))) {
      return;
    }
    final generation = _generation;
    final draft = state.draft;
    final cancellation = CancellationSignal();
    _active = cancellation;
    final deadline = Stopwatch()..start();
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
        final result = await _repository
            .fetchComments(query, cursor: cursor, cancellation: cancellation)
            .timeout(
              const Duration(seconds: 20) - deadline.elapsed,
              onTimeout: () {
                cancellation.cancel();
                throw const AppFailure(AppFailureKind.timeout);
              },
            );
        if (!_current(generation)) return;
        for (final item in result.items) {
          if (!_baseline.contains(item.id) &&
              item.author.id == _authorId &&
              draft.matches(item) &&
              item.createdAt != null &&
              !item.createdAt!.isAfter(
                _startedAt!.add(const Duration(minutes: 5)),
              ) &&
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
    final remaining = state.draft.stampId == null ? '' : _retainedText;
    _retainedText = remaining;
    state = CommentSubmissionState(
      phase: CommentSubmissionPhase.sent,
      draft: CommentDraft(text: remaining),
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
      identical(_repository, ref.read(commentRepositoryProvider)) &&
      _authorId == ref.read(currentUserIdProvider) &&
      ref.read(commentWriteAccessProvider(query));
}

AppFailure _failure(Object error) =>
    error is AppFailure ? error : const AppFailure(AppFailureKind.unknown);

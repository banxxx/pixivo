import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pixivo/core/errors/app_failure.dart';
import 'package:pixivo/core/network/cancellation_signal.dart';
import 'package:pixivo/core/pagination/page_cursor.dart';
import 'package:pixivo/core/pagination/page_result.dart';
import 'package:pixivo/features/artworks/application/artwork_account_scope.dart';
import 'package:pixivo/features/artworks/domain/artist.dart';
import 'package:pixivo/features/auth/application/auth_providers.dart';
import 'package:pixivo/features/comments/application/comment_providers.dart';
import 'package:pixivo/features/comments/domain/comment.dart';
import 'package:pixivo/features/comments/domain/comment_repository.dart';

void main() {
  late ProviderContainer container;
  late _Comments repository;
  const query = CommentQuery('100000001');
  setUp(() {
    repository = _Comments();
    container = ProviderContainer(
      overrides: [
        commentRepositoryProvider.overrideWithValue(repository),
        currentUserIdProvider.overrideWithValue('200000001'),
        artworkAccountScopeProvider.overrideWithValue(
          const ArtworkAccountScope(
            accountScope: 'synthetic-A',
            accountEpoch: 1,
          ),
        ),
      ],
    );
  });
  tearDown(() => container.dispose());
  CommentSubmissionController controller() =>
      container.read(commentSubmissionProvider(query).notifier);
  CommentSubmissionState state() =>
      container.read(commentSubmissionProvider(query));

  test(
    'validates drafts and coalesces repeated submit while sending',
    () async {
      final gate = Completer<Comment>();
      repository.post = (_, _) => gate.future;
      await controller().submit();
      expect(repository.writes, 0);
      controller().setDraft(const CommentDraft(text: 'hello'));
      final first = controller().submit();
      await controller().submit();
      await _settle(container);
      expect(state().phase, CommentSubmissionPhase.sending);
      expect(repository.writes, 1);
      controller().setDraft(const CommentDraft(text: 'changed during submit'));
      gate.complete(_comment('10'));
      await first;
      expect(state().phase, CommentSubmissionPhase.sent);
      expect(state().draft.text, isEmpty);
    },
  );

  test(
    'a committed POST with a lost response is confirmed by GET without replay',
    () async {
      repository.post = (_, draft) async {
        repository.items.add(_comment('10', text: draft.text));
        throw const AppFailure(AppFailureKind.timeout);
      };
      controller().setDraft(const CommentDraft(text: 'hello'));
      await controller().submit();
      expect(state().phase, CommentSubmissionPhase.sent);
      expect(state().posted?.id, '10');
      expect(repository.writes, 1);
      expect(repository.reads, 2);
    },
  );

  test(
    'unknown outcomes retain and lock drafts; verify performs only GET',
    () async {
      repository.post = (_, _) async =>
          throw const AppFailure(AppFailureKind.network);
      controller().setDraft(const CommentDraft(text: 'hello'));
      await controller().submit();
      expect(state().isUncertain, isTrue);
      expect(state().draft.text, 'hello');
      controller().setDraft(const CommentDraft(text: 'changed'));
      await controller().submit();
      await controller().checkOutcome();
      expect(state().draft.text, 'hello');
      expect(repository.writes, 1);
      expect(repository.reads, 3);
      controller().acknowledgeUnknownOutcome();
      expect(state().canEdit, isTrue);
      expect(state().draft.text, 'hello');
    },
  );

  test(
    'identical pre-existing comments cannot confirm a new submission',
    () async {
      repository.items.add(_comment('10'));
      repository.post = (_, _) async =>
          throw const AppFailure(AppFailureKind.timeout);
      controller().setDraft(const CommentDraft(text: 'hello'));
      await controller().submit();
      expect(state().isUncertain, isTrue);
    },
  );

  test('multiple matching new comments remain unconfirmed', () async {
    repository.post = (_, _) async {
      repository.items.addAll([_comment('10'), _comment('11')]);
      throw const AppFailure(AppFailureKind.invalidData);
    };
    controller().setDraft(const CommentDraft(text: 'hello'));
    await controller().submit();
    expect(state().isUncertain, isTrue);
    expect(repository.writes, 1);
  });

  test('definite permission failures keep an editable draft', () async {
    repository.post = (_, _) async =>
        throw const AppFailure(AppFailureKind.permissionDenied);
    controller().setDraft(const CommentDraft(text: 'hello'));
    await controller().submit();
    expect(state().phase, CommentSubmissionPhase.failed);
    expect(state().failure?.kind, AppFailureKind.permissionDenied);
    expect(state().draft.text, 'hello');
    expect(state().canEdit, isTrue);
    expect(repository.reads, 1);
  });

  test('baseline read failure never sends a comment', () async {
    repository.failReads = true;
    controller().setDraft(const CommentDraft(text: 'hello'));
    await controller().submit();
    expect(state().phase, CommentSubmissionPhase.failed);
    expect(repository.writes, 0);
    repository.failReads = false;
    await controller().submit();
    expect(state().phase, CommentSubmissionPhase.sent);
  });

  test(
    'verification failure preserves an uncertain draft for another GET',
    () async {
      repository.post = (_, _) async {
        repository.failReads = true;
        throw const AppFailure(AppFailureKind.timeout);
      };
      controller().setDraft(const CommentDraft(text: 'hello'));
      await controller().submit();
      expect(state().isUncertain, isTrue);
      repository.failReads = false;
      repository.items.add(_comment('10'));
      await controller().checkOutcome();
      expect(state().phase, CommentSubmissionPhase.sent);
      expect(repository.writes, 1);
    },
  );

  test(
    'reply submission uses its parent query and independent draft',
    () async {
      const reply = CommentQuery('100000001', parentId: '8');
      final replies = container.read(commentSubmissionProvider(reply).notifier);
      controller().setDraft(const CommentDraft(text: 'root draft'));
      replies.setDraft(const CommentDraft(stampId: '101'));
      await replies.submit();
      expect(repository.lastQuery, reply);
      expect(
        container.read(commentSubmissionProvider(reply)).phase,
        CommentSubmissionPhase.sent,
      );
      expect(state().draft.text, 'root draft');
    },
  );

  test(
    'an old account cannot publish a late result into the new account state',
    () async {
      final gate = Completer<Comment>();
      repository.post = (_, _) => gate.future;
      controller().setDraft(const CommentDraft(text: 'hello'));
      final pending = controller().submit();
      await _settle(container);
      container.updateOverrides([
        commentRepositoryProvider.overrideWithValue(repository),
        currentUserIdProvider.overrideWithValue('200000002'),
        artworkAccountScopeProvider.overrideWithValue(
          const ArtworkAccountScope(
            accountScope: 'synthetic-B',
            accountEpoch: 2,
          ),
        ),
      ]);
      await _settle(container);
      gate.complete(_comment('10'));
      await pending;
      expect(state().phase, CommentSubmissionPhase.idle);
      expect(state().draft.text, isEmpty);
      expect(repository.lastCancellation?.isCancelled, isTrue);
    },
  );

  test('signed-out submissions perform no network operation', () async {
    container.updateOverrides([
      commentRepositoryProvider.overrideWithValue(repository),
      currentUserIdProvider.overrideWithValue(null),
      artworkAccountScopeProvider.overrideWithValue(
        const ArtworkAccountScope(accountScope: 'signed-out', accountEpoch: 2),
      ),
    ]);
    controller().setDraft(const CommentDraft(text: 'hello'));
    await controller().submit();
    expect(state().failure?.kind, AppFailureKind.authenticationRequired);
    expect(repository.writes, 0);
    expect(repository.reads, 0);
  });
}

Future<void> _settle(ProviderContainer container) async {
  for (var i = 0; i < 5; i++) {
    await Future<void>.delayed(Duration.zero);
    await container.pump();
  }
}

Comment _comment(
  String id, {
  String text = 'hello',
  String? parentId,
  String? stampId,
}) => Comment(
  id: id,
  author: const Artist(id: '200000001', name: '合成读者'),
  text: text,
  parentId: parentId,
  createdAt: DateTime.now().toUtc(),
  stamp: stampId == null ? null : CommentStamp(id: stampId),
);

final class _Comments implements CommentRepository {
  final items = <Comment>[];
  int reads = 0;
  int writes = 0;
  bool failReads = false;
  CommentQuery? lastQuery;
  CancellationSignal? lastCancellation;
  Future<Comment> Function(CommentQuery, CommentDraft)? post;
  @override
  Future<PageResult<Comment>> fetchComments(
    CommentQuery query, {
    PageCursor? cursor,
    CancellationSignal? cancellation,
  }) async {
    reads++;
    if (failReads) throw const AppFailure(AppFailureKind.network);
    return PageResult(items: [...items]);
  }

  @override
  Future<Comment> addComment(
    CommentQuery query,
    CommentDraft draft, {
    CancellationSignal? cancellation,
  }) async {
    writes++;
    lastQuery = query;
    lastCancellation = cancellation;
    if (post != null) return post!(query, draft);
    final result = _comment(
      '${10 + writes}',
      text: draft.text,
      parentId: query.parentId,
      stampId: draft.stampId,
    );
    items.add(result);
    return result;
  }

  @override
  Future<List<CommentStamp>> fetchStamps({
    CancellationSignal? cancellation,
  }) async => const [];
}

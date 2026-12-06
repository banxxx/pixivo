import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pixivo/core/errors/app_failure.dart';
import 'package:pixivo/core/network/api_session.dart';
import 'package:pixivo/core/network/cancellation_signal.dart';
import 'package:pixivo/features/comments/data/remote_comment_repository.dart';
import 'package:pixivo/features/comments/domain/comment.dart';

import '../../support/synthetic_metadata.dart';

void main() {
  late SyntheticMetadata api;
  late RemoteCommentRepository repository;
  const query = CommentQuery('100000001');
  setUp(() {
    api = SyntheticMetadata();
    repository = RemoteCommentRepository(
      client: api.client,
      imageHosts: {'images.example.invalid'},
    );
  });
  tearDown(() => api.client.close());

  test(
    'maps comments, replies, unavailable bodies and absent stamp images',
    () async {
      api.respond = (_) => syntheticJson({
        'comments': [
          _comment(10),
          {
            ..._comment(11),
            'comment': '',
            'stamp': {
              'stamp_id': 101,
              'stamp_url': 'https://untrusted.invalid/x',
            },
          },
          {'id': 12},
          null,
          {'id': null},
        ],
        'next_url': null,
      });
      final result = await repository.fetchComments(query);
      expect(api.requests.single.uri.path, '/v3/illust/comments');
      expect(api.requests.single.uri.queryParameters, {
        'illust_id': '100000001',
      });
      expect(result.items.map((c) => c.id), ['10', '11', '12']);
      expect(result.items.first.author.id, '200000001');
      expect(result.items.first.hasReplies, isTrue);
      expect(result.items.first.createdAt, DateTime.utc(2026, 12, 4, 1));
      expect(result.items[1].stamp?.id, '101');
      expect(result.items[1].stamp?.image, isNull);
      expect(result.items[1].isUnavailable, isFalse);
      expect(result.items[2].isUnavailable, isTrue);
    },
  );

  test(
    'preserves server cursors and binds them to parent, work and account',
    () async {
      const replies = CommentQuery('100000001', parentId: '10');
      api.respond = (_) => syntheticJson({
        'comments': [_comment(11)],
        'next_url': 'https://api.example.invalid/v2/illust/comment/replies?comment_id=10&opaque=x%2By&offset=30',
      });
      final first = await repository.fetchComments(replies);
      expect(api.requests.single.uri.queryParameters, {'comment_id': '10'});
      await repository.fetchComments(replies, cursor: first.nextCursor);
      expect(api.requests.last.uri.queryParameters['opaque'], 'x+y');
      await expectLater(
        repository.fetchComments(query, cursor: first.nextCursor),
        throwsA(_failure(AppFailureKind.invalidData)),
      );
      await expectLater(
        repository.fetchComments(
          const CommentQuery('100000002', parentId: '10'),
          cursor: first.nextCursor,
        ),
        throwsA(_failure(AppFailureKind.invalidData)),
      );
      api.current = ApiSession(
        accountScope: 'another-synthetic-account',
        accountEpoch: 2,
        accessToken: 'synthetic-only',
      );
      await expectLater(
        repository.fetchComments(replies, cursor: first.nextCursor),
        throwsA(_failure(AppFailureKind.invalidData)),
      );
      expect(api.requests.length, 2);
    },
  );

  for (final next in [
    'http://api.example.invalid/v3/illust/comments',
    'https://api.example.invalid.attacker.invalid/v3/illust/comments',
    'https://api.example.invalid/v1/illust/detail',
    'https://user@api.example.invalid/v3/illust/comments',
    'https://api.example.invalid:444/v3/illust/comments',
    'https://api.example.invalid/v3/illust/comments#fragment',
    0,
  ]) {
    test('rejects invalid comment cursor $next', () async {
      api.respond = (_) => syntheticJson({'comments': [], 'next_url': next});
      await expectLater(
        repository.fetchComments(query),
        throwsA(_failure(AppFailureKind.invalidData)),
      );
    });
  }

  for (final root in [
    null,
    [],
    {},
    {'comments': {}},
    {
      'comments': [
        {'id': false},
      ],
    },
  ]) {
    test('rejects malformed comment envelope $root', () async {
      api.respond = (_) => syntheticJson(root);
      await expectLater(
        repository.fetchComments(query),
        throwsA(_failure(AppFailureKind.invalidData)),
      );
    });
  }

  test('empty comments are a successful empty page', () async {
    api.respond = (_) => syntheticJson({'comments': [], 'next_url': null});
    expect((await repository.fetchComments(query)).items, isEmpty);
  });

  test(
    'posts exactly one text or stamp field and maps the returned ID',
    () async {
      api.respond = (_) => syntheticJson({'comment': _comment(50)});
      await repository.addComment(
        query,
        const CommentDraft(text: '  合成评论 & +\n第二行  '),
      );
      expect(api.requests.single.options.method, 'POST');
      expect(api.requests.single.form, {
        'illust_id': '100000001',
        'comment': '合成评论 & +\n第二行',
      });
      await repository.addComment(
        const CommentQuery('100000001', parentId: '10'),
        const CommentDraft(stampId: '101'),
      );
      expect(api.requests.last.form, {
        'illust_id': '100000001',
        'parent_comment_id': '10',
        'stamp_id': '101',
      });
    },
  );

  test('rejects invalid drafts and IDs before transport', () async {
    for (final draft in [
      const CommentDraft(),
      const CommentDraft(text: 'x', stampId: '101'),
      const CommentDraft(stampId: '-1'),
    ]) {
      await expectLater(
        repository.addComment(query, draft),
        throwsA(_failure(AppFailureKind.invalidData)),
      );
    }
    await expectLater(
      repository.fetchComments(const CommentQuery('../wrong')),
      throwsA(_failure(AppFailureKind.invalidData)),
    );
    expect(api.requests, isEmpty);
  });

  test('write transport errors are never retried', () async {
    api.respond = (_) => syntheticJson({}, status: 503);
    await expectLater(
      repository.addComment(query, const CommentDraft(text: 'one')),
      throwsA(_failure(AppFailureKind.serviceUnavailable)),
    );
    expect(api.requests.length, 1);
  });

  test('missing created comment ID remains an unconfirmed result', () async {
    api.respond = (_) => syntheticJson({});
    await expectLater(
      repository.addComment(query, const CommentDraft(text: 'one')),
      throwsA(_failure(AppFailureKind.invalidData)),
    );
    expect(api.requests.length, 1);
  });

  test('maps stamps without fetching unsafe or missing images', () async {
    api.respond = (_) => syntheticJson({
      'stamps': [
        {
          'stamp_id': 101,
          'stamp_url': 'https://images.example.invalid/stamp.png',
        },
        {'stamp_id': 102},
        {'stamp_id': 101},
        {'stamp_id': false},
      ],
    });
    final result = await repository.fetchStamps();
    expect(api.requests.single.uri.path, '/v1/stamps');
    expect(result.map((stamp) => stamp.id), ['101', '102']);
    expect(result.first.image?.host, 'images.example.invalid');
    expect(result.last.image, isNull);
  });

  test('cancellation and account change discard late comments', () async {
    final cancellation = CancellationSignal()..cancel();
    await expectLater(
      repository.fetchComments(query, cancellation: cancellation),
      throwsA(isA<RequestCancelled>()),
    );
    expect(api.requests, isEmpty);
    final gate = Completer<ResponseBody>();
    final started = Completer<void>();
    api.respond = (_) {
      started.complete();
      return gate.future;
    };
    final result = repository.fetchComments(query);
    final expected = expectLater(result, throwsA(isA<RequestCancelled>()));
    await started.future;
    api.current!.invalidate();
    api.current = null;
    gate.complete(
      syntheticJson({
        'comments': [_comment(99)],
      }),
    );
    await expected;
  });
}

Map<String, Object?> _comment(int id) => {
  'id': id,
  'comment': '合成评论',
  'date': '2026-12-04T10:00:00+09:00',
  'user': {'id': 200000001, 'name': '虚构读者'},
  'has_replies': true,
};
Matcher _failure(AppFailureKind kind) =>
    isA<AppFailure>().having((failure) => failure.kind, 'kind', kind);

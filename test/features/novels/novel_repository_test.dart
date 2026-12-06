import 'dart:async';
import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pixivo/core/errors/app_failure.dart';
import 'package:pixivo/core/network/api_session.dart';
import 'package:pixivo/core/network/cancellation_signal.dart';
import 'package:pixivo/features/artworks/domain/bookmark_visibility.dart';
import 'package:pixivo/features/comments/data/remote_comment_repository.dart';
import 'package:pixivo/features/comments/domain/comment.dart';
import 'package:pixivo/features/novels/data/remote_novel_repository.dart';
import 'package:pixivo/features/novels/domain/novel.dart';

import '../../support/synthetic_metadata.dart';

Map<String, dynamic> syntheticNovel([int id = 810001]) => {
  'id': id,
  'title': '合成小说',
  'caption': '段落<br>下一行',
  'user': {'id': 810100, 'name': '合成作者'},
  'series': {'id': 810200, 'title': '合成系列'},
  'tags': [
    {'name': '合成'},
  ],
  'text_length': 1200,
  'is_bookmarked': false,
  'image_urls': {'medium': 'https://i.pximg.net/synthetic.png'},
  'visible': true,
};
Map<String, dynamic> syntheticNovelSeries({
  String? next,
  bool watching = false,
}) => {
  'novel_series_detail': {
    'id': 810200,
    'title': '合成系列',
    'content_count': 3,
    'watchlist_added': watching,
  },
  'novels': [
    syntheticNovel(),
    {...syntheticNovel(810002), 'visible': false},
  ],
  'novel_series_first_novel': {'id': 810001},
  'novel_series_latest_novel': {'id': 810003},
  'next_url': next,
};
void main() {
  late SyntheticMetadata api;
  late RemoteNovelRepository repo;
  setUp(() {
    api = SyntheticMetadata();
    repo = RemoteNovelRepository(api.client);
  });
  tearDown(() => api.client.close());
  test(
    'novel queries use distinct endpoints and resource parameters',
    () async {
      api.respond = (_) => syntheticJson({
        'novels': [syntheticNovel()],
        'next_url': null,
      });
      final result = await repo.fetch(const NovelQuery());
      expect(result.items.single.caption, '段落\n下一行');
      await repo.fetch(
        const NovelQuery(
          kind: NovelFeedKind.search,
          word: '合成',
          target: NovelSearchTarget.text,
          oldestFirst: true,
        ),
      );
      expect(api.requests.last.uri.path, '/v1/search/novel');
      expect(api.requests.last.uri.queryParameters['sort'], 'date_asc');
      await repo.fetch(
        const NovelQuery(
          kind: NovelFeedKind.ranking,
          ranking: NovelRanking.weekRookie,
          date: '2026-12-03',
        ),
      );
      expect(api.requests.last.uri.queryParameters['mode'], 'week_rookie');
      await repo.fetch(
        const NovelQuery(
          kind: NovelFeedKind.bookmarks,
          userId: '810100',
          visibility: BookmarkVisibility.private,
          tag: '合成',
        ),
      );
      expect(api.requests.last.uri.path, '/v1/user/bookmarks/novel');
      expect(api.requests.last.uri.queryParameters['restrict'], 'private');
    },
  );
  test('invalid query rejected before transport', () async {
    for (final query in [
      const NovelQuery(kind: NovelFeedKind.search),
      const NovelQuery(kind: NovelFeedKind.ranking, date: '2026-02-30'),
      const NovelQuery(kind: NovelFeedKind.bookmarks),
    ]) {
      await expectLater(repo.fetch(query), throwsA(isA<AppFailure>()));
    }
    expect(api.requests, isEmpty);
  });
  test(
    'series retains unavailable chapters and response-defined order',
    () async {
      api.respond = (_) => syntheticJson(syntheticNovelSeries());
      final result = await repo.series('810200');
      expect(result.chapters.items.map((n) => n.id), ['810001', '810002']);
      expect(result.chapters.items.last.visible, false);
      expect(result.series.firstNovelId, '810001');
    },
  );
  test('validated cursor is preserved and tied to query and account', () async {
    const next =
        'https://api.example.invalid/v2/novel/series?series_id=810200&last_order=2&opaque=a%2Bb';
    api.respond = (_) => syntheticJson(syntheticNovelSeries(next: next));
    final cursor = (await repo.series('810200')).chapters.nextCursor;
    await repo.series('810200', cursor: cursor);
    expect(api.requests.last.uri.toString(), next);
    await expectLater(
      repo.series('810201', cursor: cursor),
      throwsA(isA<AppFailure>()),
    );
    api.current = ApiSession(
      accountScope: 'synthetic-B',
      accountEpoch: 2,
      accessToken: 'synthetic-only',
    );
    await expectLater(
      repo.series('810200', cursor: cursor),
      throwsA(isA<AppFailure>()),
    );
    expect(api.requests, hasLength(2));
  });
  for (final next in [
    'http://api.example.invalid/v2/novel/series',
    'https://external.invalid/v2/novel/series',
    'https://api.example.invalid/v2/novel/series?series_id=810201',
    'https://api.example.invalid/v2/novel/series?series_id=810200&series_id=810200',
    'https://user@api.example.invalid/v2/novel/series',
    'https://api.example.invalid/v2/novel/series#fragment',
    'https://api.example.invalid/v1/watchlist/novel',
  ]) {
    test('rejects wrong series page $next', () async {
      api.respond = (_) => syntheticJson(syntheticNovelSeries(next: next));
      await expectLater(repo.series('810200'), throwsA(isA<AppFailure>()));
    });
  }
  test(
    'body HTML extracts only matching JSON and verified sibling identity',
    () async {
      final body = {
        'id': '810001',
        'text': '[chapter:序章]正文',
        'seriesNavigation': {
          'next': {'id': 810002, 'title': '后续', 'viewable': false},
        },
      };
      api.respond = (_) => ResponseBody.fromString(
        'novel: ${jsonEncode(body)}, isOwnWork:false',
        200,
      );
      final d = await repo.document('810001');
      expect(d.blocks.last.text, '正文');
      expect(d.next!.viewable, false);
      expect(api.requests.single.uri.path, '/webview/v2/novel');
      expect(api.requests.single.uri.queryParameters['id'], '810001');
      await expectLater(repo.document('810002'), throwsA(isA<AppFailure>()));
    },
  );
  test(
    'body rejects incomplete markup and does not follow external redirects',
    () async {
      api.respond = (_) => ResponseBody.fromString('novel: {}', 200);
      await expectLater(repo.document('810001'), throwsA(isA<AppFailure>()));
      api.respond = (_) => ResponseBody.fromString(
        '',
        302,
        headers: {
          'location': ['https://external.invalid/'],
        },
      );
      await expectLater(repo.document('810001'), throwsA(isA<AppFailure>()));
      expect(api.requests, hasLength(2));
    },
  );
  test('cancelled body cannot publish a late document', () async {
    final gate = Completer<ResponseBody>();
    api.respond = (_) => gate.future;
    final signal = CancellationSignal();
    final pending = repo.document('810001', cancellation: signal);
    final result = expectLater(pending, throwsA(isA<RequestCancelled>()));
    await Future<void>.delayed(Duration.zero);
    signal.cancel();
    gate.complete(
      ResponseBody.fromString(
        'novel: {"id":"810001","text":"late"}, isOwnWork:false',
        200,
      ),
    );
    await result;
  });
  test('bookmark tags and watching writes use novel-specific forms', () async {
    api.respond = (_) => syntheticJson({});
    await repo.bookmark(
      '810001',
      true,
      visibility: BookmarkVisibility.private,
      tags: ['合成', '测试'],
    );
    expect(api.requests.last.uri.path, '/v2/novel/bookmark/add');
    expect(api.requests.last.form, {
      'novel_id': '810001',
      'restrict': 'private',
      'tags[]': '合成 测试',
    });
    await repo.bookmark('810001', false);
    expect(api.requests.last.uri.path, '/v1/novel/bookmark/delete');
    await repo.setWatching('810200', true);
    expect(api.requests.last.form, {'series_id': '810200'});
    await expectLater(
      repo.bookmark('810001', true, tags: ['含 空格']),
      throwsA(isA<AppFailure>()),
    );
  });
  test(
    'bookmark details keep selected tags and separate novel tag cursors',
    () async {
      api.respond = (_) => syntheticJson({
        'bookmark_detail': {
          'is_bookmarked': true,
          'restrict': 'private',
          'tags': [
            {'name': '合成', 'is_registered': true},
          ],
        },
      });
      final d = await repo.bookmarkDetail('810001');
      expect(d.tags, ['合成']);
      expect(d.visibility, BookmarkVisibility.private);
      api.respond = (_) => syntheticJson({
        'bookmark_tags': [
          {'name': '合成', 'count': 2},
        ],
        'next_url': null,
      });
      expect(
        (await repo.bookmarkTags(
          '810100',
          BookmarkVisibility.private,
        )).items.single.count,
        2,
      );
      expect(api.requests.last.uri.path, '/v1/user/bookmark-tags/novel');
    },
  );
  test(
    'watchlist uses actual series fields and preserves unknown count',
    () async {
      api.respond = (_) => syntheticJson({
        'series': [
          {
            'id': 810200,
            'title': '合成',
            'latest_content_id': 810002,
            'mask_text': '受限',
          },
        ],
      });
      final s = (await repo.watchlist()).items.single;
      expect(s.count, isNull);
      expect(s.masked, true);
      expect(s.title, '受限');
    },
  );
  test(
    'novel comment roots, replies and writes cannot mix artwork identity',
    () async {
      final comments = RemoteCommentRepository(client: api.client);
      final comment = {
        'id': 1,
        'comment': '合成评论',
        'user': {'id': 810100, 'name': '合成'},
      };
      api.respond = (_) => syntheticJson({
        'comments': [comment],
        'comment': comment,
      });
      await comments.fetchComments(const CommentQuery.novel('810001'));
      expect(api.requests.last.uri.path, '/v3/novel/comments');
      expect(api.requests.last.uri.queryParameters, {'novel_id': '810001'});
      await comments.fetchComments(
        const CommentQuery.novel('810001', parentId: '1'),
      );
      expect(api.requests.last.uri.path, '/v2/novel/comment/replies');
      await comments.addComment(
        const CommentQuery.novel('810001'),
        const CommentDraft(text: '合成评论'),
      );
      expect(api.requests.last.form['novel_id'], '810001');
      expect(api.requests.last.uri.path, '/v1/novel/comment/add');
      expect(const CommentQuery.novel('1'), isNot(const CommentQuery('1')));
      expect(
        const CommentQuery.novel('1', parentId: '2').root,
        const CommentQuery.novel('1'),
      );
    },
  );
}

import 'package:flutter_test/flutter_test.dart';
import 'package:pixivo/core/errors/app_failure.dart';
import 'package:pixivo/core/network/pixiv_endpoint.dart';
import 'package:pixivo/features/artists/data/remote_artist_repository.dart';
import 'package:pixivo/features/artists/domain/artist_query.dart';
import 'package:pixivo/features/artworks/data/remote_artwork_repository.dart';
import 'package:pixivo/features/artworks/domain/bookmark_tags_query.dart';
import 'package:pixivo/features/artworks/domain/feed_query.dart';
import 'package:pixivo/features/comments/data/remote_comment_repository.dart';
import 'package:pixivo/features/comments/domain/comment.dart';
import 'package:pixivo/features/novels/data/remote_novel_repository.dart';
import 'package:pixivo/features/novels/domain/novel.dart';

import 'support/synthetic_metadata.dart';

void main() {
  late SyntheticMetadata api;
  setUp(() {
    api = SyntheticMetadata();
  });
  tearDown(() => api.client.close());
  final invalid = throwsA(
    isA<AppFailure>().having((e) => e.kind, 'kind', AppFailureKind.invalidData),
  );
  void page(String list, String params) {
    api.respond = (request) => syntheticJson({
      list: [],
      'next_url': 'https://api.example.invalid${request.uri.path}?$params',
    });
  }

  test(
    'feeds check echoed parameters but preserve repeated opaque cursor fields',
    () async {
      final repo = RemoteArtworkRepository(client: api.client);
      final query = FeedQuery.search(word: '云 海', showAi: false);
      for (final (q, p) in <(FeedQuery, String)>[
        (query, 'word=other'),
        (query, 'search_ai_type=1'),
        (query, 'sort=date_desc&sort=date_desc'),
        (FeedQuery.related('500'), 'illust_id=501'),
        (FeedQuery.bookmarks(userId: '9001'), 'restrict=private'),
        (FeedQuery.bookmarks(userId: '9001'), 'tag=other'),
        (FeedQuery.ranking(date: '2026-12-02'), 'date=2026-12-03'),
        (
          const FeedQuery.latest(contentType: ArtworkContentType.manga),
          'content_type=illust',
        ),
      ]) {
        page('illusts', p);
        await expectLater(repo.fetchFeed(q), invalid);
      }
      const params =
          'word=%E4%BA%91%20%E6%B5%B7&cursor=a%2Bb&cursor=c&offset=2';
      page('illusts', params);
      final first = await repo.fetchFeed(query);
      await repo.fetchFeed(query, cursor: first.nextCursor);
      expect(api.requests.last.uri.query, params);
    },
  );
  test(
    'artist and bookmark tag pages cannot switch user or visibility',
    () async {
      final artists = RemoteArtistRepository(client: api.client);
      final works = RemoteArtworkRepository(client: api.client);
      for (final suffix in [
        'user_id=999',
        'restrict=private',
        'user_id=9001&user_id=9001',
      ]) {
        page('user_previews', suffix);
        await expectLater(
          artists.fetchArtists(ArtistQuery.following(userId: '9001')),
          invalid,
        );
        page('bookmark_tags', suffix);
        await expectLater(
          works.fetchBookmarkTags(BookmarkTagsQuery(userId: '9001')),
          invalid,
        );
      }
      page('user_previews', 'offset=10&seed%5B%5D=1&seed%5B%5D=2');
      final result = await artists.fetchArtists(ArtistQuery.search('rain'));
      expect(result.nextCursor, isNotNull);
    },
  );
  test(
    'novel details and bookmark pagination keep the requested identity',
    () async {
      final repo = RemoteNovelRepository(api.client);
      api.respond = (_) => syntheticJson({
        'novel': {'id': 502},
      });
      await expectLater(repo.detail('501'), invalid);
      const query = NovelQuery(kind: NovelFeedKind.bookmarks, userId: '9001');
      page('novels', 'user_id=9001&restrict=public&tag=other');
      await expectLater(repo.fetch(query), invalid);
      page('novels', 'user_id=9001&restrict=public&offset=30');
      expect((await repo.fetch(query)).nextCursor, isNotNull);
    },
  );
  test(
    'comment reply cursors check both the parent and the resource when present',
    () async {
      final comments = RemoteCommentRepository(client: api.client);
      const query = CommentQuery.novel('501', parentId: '61');
      for (final suffix in [
        'comment_id=62',
        'comment_id=61&novel_id=502',
        'comment_id=61&comment_id=61',
      ]) {
        page('comments', suffix);
        await expectLater(comments.fetchComments(query), invalid);
      }
      page('comments', 'offset=3&opaque=a%2Bb');
      final first = await comments.fetchComments(query);
      await comments.fetchComments(query, cursor: first.nextCursor);
      expect(
        api.requests.last.uri.path,
        PixivEndpoint.novelCommentReplies.path,
      );
      expect(api.requests.last.uri.query, 'offset=3&opaque=a%2Bb');
    },
  );
}

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pixivo/core/config/demo_interactions.dart';
import 'package:pixivo/core/errors/app_failure.dart';
import 'package:pixivo/features/artists/data/demo_artist_repository.dart';
import 'package:pixivo/features/artworks/data/demo_artwork_repository.dart';
import 'package:pixivo/features/artworks/data/remote_artwork_repository.dart';
import 'package:pixivo/features/artworks/domain/artwork.dart';
import 'package:pixivo/features/artworks/domain/bookmark_visibility.dart';
import 'package:pixivo/features/artworks/domain/feed_query.dart';
import 'package:pixivo/features/comments/data/remote_comment_repository.dart';
import 'package:pixivo/features/comments/domain/comment.dart';
import 'package:pixivo/features/home/application/home_category_feed.dart';
import 'package:pixivo/features/novels/application/novel_series_detail_providers.dart';
import 'package:pixivo/features/novels/data/demo_novel_repository.dart';
import 'package:pixivo/features/novels/data/remote_novel_repository.dart';
import 'package:pixivo/features/novels/domain/novel.dart';
import 'package:pixivo/features/settings/domain/interaction_preferences.dart';

import 'support/synthetic_metadata.dart';

void main() {
  test('reader bookmarks can be listed, filtered, moved and removed', () async {
    final repo = DemoArtworkRepository(sampleTags: true);
    final query = FeedQuery.bookmarks(userId: 'demo', tag: '测试');
    for (final id in ['demo-chapter-1', 'demo-ugoira']) {
      await repo.addBookmark(
        id,
        visibility: BookmarkVisibility.public,
        tags: ['测试'],
      );
    }
    expect((await repo.fetchFeed(query)).items.map((a) => a.id), [
      'demo-ugoira',
      'demo-chapter-1',
    ]);
    await repo.addBookmark(
      'demo-chapter-1',
      visibility: BookmarkVisibility.private,
      tags: ['测试'],
    );
    await repo.removeBookmark('demo-ugoira');
    expect((await repo.fetchFeed(query)).items, isEmpty);
    final private = await repo.fetchFeed(
      FeedQuery.bookmarks(
        userId: 'demo',
        visibility: BookmarkVisibility.private,
        tag: '测试',
      ),
    );
    expect(private.items.single.isBookmarked, isTrue);
    expect((await repo.getDetail('demo-ugoira')).artwork.isBookmarked, isFalse);
  });

  test(
    'category catalogue preserves curated home and matches author totals',
    () async {
      final repo = DemoArtworkRepository(sampleTags: true);
      final container = ProviderContainer(
        overrides: [enableDemoInteractionsProvider.overrideWithValue(true)],
      );
      addTearDown(container.dispose);
      final animation = container.read(
        homeCategoryQueryProvider(StartupDestination.animation),
      );
      expect(
        (await repo.fetchFeed(animation)).items.single.kind,
        ArtworkKind.ugoira,
      );
      expect(
        (await repo.fetchFeed(const FeedQuery.recommended())).items
            .map((a) => a.id),
        DemoArtworkRepository.artworks.map((a) => a.id),
      );
      final artist = await DemoArtistRepository(sampleRelations: true)
          .getDetail('demo-artist-ann');
      expect(artist.mangaCount, 2);
      for (final query in [
        homeFeedQuery(StartupDestination.manga),
        const FeedQuery.latest(contentType: ArtworkContentType.manga),
        FeedQuery.ranking(mode: RankingMode.dayManga),
        FeedQuery.artistWorks(
          artistId: 'demo-artist-ann',
          contentType: ArtworkContentType.manga,
        ),
        FeedQuery.search(word: '漫画'),
        FeedQuery.search(word: '阅读示例', target: SearchTarget.titleAndCaption),
      ]) {
        expect(
          (await repo.fetchFeed(query)).items,
          hasLength(artist.mangaCount!),
        );
      }
    },
  );

  test(
    'novel matching distinguishes partial, exact, body and metadata',
    () async {
      final repo = DemoNovelRepository(sampleTags: true);
      Future<int> count(String word, NovelSearchTarget target) async =>
          (await repo.fetch(
            NovelQuery(kind: NovelFeedKind.search, word: word, target: target),
          )).items.length;
      expect(await count('旅', NovelSearchTarget.partialMatchForTags), 6);
      expect(await count('旅', NovelSearchTarget.exactMatchForTags), 0);
      expect(await count('旅途', NovelSearchTarget.exactMatchForTags), 6);
      expect(await count('树影缓缓', NovelSearchTarget.text), 12);
      expect(await count('pixivimage', NovelSearchTarget.text), 0);
      expect(await count('树影缓缓', NovelSearchTarget.keyword), 0);
      expect(await count(' 雨停后的车站 ', NovelSearchTarget.keyword), 1);
      expect(await count('雨停后的车站', NovelSearchTarget.partialMatchForTags), 0);
    },
  );

  test('wrong artwork and comment identities never reach the screen', () async {
    final api = SyntheticMetadata();
    addTearDown(api.client.close);
    final works = RemoteArtworkRepository(client: api.client);
    api.respond = (_) => syntheticJson({
      'illust': {
        'id': 101,
        'title': 'synthetic',
        'type': 'illust',
        'width': 100,
        'height': 120,
        'user': {'id': 201, 'name': 'sample'},
        'image_urls': {'large': 'https://i.pximg.net/example.png'},
      },
    });
    expect((await works.getDetail('101')).artwork.id, '101');
    await expectLater(works.getDetail('102'), throwsA(isA<AppFailure>()));
    final comments = RemoteCommentRepository(client: api.client);
    for (final id in ['novel_id=102', 'novel_id=101&novel_id=101']) {
      api.respond = (_) => syntheticJson({
        'comments': [],
        'next_url':
            'https://api.example.invalid/v3/novel/comments?$id&offset=30',
      });
      await expectLater(
        comments.fetchComments(const CommentQuery.novel('101')),
        throwsA(isA<AppFailure>()),
      );
    }
  });

  test('real series mapper and summary reject partial, hidden and incomplete results', () async {
    final api = SyntheticMetadata();
    addTearDown(api.client.close);
    final repo = RemoteNovelRepository(api.client);
    api.respond = (_) => syntheticJson({
      'novel_series_detail': {'id': 77, 'title': '合成系列', 'content_count': 2},
      'novels': [
        for (final id in [2, 1])
          {
            'id': id,
            'title': '合成章节',
            'series': {'id': 77},
            'create_date': '2026-11-0${id}T00:00:00Z',
            'text_length': 100 * id,
          },
      ],
    });
    final result = await repo.series('77');
    final chapters = result.chapters.items;
    final state = NovelSeriesDetailState(
      series: result.series,
      chapters: chapters,
    );
    expect(state.summary(2)?.characters, 300);
    expect(state.summary(2)?.lastPost, DateTime.utc(2026, 11, 2));
    expect(state.summary(1), isNull);
    expect(
      NovelSeriesDetailState(
        series: result.series,
        chapters: chapters,
        loop: true,
      ).summary(2),
      isNull,
    );
    expect(
      NovelSeriesDetailState(
        series: result.series,
        chapters: [chapters.first, chapters.first],
      ).summary(2),
      isNull,
    );
    final missing = NovelSeriesDetailState(
      series: result.series,
      chapters: [
        chapters.first,
        Novel(id: '3', title: '未知', seriesId: '77'),
      ],
    );
    expect(missing.summary(2)?.lastPost, isNull);
    expect(missing.summary(2)?.characters, isNull);
  });
}

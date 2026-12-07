import 'package:flutter_test/flutter_test.dart';
import 'package:pixivo/core/errors/app_failure.dart';
import 'package:pixivo/core/network/api_session.dart';
import 'package:pixivo/core/pagination/page_list_state.dart';
import 'package:pixivo/features/artists/application/artist_browse_state.dart';
import 'package:pixivo/features/artists/data/artist_mapper.dart';
import 'package:pixivo/features/artists/data/platform_artist_link_actions.dart';
import 'package:pixivo/features/artists/domain/artist_link_actions.dart';
import 'package:pixivo/features/artworks/domain/bookmark_visibility.dart';
import 'package:pixivo/features/novels/data/remote_novel_repository.dart';
import 'package:pixivo/features/novels/domain/novel.dart';

import '../../../support/synthetic_metadata.dart';
import '../../../support/artists_fakes.dart';
import '../../novels/novel_repository_test.dart' show syntheticNovel;

void main() {
  test(
    'artist and following novels use registered endpoints and real timestamps',
    () async {
      final api = SyntheticMetadata();
      addTearDown(api.client.close);
      api.respond = (_) => syntheticJson({
        'novels': [
          {...syntheticNovel(), 'create_date': '2026-12-07T10:00:00+08:00'},
        ],
      });
      final repo = RemoteNovelRepository(api.client);
      final result = await repo.fetch(
        const NovelQuery(kind: NovelFeedKind.artist, userId: '810100'),
      );
      expect(api.requests.last.uri.path, '/v1/user/novels');
      expect(
        api.requests.last.uri.queryParameters,
        containsPair('user_id', '810100'),
      );
      expect(
        api.requests.last.uri.queryParameters,
        containsPair('filter', 'for_ios'),
      );
      expect(result.items.single.createdAt, DateTime.utc(2026, 12, 7, 2));
      await repo.fetch(
        const NovelQuery(
          kind: NovelFeedKind.following,
          visibility: BookmarkVisibility.private,
        ),
      );
      expect(api.requests.last.uri.path, '/v1/novel/follow');
      expect(api.requests.last.uri.queryParameters, {'restrict': 'private'});
    },
  );
  test('artist novel id is validated before transport and missing time stays unknown', () async {
    final api = SyntheticMetadata();
    addTearDown(api.client.close);
    final repo = RemoteNovelRepository(api.client);
    await expectLater(
      repo.fetch(const NovelQuery(kind: NovelFeedKind.artist)),
      throwsA(isA<AppFailure>()),
    );
    expect(api.requests, isEmpty);
    api.respond = (_) => syntheticJson({
      'novels': [
        {...syntheticNovel(), 'create_date': 'bad date'},
      ],
    });
    expect(
      (await repo.fetch(const NovelQuery(kind: NovelFeedKind.following)))
          .items
          .single
          .createdAt,
      isNull,
    );
  });
  test('artist novel cursors reject changed author, query and account', () async {
    final api = SyntheticMetadata();
    addTearDown(api.client.close);
    api.respond = (_) => syntheticJson({
      'novels': [syntheticNovel()],
      'next_url':
          'https://api.example.invalid/v1/user/novels?user_id=810100&offset=30',
    });
    final repo = RemoteNovelRepository(api.client),
        query = const NovelQuery(kind: NovelFeedKind.artist, userId: '810100');
    final cursor = (await repo.fetch(query)).nextCursor;
    await repo.fetch(query, cursor: cursor);
    for (final wrong in [
      const NovelQuery(kind: NovelFeedKind.artist, userId: '810101'),
      const NovelQuery(kind: NovelFeedKind.following),
    ]) {
      await expectLater(
        repo.fetch(wrong, cursor: cursor),
        throwsA(isA<AppFailure>()),
      );
    }
    api.current = ApiSession(
      accountScope: 'synthetic-second',
      accountEpoch: 2,
      accessToken: 'synthetic-only',
    );
    await expectLater(
      repo.fetch(query, cursor: cursor),
      throwsA(isA<AppFailure>()),
    );
    expect(api.requests, hasLength(2));
  });
  test(
    'following novel cursors preserve visibility and reject redirect endpoints',
    () async {
      final api = SyntheticMetadata();
      addTearDown(api.client.close);
      final repo = RemoteNovelRepository(api.client),
          query = const NovelQuery(
            kind: NovelFeedKind.following,
            visibility: BookmarkVisibility.private,
          );
      for (final next in [
        'https://api.example.invalid/v1/novel/follow?restrict=public&offset=30',
        'https://api.example.invalid/v1/user/novels?restrict=private&offset=30',
        'https://other.invalid/v1/novel/follow?restrict=private&offset=30',
      ]) {
        api.respond = (_) => syntheticJson({
          'novels': [syntheticNovel()],
          'next_url': next,
        });
        await expectLater(repo.fetch(query), throwsA(isA<AppFailure>()));
      }
      api.respond = (_) => syntheticJson({
        'novels': [syntheticNovel()],
        'next_url': 'https://api.example.invalid/v1/novel/follow?restrict=private&offset=30',
      });
      final cursor = (await repo.fetch(query)).nextCursor;
      await expectLater(
        repo.fetch(
          const NovelQuery(kind: NovelFeedKind.following),
          cursor: cursor,
        ),
        throwsA(isA<AppFailure>()),
      );
      await repo.fetch(query, cursor: cursor);
      expect(api.requests, hasLength(5));
    },
  );
  test(
    'profile optional fields require explicit public flags and valid links',
    () {
      final mapper = ArtistMapper();
      final raw = <String, dynamic>{
        'user': {'id': 910001, 'name': 'synthetic'},
        'profile': {
          'total_novels': 3,
          'webpage': 'https://portfolio.example.invalid/artist',
          'twitter_url': 'http://social.example.invalid/artist',
          'region': '合成地区',
          'job': '插画',
          'birth_day': '12-07',
        },
      };
      final private = mapper.mapDetailResponse(raw);
      expect(private.novelCount, 3);
      expect(private.webpage?.host, 'portfolio.example.invalid');
      expect(private.socialUrl, isNull);
      expect([
        private.region,
        private.job,
        private.birthday,
      ], everyElement(isNull));
      final public = mapper.mapDetailResponse({
        ...raw,
        'profile_publicity': {
          'region': 'public',
          'job': 'private',
          'birth_day': 'public',
        },
      });
      expect(public.region, '合成地区');
      expect(public.job, isNull);
      expect(public.birthday, '12-07');
    },
  );
  test(
    'missing and invalid profile fields are absent instead of fabricated zeros',
    () {
      final d = ArtistMapper().mapDetailResponse({
        'user': {'id': 910001, 'name': 'synthetic'},
        'profile': {
          'total_novels': -1,
          'webpage': 'https://127.0.0.1/',
          'job': 12,
        },
        'profile_publicity': {'job': 'public'},
      });
      expect([
        d.novelCount,
        d.webpage,
        d.job,
        d.followingCount,
        d.followerCount,
      ], everyElement(isNull));
    },
  );
  test('external links reject local hosts, userinfo, unsupported schemes and ports', () async {
    var launches = 0;
    final actions = PlatformArtistLinkActions(
      launch: (_) async {
        launches++;
        return true;
      },
    );
    for (final value in [
      'http://example.invalid',
      'https://localhost',
      'https://localhost.',
      'https://127.0.0.1',
      'https://[::1]',
      'https://a.local',
      'https://a.internal',
      'https://a.localhost',
      'https://user:pass@example.invalid',
      'https://example.invalid:8443',
      'file:///tmp/example',
      'javascript:alert(1)',
    ]) {
      final uri = Uri.parse(value);
      expect(isPublicArtistLink(uri), isFalse, reason: value);
      expect(await actions.open(uri), isFalse);
    }
    expect(launches, 0);
    expect(
      await actions.open(Uri.parse('https://portfolio.example.invalid/artist')),
      isTrue,
    );
    expect(launches, 1);
  });
  test(
    'external launch failure is reported without platform dependency',
    () async {
      final actions = PlatformArtistLinkActions(
        launch: (_) async => throw StateError('synthetic'),
      );
      expect(await actions.open(Uri.parse('https://example.invalid')), isFalse);
    },
  );
  test(
    'filtered page preserves retry, cursor, snapshot and manual loading',
    () {
      const error = AppFailure(AppFailureKind.network),
          cursor = ArtistsCursor();
      final source = PageListState<int>(
        items: [1, 3],
        hasLoaded: true,
        nextCursor: cursor,
        loadMoreError: error,
        snapshotSavedAt: DateTime.utc(2026),
      );
      final projected = projectArtistItems(source, (value) => value.isEven);
      expect(projected.items, isEmpty);
      expect(projected.nextCursor, same(cursor));
      expect(projected.loadMoreError, same(error));
      expect(projected.snapshotSavedAt, source.snapshotSavedAt);
      expect(projected.requiresManualLoad, isTrue);
      expect(projected.canAutoLoadMore, isFalse);
    },
  );
}

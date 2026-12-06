import 'package:flutter_test/flutter_test.dart';
import 'package:pixivo/core/errors/app_failure.dart';
import 'package:pixivo/core/network/api_session.dart';
import 'package:pixivo/features/spotlights/domain/spotlight.dart';
import 'package:pixivo/features/spotlights/data/spotlight_repository.dart';

import '../../support/synthetic_metadata.dart';

Map<String, Object> row() => {
  'id': 920001,
  'title': '合成特辑',
  'thumbnail': 'https://i.pximg.net/synthetic.jpg',
  'article_url': 'https://www.pixivision.net/zh/a/920001',
  'publish_date': '2026-12-01T10:00:00+09:00',
  'subcategory_label': '插画',
};
void main() {
  test('spotlight maps known fields and safe optional images', () {
    final a = RemoteSpotlightRepository.parse(row());
    expect(a.id, '920001');
    expect(a.publishedAt, isNotNull);
    expect(a.thumbnail!.host, 'i.pximg.net');
    expect(a.body, null);
    expect(
      RemoteSpotlightRepository.parse({
        ...row(),
        'thumbnail': 'https://unknown.invalid/a',
      }).thumbnail,
      null,
    );
  });
  test('article host, protocol and identity are validated', () {
    for (final url in [
      'http://www.pixivision.net/zh/a/920001',
      'https://www.pixivision.net/zh/a/2',
      'https://www.pixivision.net.evil.invalid/zh/a/920001',
      'https://www.pixivision.net/zh/a/920001?x=1',
    ]) {
      expect(
        () => RemoteSpotlightRepository.parse({...row(), 'article_url': url}),
        throwsA(isA<AppFailure>()),
      );
    }
  });
  test('skips damaged rows, uses original next URL and rejects cross account cursor', () async {
    final api = SyntheticMetadata();
    addTearDown(api.client.close);
    final repo = RemoteSpotlightRepository(api.client);
    const next =
        'https://api.example.invalid/v1/spotlight/articles?category=all&offset=10&filter=for_ios';
    api.respond = (_) => syntheticJson({
      'spotlight_articles': [
        row(),
        {'id': 1},
      ],
      'next_url': next,
    });
    final result = await repo.fetch(SpotlightCategory.all);
    expect(result.items, hasLength(1));
    expect(api.requests.single.uri.queryParameters['category'], 'all');
    api.respond = (_) =>
        syntheticJson({'spotlight_articles': [], 'next_url': null});
    await repo.fetch(SpotlightCategory.all, cursor: result.nextCursor);
    expect(api.requests.last.uri.toString(), next);
    await expectLater(
      repo.fetch(SpotlightCategory.manga, cursor: result.nextCursor),
      throwsA(isA<AppFailure>()),
    );
    api.current = ApiSession(
      accountScope: 'synthetic-B',
      accountEpoch: 2,
      accessToken: 'synthetic-only-B',
    );
    await expectLater(
      repo.fetch(SpotlightCategory.all, cursor: result.nextCursor),
      throwsA(isA<AppFailure>()),
    );
  });
  test('cursor cannot change host, endpoint or query identity', () async {
    final api = SyntheticMetadata();
    addTearDown(api.client.close);
    final repo = RemoteSpotlightRepository(api.client);
    for (final next in [
      'https://evil.invalid/v1/spotlight/articles?category=all',
      'https://api.example.invalid/v1/illust/detail?category=all',
      'https://api.example.invalid/v1/spotlight/articles?category=manga',
      'https://api.example.invalid/v1/spotlight/articles?offset=10',
      'https://api.example.invalid/v1/spotlight/articles?category=all&category=manga',
    ]) {
      api.respond = (_) => syntheticJson({
        'spotlight_articles': [row()],
        'next_url': next,
      });
      await expectLater(
        repo.fetch(SpotlightCategory.all),
        throwsA(isA<AppFailure>()),
      );
    }
  });
  test('empty and entirely invalid lists remain distinct', () async {
    final api = SyntheticMetadata();
    addTearDown(api.client.close);
    final repo = RemoteSpotlightRepository(api.client);
    api.respond = (_) => syntheticJson({'spotlight_articles': []});
    expect((await repo.fetch(SpotlightCategory.all)).items, isEmpty);
    api.respond = (_) => syntheticJson({
      'spotlight_articles': [{}],
    });
    await expectLater(
      repo.fetch(SpotlightCategory.all),
      throwsA(isA<AppFailure>()),
    );
  });
}

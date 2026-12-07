import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/app/app.dart';
import 'package:pixivo/core/network/cancellation_signal.dart';
import 'package:pixivo/core/pagination/page_cursor.dart';
import 'package:pixivo/core/pagination/page_result.dart';
import 'package:pixivo/features/artworks/application/artwork_providers.dart';
import 'package:pixivo/features/artists/application/artist_providers.dart';
import 'package:pixivo/features/artists/data/demo_artist_repository.dart';
import 'package:pixivo/features/artworks/data/demo_artwork_repository.dart';
import 'package:pixivo/features/artworks/domain/artist.dart';
import 'package:pixivo/features/artworks/domain/artwork.dart';
import 'package:pixivo/features/artworks/domain/artwork_detail.dart';
import 'package:pixivo/features/artworks/domain/artwork_page.dart';
import 'package:pixivo/features/artworks/domain/artwork_tag.dart';
import 'package:pixivo/features/artworks/domain/feed_query.dart';
import 'package:pixivo/features/artworks/domain/image_size.dart';
import 'package:pixivo/features/artworks/domain/image_variants.dart';
import 'package:pixivo/features/discover/application/discovery_providers.dart';
import 'package:pixivo/features/discover/domain/discovery_repository.dart';
import 'package:pixivo/features/discover/domain/trending_tag.dart';

import 'image_loading.dart';

/// I02 uses the real router and pages with synthetic data and local images.
/// This same flow can run on the host and on an isolated test application.
void registerSearchFlowTests() {
  testWidgets('discover tag filters survive an artwork detail round trip', (
    tester,
  ) async {
    final repository = await _mount(tester);
    await _openDiscover(tester);
    await tester.tap(
      find.byKey(const ValueKey('discover-entry-/trending-tags')),
    );
    await _settle(tester);
    await tester.tap(find.byKey(const ValueKey('trending-tag-星空')));
    await _settle(tester);

    final input = find.byKey(const ValueKey('search-input'));
    expect(tester.widget<TextField>(input).controller!.text, '星空');
    expect(_lastSearch(repository).target, SearchTarget.exactMatchForTags);
    await tester.tap(find.byTooltip('筛选搜索'));
    await _settle(tester);
    await tester.tap(find.text('最早'));
    await tester.tap(find.text('应用筛选'));
    await _settle(tester);

    final selected = _lastSearch(repository);
    expect(selected.word, '星空');
    expect(selected.target, SearchTarget.exactMatchForTags);
    expect(selected.sort, SearchSort.dateAscending);
    final searchCount = repository.calls
        .where((call) => call.query is SearchFeedQuery)
        .length;
    await tester.ensureVisible(find.text('星空合成一'));
    await tester.tap(find.text('星空合成一'));
    await _settle(tester);
    expect(find.byTooltip('看图设置'), findsOneWidget);
    expect(repository.detailIds, ['synthetic-illustration-one']);

    await tester.tap(find.byTooltip('返回'));
    await _settle(tester);
    expect(tester.widget<TextField>(input).controller!.text, '星空');
    expect(find.textContaining('最早'), findsOneWidget);
    expect(_lastSearch(repository).target, SearchTarget.exactMatchForTags);
    expect(_lastSearch(repository), selected);
    expect(
      repository.calls.where((call) => call.query is SearchFeedQuery),
      hasLength(searchCount),
    );
    expect(find.text('星空合成一'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('ranking dates cross a month without changing the selected day', (
    tester,
  ) async {
    final repository = await _mount(tester);
    await _openDiscover(tester);
    await tester.tap(find.byKey(const ValueKey('discover-entry-/rankings')));
    await _settle(tester);
    expect(_lastRanking(repository).mode, RankingMode.day);
    expect(_lastRanking(repository).date, isNull);

    await tester.tap(find.text('周榜'));
    await _settle(tester);
    await _setRankingDate(tester, '2026-01-31');
    expect(_lastRanking(repository).mode, RankingMode.week);
    expect(_lastRanking(repository).date, '2026-01-31');

    await tester.tap(find.text('月榜'));
    await _settle(tester);
    expect(_lastRanking(repository).date, '2026-01-31');
    await _setRankingDate(tester, '2026-02-01');
    expect(_lastRanking(repository).mode, RankingMode.month);
    expect(_lastRanking(repository).date, '2026-02-01');

    await tester.ensureVisible(find.text('星空合成一'));
    await tester.tap(find.text('星空合成一'));
    await _settle(tester);
    expect(find.byTooltip('看图设置'), findsOneWidget);
    await tester.tap(find.byTooltip('返回'));
    await _settle(tester);
    expect(
      tester
          .widget<Semantics>(find.byKey(const ValueKey('ranking-tab-state-2')))
          .properties
          .selected,
      isTrue,
    );
    expect(find.text('2026年2月'), findsOneWidget);
    expect(_lastRanking(repository).date, '2026-02-01');
    await tester.tap(find.byKey(const ValueKey('ranking-date')));
    await _settle(tester);
    expect(find.textContaining('查询日期 2026-02-01'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('ranking-date-close')));
    await _settle(tester);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'latest works paginate independently for illustration and manga',
    (tester) async {
      final repository = await _mount(tester);
      await _openDiscover(tester);
      await tester.ensureVisible(find.text('新作广场'));
      await tester.tap(find.text('新作广场'));
      await _settle(tester);

      await tester.tap(find.byKey(const ValueKey('latest-kind-illustration')));
      await _settle(tester);
      expect(
        repository.calls.any(
          (call) =>
              call.query == const FeedQuery.latest() && call.cursor == null,
        ),
        isTrue,
      );
      expect(find.text('星空合成二'), findsOneWidget);
      await tester.ensureVisible(find.text('加载更多'));
      await tester.tap(find.text('加载更多'));
      await _settle(tester);
      expect(find.text('星空合成一'), findsOneWidget);
      expect(
        repository.calls.where(
          (call) =>
              call.query == const FeedQuery.latest() && call.cursor != null,
        ),
        hasLength(1),
      );

      await tester.tap(find.byKey(const ValueKey('latest-kind-manga')));
      await _settle(tester);
      expect(
        repository.calls.any(
          (call) =>
              call.query ==
                  const FeedQuery.latest(
                    contentType: ArtworkContentType.manga,
                  ) &&
              call.cursor == null,
        ),
        isTrue,
      );
      expect(find.text('漫画合成二'), findsOneWidget);
      expect(find.text('星空合成一'), findsNothing);
      expect(find.text('星空合成二'), findsNothing);
      await tester.ensureVisible(find.text('加载更多'));
      await tester.tap(find.text('加载更多'));
      await _settle(tester);
      expect(find.text('漫画合成一'), findsOneWidget);
      expect(
        repository.calls.where(
          (call) =>
              call.query ==
                  const FeedQuery.latest(
                    contentType: ArtworkContentType.manga,
                  ) &&
              call.cursor != null,
        ),
        hasLength(1),
      );
      await tester.tap(find.text('漫画合成二'));
      await _settle(tester);
      expect(find.byTooltip('看图设置'), findsOneWidget);
      expect(repository.detailIds, ['synthetic-manga-two']);
      expect(tester.takeException(), isNull);
    },
  );
}

Future<_RecordingArtworkRepository> _mount(WidgetTester tester) async {
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  final details = _details();
  final repository = _RecordingArtworkRepository(details);
  final container = ProviderContainer(
    overrides: [
      artworkRepositoryProvider.overrideWithValue(repository),
      artistRepositoryProvider.overrideWithValue(
        DemoArtistRepository(artworks: []),
      ),
      discoveryRepositoryProvider.overrideWithValue(
        _SyntheticDiscoveryRepository(details.first.artwork),
      ),
    ],
  );
  addTearDown(container.dispose);
  await tester.pumpWidget(
    UncontrolledProviderScope(container: container, child: const PixivoApp()),
  );
  await _settle(tester);
  return repository;
}

Future<void> _openDiscover(WidgetTester tester) async {
  await tester.tap(find.byKey(const ValueKey('main-navigation-1')));
  await _settle(tester);
}

Future<void> _setRankingDate(WidgetTester tester, String date) async {
  await tester.tap(find.byKey(const ValueKey('ranking-date')));
  await _settle(tester);
  await tester.tap(find.byKey(const ValueKey('ranking-date-input-toggle')));
  await _settle(tester);
  await tester.enterText(
    find.byKey(const ValueKey('ranking-date-input')),
    date,
  );
  await tester.tap(find.text('确定'));
  await _settle(tester);
}

Future<void> _settle(WidgetTester tester) async {
  await tester.pump();
  await tester.pump();
  await waitForRenderedImages(tester);
  await tester.pumpAndSettle(
    const Duration(milliseconds: 50),
    EnginePhase.sendSemanticsUpdate,
    const Duration(seconds: 5),
  );
}

SearchFeedQuery _lastSearch(_RecordingArtworkRepository repository) =>
    repository.calls
        .map((call) => call.query)
        .whereType<SearchFeedQuery>()
        .last;

RankingFeedQuery _lastRanking(_RecordingArtworkRepository repository) =>
    repository.calls
        .map((call) => call.query)
        .whereType<RankingFeedQuery>()
        .last;

List<ArtworkDetail> _details() {
  const artist = Artist(id: 'synthetic-search-artist', name: '合成作者');
  final image = ImageVariants(
    large: Uri.parse('asset:///assets/demo/night.webp'),
  );
  final size = ImageSize(width: 800, height: 600);
  return [
    for (final (id, title, kind, day) in [
      ('synthetic-illustration-one', '星空合成一', ArtworkKind.illustration, 1),
      ('synthetic-illustration-two', '星空合成二', ArtworkKind.illustration, 2),
      ('synthetic-manga-one', '漫画合成一', ArtworkKind.manga, 1),
      ('synthetic-manga-two', '漫画合成二', ArtworkKind.manga, 2),
    ])
      ArtworkDetail(
        artwork: Artwork(
          id: id,
          title: title,
          artist: artist,
          images: image,
          size: size,
          pageCount: 1,
          kind: kind,
          tags: [ArtworkTag(name: kind == ArtworkKind.manga ? '漫画' : '星空')],
          createdAt: DateTime.utc(2026, 1, day),
        ),
        pages: [ArtworkPage(index: 0, images: image, size: size)],
      ),
  ];
}

final class _FeedCall {
  const _FeedCall(this.query, this.cursor);

  final FeedQuery query;
  final PageCursor? cursor;
}

final class _RecordingArtworkRepository extends DemoArtworkRepository {
  _RecordingArtworkRepository(List<ArtworkDetail> details)
    : super(pageSize: 1, details: details);

  final calls = <_FeedCall>[];
  final detailIds = <String>[];

  @override
  Future<PageResult<Artwork>> fetchFeed(
    FeedQuery query, {
    PageCursor? cursor,
    CancellationSignal? cancellation,
  }) {
    calls.add(_FeedCall(query, cursor));
    return super.fetchFeed(query, cursor: cursor, cancellation: cancellation);
  }

  @override
  Future<ArtworkDetail> getDetail(
    String artworkId, {
    CancellationSignal? cancellation,
  }) {
    detailIds.add(artworkId);
    return super.getDetail(artworkId, cancellation: cancellation);
  }
}

final class _SyntheticDiscoveryRepository implements DiscoveryRepository {
  const _SyntheticDiscoveryRepository(this.artwork);

  final Artwork artwork;

  @override
  Future<List<TrendingTag>> fetchTrendingTags({
    CancellationSignal? cancellation,
  }) async {
    cancellation?.throwIfCancelled();
    return [TrendingTag(name: '星空', artwork: artwork)];
  }
}

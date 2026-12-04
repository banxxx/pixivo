import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/app/theme/app_theme.dart';
import 'package:pixivo/core/errors/app_failure.dart';
import 'package:pixivo/core/network/cancellation_signal.dart';
import 'package:pixivo/core/pagination/page_cursor.dart';
import 'package:pixivo/core/pagination/page_result.dart';
import 'package:pixivo/features/artworks/application/artwork_providers.dart';
import 'package:pixivo/features/artworks/data/demo_artwork_repository.dart';
import 'package:pixivo/features/artworks/domain/artist.dart';
import 'package:pixivo/features/artworks/domain/artwork.dart';
import 'package:pixivo/features/artworks/domain/artwork_detail.dart';
import 'package:pixivo/features/artworks/domain/feed_query.dart';
import 'package:pixivo/features/artworks/domain/image_variants.dart';
import 'package:pixivo/features/discover/application/discovery_providers.dart';
import 'package:pixivo/features/discover/domain/discovery_repository.dart';
import 'package:pixivo/features/discover/domain/trending_tag.dart';
import 'package:pixivo/features/discover/presentation/discover_page.dart';

void main() {
  testWidgets('failed tags leave ranking visible and retry just the tags', (
    tester,
  ) async {
    final discovery = _DiscoveryRepository()..fail = true;
    final artworks = _RankingRepository();
    await _mount(tester, discovery, artworks);
    expect(find.text('热门标签加载失败'), findsOneWidget);
    expect(find.text('日榜合成作品'), findsOneWidget);
    expect(artworks.calls, 1);

    discovery.fail = false;
    await tester.tap(find.text('重试热门标签'));
    await tester.pumpAndSettle();
    expect(find.text('星空'), findsOneWidget);
    expect(find.text('热门标签加载失败'), findsNothing);
    expect(artworks.calls, 1);
    expect(discovery.calls, 2);
    expect(tester.takeException(), isNull);
  });

  testWidgets('failed ranking preserves tags and retries independently', (
    tester,
  ) async {
    final discovery = _DiscoveryRepository();
    final artworks = _RankingRepository()..fail = true;
    await _mount(tester, discovery, artworks);
    expect(find.text('星空'), findsOneWidget);
    expect(find.text('日榜加载失败'), findsOneWidget);

    artworks.fail = false;
    await tester.ensureVisible(find.text('重试日榜'));
    await tester.tap(find.text('重试日榜'));
    await tester.pumpAndSettle();
    expect(find.text('日榜合成作品'), findsOneWidget);
    expect(discovery.calls, 1);
    expect(artworks.calls, 2);
    expect(tester.takeException(), isNull);
  });

  testWidgets('discovery supports narrow screens with enlarged text', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 720);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await _mount(
      tester,
      _DiscoveryRepository(),
      _RankingRepository(),
      textScale: 1.5,
    );
    await tester.drag(
      find.byKey(const PageStorageKey('discover-scroll')),
      const Offset(0, -300),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}

Future<void> _mount(
  WidgetTester tester,
  _DiscoveryRepository discovery,
  _RankingRepository artworks, {
  double textScale = 1,
}) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        discoveryRepositoryProvider.overrideWithValue(discovery),
        artworkRepositoryProvider.overrideWithValue(artworks),
      ],
      child: MaterialApp(
        theme: AppTheme.light,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: TextScaler.linear(textScale)),
          child: child!,
        ),
        home: const Scaffold(body: DiscoverPage()),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

final class _DiscoveryRepository implements DiscoveryRepository {
  int calls = 0;
  bool fail = false;

  @override
  Future<List<TrendingTag>> fetchTrendingTags({
    CancellationSignal? cancellation,
  }) async {
    calls++;
    if (fail) throw const AppFailure(AppFailureKind.network);
    return [const TrendingTag(name: '星空', translatedName: '星空の風景')];
  }
}

final class _RankingRepository extends DemoArtworkRepository {
  _RankingRepository() : super(details: [ArtworkDetail(artwork: _artwork)]);

  int calls = 0;
  bool fail = false;

  @override
  Future<PageResult<Artwork>> fetchFeed(
    FeedQuery query, {
    PageCursor? cursor,
    CancellationSignal? cancellation,
  }) async {
    calls++;
    if (fail) throw const AppFailure(AppFailureKind.network);
    return super.fetchFeed(query, cursor: cursor, cancellation: cancellation);
  }
}

final _artwork = Artwork(
  id: 'synthetic-ranking',
  title: '日榜合成作品',
  artist: const Artist(id: 'synthetic-artist', name: '合成作者'),
  images: const ImageVariants(),
);

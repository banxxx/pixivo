import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/app/theme/app_theme.dart';
import 'package:pixivo/core/network/cancellation_signal.dart';
import 'package:pixivo/features/artworks/application/artwork_feed_state.dart';
import 'package:pixivo/features/artworks/application/artwork_providers.dart';
import 'package:pixivo/features/artworks/data/demo_artwork_repository.dart';
import 'package:pixivo/features/artworks/domain/artist.dart';
import 'package:pixivo/features/artworks/domain/artwork.dart';
import 'package:pixivo/features/artworks/domain/artwork_detail.dart';
import 'package:pixivo/features/artworks/domain/image_variants.dart';
import 'package:pixivo/features/artworks/presentation/artwork_detail_page.dart';
import 'package:pixivo/features/artworks/presentation/widgets/artwork_bookmark_control.dart';
import 'package:pixivo/features/artworks/presentation/widgets/artwork_feed_view.dart';
import 'package:pixivo/features/artworks/presentation/widgets/artwork_snapshot_notice.dart';

void main() {
  final savedAt = DateTime.utc(2026, 12, 4);

  testWidgets('snapshot list shows save time and an explicit refresh action', (
    tester,
  ) async {
    var refreshes = 0;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: Scaffold(
          body: CustomScrollView(
            slivers: [
              ArtworkFeedSliver(
                state: ArtworkFeedState(
                  hasLoaded: true,
                  snapshotSavedAt: savedAt,
                ),
                onRefresh: () async => refreshes++,
                onLoadMore: ({bool automatic = false}) async {},
              ),
            ],
          ),
        ),
      ),
    );
    expect(find.text('正在显示本地快照'), findsOneWidget);
    expect(find.textContaining('保存于'), findsOneWidget);
    expect(find.textContaining('图片按本地缓存显示'), findsOneWidget);
    expect(find.text('加载更多'), findsNothing);
    await tester.tap(find.text('刷新'));
    expect(refreshes, 1);
    expect(tester.takeException(), isNull);
  });

  testWidgets('snapshot detail refresh replaces the stale notice', (
    tester,
  ) async {
    final repository = _SnapshotDetailRepository(savedAt);
    final container = ProviderContainer(
      overrides: [artworkRepositoryProvider.overrideWithValue(repository)],
    );
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          theme: AppTheme.light,
          home: const ArtworkDetailPage(artworkId: 'synthetic-detail'),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(CustomScrollView), findsOneWidget);
    await tester.scrollUntilVisible(
      find.byType(ArtworkSnapshotNotice),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('正在显示本地快照'), findsOneWidget);
    repository.offline = false;
    await tester.tap(find.widgetWithText(TextButton, '刷新'));
    await tester.pumpAndSettle();
    expect(find.byType(ArtworkSnapshotNotice), findsNothing);
    expect(repository.calls, 2);
    expect(tester.takeException(), isNull);
  });

  testWidgets('an unknown cached bookmark offers state confirmation', (
    tester,
  ) async {
    final repository = DemoArtworkRepository();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [artworkRepositoryProvider.overrideWithValue(repository)],
        child: MaterialApp(
          theme: AppTheme.light,
          home: Scaffold(body: ArtworkBookmarkControl(artwork: _artwork)),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byTooltip('确认收藏状态 合成离线作品'), findsOneWidget);
    expect(find.byIcon(Icons.help_outline_rounded), findsOneWidget);
    expect(find.byIcon(Icons.favorite_rounded), findsNothing);
  });
}

final _artwork = Artwork(
  id: 'synthetic-detail',
  title: '合成离线作品',
  artist: const Artist(name: '合成作者'),
  images: const ImageVariants(),
);

final class _SnapshotDetailRepository extends DemoArtworkRepository {
  _SnapshotDetailRepository(this.savedAt) : super(details: []);

  final DateTime savedAt;
  bool offline = true;
  int calls = 0;

  @override
  Future<ArtworkDetail> getDetail(
    String id, {
    CancellationSignal? cancellation,
  }) async {
    calls++;
    return ArtworkDetail(
      artwork: _artwork,
      snapshotSavedAt: offline ? savedAt : null,
    );
  }
}

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:pixivo/app/app.dart';
import 'package:pixivo/app/router.dart';
import 'package:pixivo/features/artworks/application/artwork_providers.dart';
import 'package:pixivo/features/artworks/domain/artwork.dart';
import 'package:pixivo/features/settings/application/viewing_preferences.dart';
import 'package:pixivo/shared/widgets/artwork_image.dart';

Future<void> mountApp(
  WidgetTester tester,
  ProviderContainer container,
) async {
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(
    UncontrolledProviderScope(container: container, child: const PixivoApp()),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('tabs retain feed position and share saved artworks', (tester) async {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    await mountApp(tester, container);

    await tester.tap(find.byTooltip('收藏 夜行电车'));
    await tester.drag(
      find.byKey(const PageStorageKey('home-scroll')),
      const Offset(0, -300),
    );
    await tester.pumpAndSettle();
    final before = tester
        .state<ScrollableState>(
          find.descendant(
            of: find.byKey(const PageStorageKey('home-scroll')),
            matching: find.byType(Scrollable),
          ).first,
        )
        .position.pixels;

    await tester.tap(find.byTooltip('发现'));
    await tester.pumpAndSettle();
    expect(find.text('精选作品'), findsOneWidget);
    await tester.tap(find.byTooltip('我的'));
    await tester.pumpAndSettle();
    expect(find.text('1 件作品'), findsOneWidget);
    expect(find.text('夜行电车'), findsOneWidget);
    await tester.tap(find.byTooltip('推荐'));
    await tester.pumpAndSettle();

    final after = tester
        .state<ScrollableState>(
          find.descendant(
            of: find.byKey(const PageStorageKey('home-scroll')),
            matching: find.byType(Scrollable),
          ).first,
        )
        .position.pixels;
    expect(after, closeTo(before, 0.1));
    expect(tester.takeException(), isNull);
  });

  testWidgets('detail uses route id and returns to the feed', (tester) async {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    await mountApp(tester, container);

    await tester.tap(find.text('夜行电车').first);
    await tester.pumpAndSettle();
    expect(find.byTooltip('看图设置'), findsOneWidget);
    expect(find.byTooltip('发现'), findsNothing);
    await tester.ensureVisible(find.text('收藏作品'));
    await tester.tap(find.text('收藏作品'));
    await tester.pumpAndSettle();
    expect(container.read(savedArtworkIdsProvider), contains('night'));
    await tester.tap(find.byTooltip('返回'));
    await tester.pumpAndSettle();
    expect(find.byTooltip('取消收藏 夜行电车'), findsOneWidget);

    container.read(appRouterProvider).go('/artworks/missing');
    await tester.pumpAndSettle();
    expect(find.text('找不到这件作品'), findsOneWidget);
    await tester.tap(find.text('返回推荐'));
    await tester.pumpAndSettle();
    expect(find.byTooltip('发现'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('viewing preference changes the actual picture top inset', (tester) async {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    tester.view.padding = const FakeViewPadding(top: 24);
    tester.view.viewPadding = const FakeViewPadding(top: 24);
    addTearDown(tester.view.resetPadding);
    addTearDown(tester.view.resetViewPadding);
    await mountApp(tester, container);

    container.read(appRouterProvider).push('/artworks/night');
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(find.byType(ArtworkImage).first).dy, 0);
    await tester.tap(find.byTooltip('看图设置'));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(SwitchListTile));
    await tester.pumpAndSettle();
    expect(container.read(immersiveArtworkProvider), isFalse);
    container.read(appRouterProvider).pop();
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(find.byType(ArtworkImage).first).dy, 24);
    expect(tester.takeException(), isNull);
  });

  testWidgets('failed feed can retry through the repository boundary', (tester) async {
    final repository = RecoveringRepository();
    final container = ProviderContainer(
      overrides: [
        artworkRepositoryProvider.overrideWithValue(repository),
      ],
    );
    addTearDown(container.dispose);
    await mountApp(tester, container);
    expect(find.text('作品加载失败'), findsOneWidget);

    repository.fail = false;
    await tester.tap(find.text('重试'));
    await tester.pumpAndSettle();
    expect(find.text('没有找到作品'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}

class RecoveringRepository implements ArtworkRepository {
  bool fail = true;

  @override
  Future<List<Artwork>> fetchFeed() async {
    if (fail) throw StateError('Demo unavailable');
    return [];
  }

  @override
  Future<Artwork?> findById(String id) async => null;
}

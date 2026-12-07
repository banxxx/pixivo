import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/features/artworks/domain/feed_query.dart';
import 'package:pixivo/features/spotlights/application/spotlight_providers.dart';
import 'package:pixivo/features/spotlights/domain/spotlight.dart';

import '../../../support/main_discovery_fakes.dart';
import '../../../support/image_loading.dart';

void main() {
  testWidgets(
    'failed feature leaves following visible and retries only feature',
    (tester) async {
      final f = MainDiscoveryFixture()..spotlights.fail = true;
      await _mount(tester, f);
      expect(find.text('特辑加载失败'), findsOneWidget);
      expect(find.text('我关注的'), findsOneWidget);
      final feedCalls = f.artworks.queries.length;
      f.spotlights.fail = false;
      await tester.ensureVisible(find.text('重试特辑'));
      await tester.tap(find.text('重试特辑'));
      await tester.pump();
      await tester.pump();
      final state = f.container.read(
        spotlightFeedProvider(SpotlightCategory.all),
      );
      expect(state.isInitialLoading, isFalse);
      expect(state.isRefreshing, isFalse);
      expect(state.items, hasLength(3));
      await settleImageWidgets(tester);
      expect(find.text('相似却又截然不同'), findsOneWidget);
      expect(f.spotlights.calls, 2);
      expect(f.artworks.queries.length, feedCalls);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('failed following preserves feature and retries independently', (
    tester,
  ) async {
    final f = MainDiscoveryFixture()..artworks.fail = true;
    await _mount(tester, f);
    expect(find.text('相似却又截然不同'), findsOneWidget);
    expect(find.text('关注动态加载失败'), findsOneWidget);
    final featureCalls = f.spotlights.calls;
    f.artworks.fail = false;
    await Scrollable.ensureVisible(
      tester.element(find.text('重试关注动态')),
      alignment: .5,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('重试关注动态'));
    await settleImageWidgets(tester);
    expect(find.text('夜行电车'), findsOneWidget);
    expect(f.spotlights.calls, featureCalls);
    expect(f.artworks.queries.last, isA<FollowingFeedQuery>());
    expect(tester.takeException(), isNull);
  });

  testWidgets('discovery supports narrow screens with enlarged text', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 720);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await _mount(tester, MainDiscoveryFixture(), keepViewport: true);
    await tester.drag(
      find.byKey(const PageStorageKey('discover-scroll')),
      const Offset(0, -350),
    );
    await settleImageWidgets(tester);
    expect(tester.takeException(), isNull);
  });
}

Future<void> _mount(
  WidgetTester tester,
  MainDiscoveryFixture f, {
  bool keepViewport = false,
}) async {
  if (!keepViewport) {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
  }
  addTearDown(f.dispose);
  await tester.pumpWidget(f.app());
  await settleImageWidgets(tester);
  f.go('/discover');
  await settleImageWidgets(tester);
}

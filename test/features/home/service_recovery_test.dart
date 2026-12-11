import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/core/errors/app_failure.dart';
import 'package:pixivo/core/pagination/page_result.dart';
import 'package:pixivo/features/artworks/domain/artwork.dart';
import 'package:pixivo/features/artworks/application/artwork_providers.dart';
import 'package:pixivo/features/downloads/presentation/downloads_page.dart';

import '../../support/offline_recovery_fakes.dart';
import '../../support/main_discovery_fakes.dart';
import '../../support/image_loading.dart';

void main() {
  Future<OfflineFixture> mount(WidgetTester t, {bool large = false}) async {
    final f = OfflineFixture()
      ..artworks.failure = AppFailureKind.serviceUnavailable;
    await f.mount(t, large: large);
    addTearDown(() => f.dispose(t));
    return f;
  }

  testWidgets(
    'Z3 service page keeps navigation and opens local-only downloads',
    (t) async {
      final f = await mount(t);
      expect(find.text('暂时无法加载推荐'), findsOneWidget);
      expect(ofKey('home-trending'), findsNothing);
      expect(ofKey('home-category-manga'), findsOneWidget);
      expect(f.artworks.requests, hasLength(1));
      await t.tap(ofKey('home-service-secondary'));
      await settleImageWidgets(t);
      expect(
        t.widget<DownloadsPage>(find.byType(DownloadsPage)).localOnly,
        true,
      );
      expect(f.artworks.requests, hasLength(1));
    },
  );

  testWidgets(
    'Z3 explicit retry coalesces and reports only fresh nonempty success',
    (t) async {
      final f = await mount(t);
      final gate = Completer<PageResult<Artwork>>();
      f.artworks.gate = gate;
      final button = t.widget<FilledButton>(ofKey('home-service-primary'));
      button.onPressed!();
      button.onPressed!();
      await t.pump();
      expect(f.artworks.requests, hasLength(2));
      expect(ofKey('home-service-updated'), findsNothing);
      expect(
        t.widget<FilledButton>(ofKey('home-service-primary')).onPressed,
        isNull,
      );
      gate.complete(
        PageResult(
          items: mainDiscoveryDetails.map((a) => a.artwork).take(3).toList(),
        ),
      );
      await settleImageWidgets(t);
      expect(ofKey('home-service-updated'), findsOneWidget);
      expect(find.text('推荐已更新'), findsOneWidget);
      await t.pump(const Duration(seconds: 4));
      expect(ofKey('home-service-updated'), findsNothing);
    },
  );

  for (final outcome in ['failed', 'empty', 'snapshot']) {
    testWidgets('Z3 $outcome retry cannot claim service recovery', (t) async {
      final f = await mount(t);
      if (outcome != 'failed') {
        f.artworks.failure = null;
        f.artworks.result = PageResult(
          items: outcome == 'empty'
              ? []
              : mainDiscoveryDetails.map((a) => a.artwork).take(3).toList(),
          snapshotSavedAt: outcome == 'snapshot'
              ? DateTime.utc(2026, 12, 8)
              : null,
        );
      }
      await t.tap(ofKey('home-service-primary'));
      await settleImageWidgets(t);
      expect(ofKey('home-service-updated'), findsNothing);
      expect(f.artworks.requests, hasLength(2));
    });
  }

  for (final change in ['account', 'repository', 'category', 'route']) {
    testWidgets(
      'Z3 late success after $change cannot show an old recovery notice',
      (t) async {
        final f = await mount(t);
        final gate = Completer<PageResult<Artwork>>();
        f.artworks.gate = gate;
        await t.tap(ofKey('home-service-primary'));
        await t.pump();
        switch (change) {
          case 'account':
            f.artworks.gate = null;
            f.changeScope();
          case 'repository':
            f.artworks = OfflineArtworks()
              ..failure = AppFailureKind.serviceUnavailable;
            f.container.invalidate(artworkRepositoryProvider);
          case 'category':
            f.artworks.gate = null;
            f.router.go('/home?category=manga');
          case 'route':
            unawaited(f.router.push('/search'));
        }
        await t.pump();
        gate.complete(
          PageResult(
            items: mainDiscoveryDetails.map((a) => a.artwork).take(3).toList(),
          ),
        );
        await settleImageWidgets(t);
        if (change == 'route') {
          f.router.pop();
          await settleImageWidgets(t);
        }
        expect(ofKey('home-service-updated'), findsNothing);
      },
    );
  }

  testWidgets('Z3 large text keeps both recovery actions reachable', (t) async {
    await mount(t, large: true);
    await t.ensureVisible(ofKey('home-service-secondary'));
    expect(ofKey('home-service-secondary').hitTestable(), findsOneWidget);
    expect(t.takeException(), isNull);
  });
}

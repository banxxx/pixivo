import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/app/app.dart';
import 'package:pixivo/app/router.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pixivo/core/errors/app_failure.dart';
import 'package:pixivo/core/pagination/page_result.dart';
import 'package:pixivo/features/artworks/application/artwork_feed_controller.dart';
import 'package:pixivo/features/artworks/application/artwork_providers.dart';
import 'package:pixivo/features/artworks/application/bookmark_controller.dart';
import 'package:pixivo/features/artworks/domain/artwork.dart';
import 'package:pixivo/features/artworks/domain/feed_query.dart';
import 'package:pixivo/features/auth/application/auth_providers.dart';
import 'package:pixivo/features/discover/application/discovery_providers.dart';
import 'package:pixivo/features/discover/domain/trending_tag.dart';
import 'package:pixivo/features/downloads/application/download_controller.dart';
import 'package:pixivo/features/downloads/domain/download_models.dart';
import 'package:pixivo/features/settings/application/app_preferences_provider.dart';
import 'package:pixivo/features/settings/domain/interaction_preferences.dart';

import '../../support/download_management_fakes.dart';
import '../../support/image_loading.dart';
import '../../support/main_discovery_fakes.dart';
import '../../support/offline_recovery_fakes.dart';

const category = StartupDestination.recommended;
final query = FeedQuery.recommended();
void main() {
  Future<OfflineFixture> mount(
    WidgetTester t, {
    OfflineFixture? fixture,
    String route = '/home',
    bool pending = false,
    bool large = false,
    bool dark = false,
  }) async {
    final f = fixture ?? OfflineFixture();
    addTearDown(() => f.dispose(t));
    await f.mount(t, route: route, pending: pending, large: large, dark: dark);
    return f;
  }

  Future<void> recovered(WidgetTester t, OfflineFixture f) async {
    await f.connect(t, NetworkAccess.offline);
    await f.connect(t, NetworkAccess.wifi);
  }

  for (final failure in [AppFailureKind.network, AppFailureKind.timeout]) {
    testWidgets(
      '$failure shows Y1 with retained navigation and offline entry',
      (t) async {
        final f = OfflineFixture()..artworks.failure = failure;
        await mount(t, fixture: f);
        expect(ofKey('home-offline'), findsOneWidget);
        expect(ofKey('home-trending'), findsNothing);
        expect(ofKey('home-header'), findsOneWidget);
        expect(ofKey('main-navigation-0'), findsOneWidget);
        await t.tap(ofKey('home-offline-secondary'));
        await settleImageWidgets(t);
        expect(ofKey('downloads-offline-empty'), findsOneWidget);
        expect(f.router.state.uri.toString(), '/downloads?offline=true');
      },
    );
  }
  for (final failure in [
    AppFailureKind.authenticationRequired,
    AppFailureKind.permissionDenied,
    AppFailureKind.rateLimited,
    AppFailureKind.serviceUnavailable,
  ]) {
    testWidgets('$failure is not described as offline', (t) async {
      await mount(t, fixture: OfflineFixture()..artworks.failure = failure);
      expect(ofKey('home-offline'), findsNothing);
    });
  }
  testWidgets('offline retry deduplicates taps and restores feed', (t) async {
    final f = await mount(
      t,
      fixture: OfflineFixture()..artworks.failure = AppFailureKind.network,
    );
    final gate = Completer<PageResult<Artwork>>();
    f.artworks.gate = gate;
    await t.tap(ofKey('home-offline-primary'));
    await t.pump();
    await t.tap(ofKey('home-offline-primary'));
    await t.pump();
    expect(f.artworks.requests.length, 2);
    expect(ofKey('home-offline'), findsOneWidget);
    gate.complete(PageResult(items: [mainDiscoveryDetails.first.artwork]));
    f.artworks.gate = null;
    f.artworks.failure = null;
    await settleImageWidgets(t);
    expect(ofKey('home-offline'), findsNothing);
    expect(find.text('夜行电车'), findsOneWidget);
  });
  testWidgets(
    'pending recommended request times out and late result cannot alter bookmarks',
    (t) async {
      final f = OfflineFixture(), gate = Completer<PageResult<Artwork>>();
      f.artworks.gate = gate;
      await mount(t, fixture: f, pending: true);
      final signal = f.artworks.requests.single.$3!;
      await t.pump(const Duration(seconds: 20));
      await t.pump();
      expect(ofKey('home-offline'), findsOneWidget);
      expect(signal.isCancelled, isTrue);
      gate.complete(PageResult(items: [mainDiscoveryDetails.first.artwork]));
      await t.pump();
      expect(f.container.read(artworkFeedProvider(query)).items, isEmpty);
      expect(f.container.read(bookmarkControllerProvider), isEmpty);
    },
  );
  testWidgets(
    'transport recovery retains content and cursor until manual refresh',
    (t) async {
      final f = await mount(t);
      final before = f.container.read(artworkFeedProvider(query));
      final calls = f.artworks.requests.length, tags = f.tags.calls;
      await recovered(t, f);
      expect(ofKey('home-connection-refresh'), findsOneWidget);
      expect(f.artworks.requests.length, calls);
      expect(f.tags.calls, tags);
      final after = f.container.read(artworkFeedProvider(query));
      expect(after.items, before.items);
      expect(after.nextCursor, before.nextCursor);
      expect(find.text('检测到网络连接，点击刷新重试。'), findsOneWidget);
      f.artworks.failure = AppFailureKind.network;
      await t.tap(ofKey('home-connection-refresh'));
      await settleImageWidgets(t);
      expect(ofKey('home-offline'), findsNothing);
      expect(f.container.read(artworkFeedProvider(query)).items, before.items);
      expect(
        f.container.read(artworkFeedProvider(query)).nextCursor,
        before.nextCursor,
      );
      expect(f.artworks.requests.length, calls + 1);
    },
  );
  testWidgets(
    'unknown and connected-to-connected events do not claim recovery',
    (t) async {
      final f = await mount(t);
      await f.connect(t, NetworkAccess.unknown);
      await f.connect(t, NetworkAccess.wifi);
      await f.connect(t, NetworkAccess.cellular);
      expect(ofKey('home-connection-refresh'), findsNothing);
      await recovered(t, f);
      expect(ofKey('home-connection-refresh'), findsOneWidget);
      await f.connect(t, NetworkAccess.offline);
      expect(ofKey('home-connection-refresh'), findsNothing);
    },
  );
  for (final identity in ['account', 'user', 'repository', 'category']) {
    testWidgets('$identity change clears pending recovery notice', (t) async {
      final f = await mount(t);
      await recovered(t, f);
      switch (identity) {
        case 'account':
          f.changeScope();
        case 'user':
          f.user = 'synthetic-other';
          f.container.invalidate(currentUserIdProvider);
        case 'repository':
          f.artworks = OfflineArtworks();
          f.container.invalidate(artworkRepositoryProvider);
        case 'category':
          f.router.go('/home?category=manga');
      }
      await settleImageWidgets(t);
      expect(ofKey('home-connection-refresh'), findsNothing);
    });
  }
  testWidgets('scope change during refresh isolates late data and busy state', (
    t,
  ) async {
    final f = await mount(t);
    await recovered(t, f);
    final gate = Completer<PageResult<Artwork>>();
    f.artworks.gate = gate;
    await t.tap(ofKey('home-connection-refresh'));
    await t.pump();
    final old = f.artworks.requests.last.$3!;
    f.artworks = OfflineArtworks()..failure = AppFailureKind.network;
    f.container.invalidate(artworkRepositoryProvider);
    f.changeScope();
    await t.pump();
    await t.pump();
    expect(old.isCancelled, isTrue);
    gate.complete(PageResult(items: [mainDiscoveryDetails.first.artwork]));
    await settleImageWidgets(t);
    expect(ofKey('home-offline'), findsOneWidget);
    expect(
      t.widget<FilledButton>(ofKey('home-offline-primary')).onPressed,
      isNotNull,
    );
    expect(f.container.read(artworkFeedProvider(query)).items, isEmpty);
  });
  testWidgets('hanging trend refresh is bounded independently and can retry', (
    t,
  ) async {
    final f = await mount(t);
    await recovered(t, f);
    final gate = Completer<List<TrendingTag>>();
    f.tags.pending = gate;
    await t.tap(ofKey('home-connection-refresh'));
    await t.pump();
    await t.pump(const Duration(seconds: 20));
    await t.pump();
    expect(f.container.read(trendingTagsProvider).error, isA<AppFailure>());
    gate.complete([const TrendingTag(name: 'late')]);
    await t.pump();
    expect(find.text('#late'), findsNothing);
    f.tags.pending = null;
    await t.tap(find.text('趋势加载失败，重试'));
    await settleImageWidgets(t);
    expect(find.text('#夜景'), findsOneWidget);
  });
  testWidgets(
    'snapshot survives connection hint without automatic pagination',
    (t) async {
      final f = OfflineFixture()
        ..artworks.result = PageResult(
          items: [mainDiscoveryDetails.first.artwork],
          snapshotSavedAt: DateTime.utc(2026, 12, 8),
        );
      await mount(t, fixture: f);
      await recovered(t, f);
      await t.drag(find.byType(CustomScrollView).first, const Offset(0, -400));
      await t.pumpAndSettle();
      expect(f.artworks.requests.length, 1);
      expect(
        f.container.read(artworkFeedProvider(query)).snapshotSavedAt,
        isNotNull,
      );
    },
  );
  testWidgets(
    'offline downloads default to completed with no image or transfer requests',
    (t) async {
      final f = OfflineFixture();
      f.downloads.seed([
        managementJob('done', DownloadPageStatus.completed),
        managementJob('active', DownloadPageStatus.paused),
        managementJob('bad', DownloadPageStatus.failed),
      ]);
      await mount(t, fixture: f, route: '/downloads?offline=true');
      expect(ofKey('downloads-offline-notice'), findsOneWidget);
      expect(ofKey('downloads-storage-card'), findsNothing);
      expect(ofKey('download-open-done'), findsOneWidget);
      expect(f.images.requests, isEmpty);
      expect(f.downloads.transport.started, isEmpty);
      await t.tap(ofKey('downloads-tab-active'));
      await t.pumpAndSettle();
      expect(ofKey('download-resume-active'), findsNothing);
      await t.tap(ofKey('downloads-tab-failed'));
      await t.pumpAndSettle();
      expect(ofKey('download-retry-bad'), findsNothing);
      expect(ofKey('downloads-all'), findsNothing);
      expect(f.downloads.transport.resumes, isEmpty);
    },
  );
  testWidgets(
    'offline completed open validates file and preserves offline route',
    (t) async {
      final f = OfflineFixture();
      f.downloads.seed([managementJob('done', DownloadPageStatus.completed)]);
      await mount(t, fixture: f, route: '/downloads?offline=true');
      await t.tap(ofKey('download-open-done'));
      await t.pumpAndSettle();
      expect(find.text('synthetic offline done'), findsOneWidget);
      expect(
        f.router.routeInformationProvider.value.uri.queryParameters['offline'],
        'true',
      );
      expect(f.downloads.files.opened.length, 3);
      expect(f.images.requests, isEmpty);
    },
  );
  testWidgets('missing offline files do not offer or trigger network retry', (
    t,
  ) async {
    final f = OfflineFixture();
    final job = managementJob('done', DownloadPageStatus.completed);
    f.downloads.seed([job]);
    await mount(t, fixture: f, route: '/downloads?offline=true');
    f.downloads.files.missingPaths.add(job.pages.first.relativePath!);
    await t.tap(ofKey('download-open-done'));
    await t.pumpAndSettle();
    expect(ofKey('download-missing-dialog'), findsOneWidget);
    expect(ofKey('download-missing-retry'), findsNothing);
    expect(ofKey('download-missing-available'), findsOneWidget);
    await t.tap(ofKey('download-missing-available'));
    await t.pumpAndSettle();
    expect(find.text('synthetic offline done'), findsOneWidget);
    expect(f.downloads.transport.started, isEmpty);
  });
  testWidgets('empty offline library returns home with truthful retry action', (
    t,
  ) async {
    final f = await mount(t, route: '/downloads?offline=true');
    expect(ofKey('downloads-offline-empty'), findsOneWidget);
    expect(ofKey('downloads-tabs'), findsNothing);
    expect(find.byTooltip('下载设置'), findsNothing);
    await t.tap(ofKey('downloads-offline-primary'));
    await settleImageWidgets(t);
    expect(f.router.routeInformationProvider.value.uri.path, '/home');
  });
  testWidgets('unfinished tasks without local pages use offline empty state', (
    t,
  ) async {
    final f = OfflineFixture();
    f.downloads.seed([managementJob('bad', DownloadPageStatus.failed)]);
    await mount(t, fixture: f, route: '/downloads?offline=true');
    expect(ofKey('downloads-offline-empty'), findsOneWidget);
    expect(f.downloads.store.jobs.keys, contains('bad'));
  });
  testWidgets('offline edit and delete retain existing explicit confirmation', (
    t,
  ) async {
    final f = OfflineFixture();
    f.downloads.seed([managementJob('done', DownloadPageStatus.completed)]);
    await mount(t, fixture: f, route: '/downloads?offline=true');
    await t.tap(ofKey('downloads-edit'));
    await t.pumpAndSettle();
    await t.tap(ofKey('download-select-done'));
    await t.pumpAndSettle();
    await t.tap(ofKey('downloads-delete-selected'));
    await t.pumpAndSettle();
    expect(ofKey('download-delete-dialog'), findsOneWidget);
    expect(f.downloads.files.attempts, isEmpty);
    await t.tap(ofKey('download-dialog-confirm'));
    await t.pumpAndSettle();
    expect(f.downloads.store.jobs, isEmpty);
    expect(ofKey('downloads-offline-empty'), findsOneWidget);
  });
  testWidgets(
    'manager replacement while opening cannot navigate stale offline file',
    (t) async {
      final f = OfflineFixture();
      f.downloads.seed([managementJob('done', DownloadPageStatus.completed)]);
      await mount(t, fixture: f, route: '/downloads?offline=true');
      final gate = Completer<void>();
      f.downloads.files.openGate = gate;
      await t.tap(ofKey('download-open-done'));
      await t.pump();
      final next = ManagementFixture();
      await next.manager.initialize();
      f.downloads.extraManagers.add(next.manager);
      f.manager = next.manager;
      f.container.invalidate(downloadManagerProvider);
      await t.pump();
      gate.complete();
      await t.pumpAndSettle();
      expect(f.router.routeInformationProvider.value.uri.path, '/downloads');
      expect(ofKey('downloads-offline-empty'), findsOneWidget);
    },
  );
  testWidgets(
    'viewer clears pending old manager result before any file image',
    (t) async {
      final f = OfflineFixture();
      f.downloads.seed([managementJob('done', DownloadPageStatus.completed)]);
      final gate = Completer<void>();
      f.downloads.files.openGate = gate;
      await mount(t, fixture: f, route: '/local-viewer/done', pending: true);
      final next = ManagementFixture();
      await next.manager.initialize();
      f.downloads.extraManagers.add(next.manager);
      f.manager = next.manager;
      f.container.invalidate(downloadManagerProvider);
      await t.pump();
      gate.complete();
      await t.pumpAndSettle();
      expect(find.byType(Image), findsNothing);
      expect(f.images.requests, isEmpty);
    },
  );
  for (final route in ['/home', '/downloads?offline=true']) {
    testWidgets('$route large text remains scrollable in dark mode', (t) async {
      await mount(
        t,
        fixture: OfflineFixture()..artworks.failure = AppFailureKind.network,
        route: route,
        large: true,
        dark: true,
      );
      final prefix = route == '/home' ? 'home-offline' : 'downloads-offline';
      await t.ensureVisible(ofKey('$prefix-secondary'));
      await t.pumpAndSettle();
      expect(t.takeException(), isNull);
      expect(
        t.getRect(ofKey('$prefix-secondary')).width,
        lessThanOrEqualTo(256),
      );
    });
  }
  testWidgets(
    'production router binds offline query to empty download page without main',
    (t) async {
      final f = OfflineFixture();
      addTearDown(() => f.dispose(t));
      final router = f.container.read(appRouterProvider);
      router.go('/downloads?offline=true');
      await t.pumpWidget(
        UncontrolledProviderScope(
          container: f.container,
          child: const PixivoApp(),
        ),
      );
      await settleImageWidgets(t);
      expect(ofKey('downloads-offline-empty'), findsOneWidget);
    },
  );
}

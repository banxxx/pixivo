import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/core/errors/app_failure.dart';
import 'package:pixivo/features/novels/application/novel_providers.dart';
import 'package:pixivo/features/novels/domain/novel.dart';
import 'package:pixivo/features/settings/application/app_preferences_provider.dart'
    show NetworkAccess;

import '../../support/image_loading.dart';
import '../../support/offline_recovery_fakes.dart';

Finder recoveryKey(String key) => find.byKey(ValueKey(key));

Future<void> loadPreviewFont(WidgetTester t) => t.runAsync(() async {
  final bytes = await File('assets/fonts/NotoSansSC.ttf').readAsBytes();
  await (FontLoader(
    'Noto Sans SC',
  )..addFont(Future.value(ByteData.sublistView(bytes)))).load();
});

Future<void> capturePreview(WidgetTester t, GlobalKey key, String path) =>
    t.runAsync(() async {
      final image =
          await (key.currentContext!.findRenderObject()
                  as RenderRepaintBoundary)
              .toImage(pixelRatio: 1);
      try {
        final bytes = (await image.toByteData(format: ui.ImageByteFormat.png))!
            .buffer
            .asUint8List();
        await File(path).writeAsBytes(bytes, flush: true);
      } finally {
        image.dispose();
      }
    });

void main() {
  testWidgets(
    'novel discovery recovery waits for a tap and refreshes only recommendations',
    (t) async {
      await loadPreviewFont(t);
      const recommendation = NovelQuery();
      const weekly = NovelQuery(
        kind: NovelFeedKind.ranking,
        ranking: NovelRanking.week,
      );
      final captureKey = GlobalKey();
      final f = OfflineFixture()..novels.failure = AppFailureKind.network;
      addTearDown(() => f.dispose(t));
      await f.mount(
        t,
        route: '/novels',
        dark: true,
        large: true,
        captureKey: captureKey,
      );
      expect(f.novels.requests, containsAll([recommendation, weekly]));
      final requestCount = f.novels.requests.length;
      final before = f.container.read(novelFeedProvider(recommendation));

      await f.connect(t, NetworkAccess.offline);
      await f.connect(t, NetworkAccess.wifi);
      expect(recoveryKey('novel-browse-connection-refresh'), findsOneWidget);
      expect(find.text('检测到网络连接，点击刷新重试。'), findsOneWidget);
      expect(f.novels.requests, hasLength(requestCount));
      expect(
        f.container.read(novelFeedProvider(recommendation)).items,
        before.items,
      );
      expect(
        f.container.read(novelFeedProvider(recommendation)).nextCursor,
        before.nextCursor,
      );
      expect(
        recoveryKey('novel-browse-connection-refresh').hitTestable(),
        findsOneWidget,
      );
      expect(t.takeException(), isNull);
      await capturePreview(
        t,
        captureKey,
        '../artifacts/ui-implementation/novel-browse-recovery-dark-large.png',
      );

      f.novels.failure = null;
      await t.tap(recoveryKey('novel-browse-connection-refresh'));
      await settleImageWidgets(t);
      expect(f.novels.requests, hasLength(requestCount + 1));
      expect(f.novels.requests.last, recommendation);
      expect(
        f.novels.requests.where((query) => query.kind == NovelFeedKind.ranking),
        hasLength(1),
      );
      expect(recoveryKey('novel-browse-connection-refresh'), findsNothing);
      expect(t.takeException(), isNull);
    },
  );

  testWidgets(
    'more recommendations recovery is manual and resets with repository scope',
    (t) async {
      await loadPreviewFont(t);
      const query = NovelQuery();
      final captureKey = GlobalKey();
      final f = OfflineFixture()..novels.failure = AppFailureKind.network;
      addTearDown(() => f.dispose(t));
      await f.mount(
        t,
        route: '/novels/recommended',
        dark: true,
        large: true,
        captureKey: captureKey,
      );
      expect(f.novels.requests, [query]);
      await f.connect(t, NetworkAccess.offline);
      await f.connect(t, NetworkAccess.wifi);
      expect(
        recoveryKey('novel-recommended-connection-refresh'),
        findsOneWidget,
      );
      expect(f.novels.requests, [query]);
      await capturePreview(
        t,
        captureKey,
        '../artifacts/ui-implementation/novel-list-recovery-dark-large.png',
      );

      f.novels = OfflineNovels()..failure = AppFailureKind.network;
      f.container.invalidate(novelRepositoryProvider);
      await settleImageWidgets(t);
      expect(recoveryKey('novel-recommended-connection-refresh'), findsNothing);
      await f.connect(t, NetworkAccess.offline);
      await f.connect(t, NetworkAccess.wifi);
      expect(
        recoveryKey('novel-recommended-connection-refresh'),
        findsOneWidget,
      );

      f.novels.failure = null;
      await t.tap(recoveryKey('novel-recommended-connection-refresh'));
      await settleImageWidgets(t);
      expect(f.novels.requests, [query, query]);
      expect(recoveryKey('novel-recommended-connection-refresh'), findsNothing);
      expect(t.takeException(), isNull);
    },
  );
}

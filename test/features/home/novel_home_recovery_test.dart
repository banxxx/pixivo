import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/core/errors/app_failure.dart';
import 'package:pixivo/core/pagination/page_result.dart';
import 'package:pixivo/features/novels/application/novel_providers.dart';
import 'package:pixivo/features/novels/domain/novel.dart';
import 'package:pixivo/features/settings/application/app_preferences_provider.dart'
    show NetworkAccess;

import '../../support/image_loading.dart';
import '../../support/offline_recovery_fakes.dart';

Finder recoveryKey(String key) => find.byKey(ValueKey(key));

void main() {
  Future<OfflineFixture> mountNovelHome(
    WidgetTester t, {
    OfflineFixture? fixture,
    bool large = false,
    bool dark = false,
    GlobalKey? captureKey,
  }) async {
    final f = fixture ?? OfflineFixture();
    addTearDown(() => f.dispose(t));
    await f.mount(
      t,
      route: '/home?category=novel',
      large: large,
      dark: dark,
      captureKey: captureKey,
    );
    return f;
  }

  testWidgets(
    'novel Home connection recovery stays manual and retries only the novel feed',
    (t) async {
      await t.runAsync(() async {
        final bytes = await File('assets/fonts/NotoSansSC.ttf').readAsBytes();
        await (FontLoader(
          'Noto Sans SC',
        )..addFont(Future.value(ByteData.sublistView(bytes)))).load();
      });
      const query = NovelQuery(kind: NovelFeedKind.recommended);
      final captureKey = GlobalKey();
      final f = await mountNovelHome(
        t,
        fixture: OfflineFixture()..novels.failure = AppFailureKind.network,
        large: true,
        dark: true,
        captureKey: captureKey,
      );
      expect(f.novels.requests, [query]);
      final before = f.container.read(novelFeedProvider(query));
      final artworkCalls = f.artworks.requests.length;
      final trendCalls = f.tags.calls;

      await f.connect(t, NetworkAccess.offline);
      await f.connect(t, NetworkAccess.wifi);
      expect(recoveryKey('home-connection-refresh'), findsOneWidget);
      expect(find.text('检测到网络连接，点击刷新重试。'), findsOneWidget);
      expect(f.novels.requests, [query]);
      expect(f.artworks.requests, hasLength(artworkCalls));
      expect(f.tags.calls, trendCalls);
      expect(f.container.read(novelFeedProvider(query)).items, before.items);
      expect(
        f.container.read(novelFeedProvider(query)).nextCursor,
        before.nextCursor,
      );
      expect(
        recoveryKey('home-connection-refresh').hitTestable(),
        findsOneWidget,
      );
      expect(t.takeException(), isNull);

      await t.runAsync(() async {
        final image =
            await (captureKey.currentContext!.findRenderObject()
                    as RenderRepaintBoundary)
                .toImage(pixelRatio: 1);
        try {
          final bytes = (await image.toByteData(
            format: ui.ImageByteFormat.png,
          ))!.buffer.asUint8List();
          await File(
            '../artifacts/ui-implementation/novel-home-recovery-dark-large.png',
          ).writeAsBytes(bytes, flush: true);
        } finally {
          image.dispose();
        }
      });

      f.novels.failure = null;
      final gate = f.novels.feedGate = Completer<PageResult<Novel>>();
      await t.tap(recoveryKey('home-connection-refresh'));
      await t.pump();
      expect(f.novels.requests, [query, query]);
      expect(recoveryKey('home-connection-refresh'), findsNothing);
      expect(f.artworks.requests, hasLength(artworkCalls));
      expect(f.tags.calls, trendCalls);

      gate.complete(PageResult(items: f.novels.demo.samples.take(3).toList()));
      await settleImageWidgets(t);
      expect(f.container.read(novelFeedProvider(query)).items, hasLength(3));
      expect(t.takeException(), isNull);
    },
  );

  testWidgets(
    'novel Home connection recovery clears when the novel repository changes',
    (t) async {
      final f = await mountNovelHome(
        t,
        fixture: OfflineFixture()..novels.failure = AppFailureKind.network,
      );
      await f.connect(t, NetworkAccess.offline);
      await f.connect(t, NetworkAccess.wifi);
      expect(recoveryKey('home-connection-refresh'), findsOneWidget);

      f.novels = OfflineNovels()..failure = AppFailureKind.network;
      f.container.invalidate(novelRepositoryProvider);
      await settleImageWidgets(t);
      expect(recoveryKey('home-connection-refresh'), findsNothing);
      expect(f.novels.requests, isNotEmpty);
    },
  );
}

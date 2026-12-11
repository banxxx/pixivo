import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/core/errors/app_failure.dart';
import 'package:pixivo/core/network/api_retry_policy.dart';
import 'package:pixivo/core/pagination/page_result.dart';
import 'package:pixivo/features/artworks/application/artwork_feed_controller.dart';
import 'package:pixivo/features/artworks/application/artwork_providers.dart';
import 'package:pixivo/features/artworks/domain/artwork.dart';
import 'package:pixivo/features/artworks/domain/feed_query.dart';

import '../../support/offline_recovery_fakes.dart';
import '../../support/rate_limit_fakes.dart';
import '../../support/image_loading.dart';

void main() {
  Future<OfflineFixture> mount(
    WidgetTester t, {
    AppFailure? failure = syntheticRateLimit,
    bool large = false,
    bool dark = false,
  }) async {
    final f = OfflineFixture()..artworks = (LimitedArtworks()..limit = failure);
    await f.mount(t, large: large, dark: dark);
    addTearDown(() => f.dispose(t));
    return f;
  }

  testWidgets(
    'known wait disables retry and pull refresh without trend requests',
    (t) async {
      final f = await mount(t);
      expect(find.text('42 秒后可重试'), findsOneWidget);
      expect(
        t.widget<FilledButton>(ofKey('home-rate-limit-retry')).onPressed,
        isNull,
      );
      expect(ofKey('home-trending'), findsNothing);
      final trends = f.tags.calls;
      await t.drag(find.byType(CustomScrollView).first, const Offset(0, 350));
      await t.pumpAndSettle();
      expect(f.artworks.requests, hasLength(1));
      expect(f.tags.calls, trends);
      expect(find.text('请求暂时受限'), findsOneWidget);
    },
  );
  testWidgets('expiry does not fetch and manual retry coalesces repeat taps', (
    t,
  ) async {
    final f = await mount(t);
    f.now = f.now.add(const Duration(seconds: 42));
    await t.pump(const Duration(seconds: 1));
    expect(find.text('可以重新尝试了'), findsOneWidget);
    expect(f.artworks.requests, hasLength(1));
    final repo = f.artworks as LimitedArtworks;
    repo.limit = null;
    repo.gate = Completer<PageResult<Artwork>>();
    await t.tap(ofKey('home-rate-limit-retry'));
    final controller = f.container.read(
      artworkFeedProvider(const FeedQuery.recommended()).notifier,
    );
    unawaited(controller.refresh());
    await t.pump();
    expect(repo.requests, hasLength(2));
    repo.gate!.complete(PageResult(items: const []));
    await settleImageWidgets(t);
    expect(ofKey('home-rate-limit'), findsNothing);
    expect(t.takeException(), isNull);
  });
  testWidgets(
    'no server time has no countdown and only explicit retry fetches',
    (t) async {
      final f = await mount(
        t,
        failure: const AppFailure(AppFailureKind.rateLimited),
      );
      expect(find.text('服务未提供具体恢复时间。', findRichText: true), findsNothing);
      expect(find.textContaining('服务未提供具体恢复时间'), findsOneWidget);
      expect(find.textContaining('秒后'), findsNothing);
      await t.pump(const Duration(minutes: 3));
      expect(f.artworks.requests, hasLength(1));
      (f.artworks as LimitedArtworks).limit = null;
      await t.tap(ofKey('home-rate-limit-retry'));
      await settleImageWidgets(t);
      expect(f.artworks.requests, hasLength(2));
    },
  );
  testWidgets(
    'switching recommendation categories cannot reset wait or expiry consent',
    (t) async {
      final f = await mount(t);
      final initialDeadline = f.container
          .read(artworkFeedProvider(const FeedQuery.recommended()))
          .initialError!
          .retryNotBefore;
      f.router.go('/home?category=manga');
      await t.pumpAndSettle();
      expect(f.artworks.requests, hasLength(1));
      const manga = FeedQuery.recommended(
        contentType: ArtworkContentType.manga,
      );
      expect(
        f.container
            .read(artworkFeedProvider(manga))
            .initialError!
            .retryNotBefore,
        initialDeadline,
      );
      f.now = f.now.add(const Duration(seconds: 50));
      f.router.go('/home?category=illustration');
      await t.pumpAndSettle();
      expect(f.artworks.requests, hasLength(1));
      expect(find.text('可以重新尝试了'), findsOneWidget);
    },
  );
  for (final change in ['account', 'repository']) {
    testWidgets('replacement $change has an independent limit scope', (
      t,
    ) async {
      final f = await mount(t);
      final old = f.artworks as LimitedArtworks;
      old.limit = null;
      if (change == 'account') {
        f.changeScope();
      } else {
        f.artworks = LimitedArtworks()..limit = null;
        f.container.invalidate(artworkRepositoryProvider);
      }
      await settleImageWidgets(t);
      expect(ofKey('home-rate-limit'), findsNothing);
      expect(f.artworks.requests, hasLength(change == 'account' ? 2 : 1));
    });
  }
  testWidgets(
    'long wait remains disabled without giant or fabricated seconds',
    (t) async {
      await mount(
        t,
        failure: const AppFailure(
          AppFailureKind.rateLimited,
          retryAfter: unboundedRetryAfter,
        ),
      );
      expect(find.text('等待后重试'), findsOneWidget);
      expect(
        t.widget<FilledButton>(ofKey('home-rate-limit-retry')).onPressed,
        isNull,
      );
      expect(find.textContaining('秒后'), findsNothing);
    },
  );
  testWidgets(
    'large text and dark layout keep all explanation and button reachable',
    (t) async {
      await mount(t, large: true, dark: true);
      await t.ensureVisible(ofKey('home-rate-limit-retry'));
      expect(t.takeException(), isNull);
      expect(t.getRect(ofKey('home-rate-limit-retry')).width, 220);
    },
  );
}

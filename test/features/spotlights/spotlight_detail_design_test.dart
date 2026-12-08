import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/core/pagination/page_result.dart';
import 'package:pixivo/features/artworks/domain/artwork_detail.dart';
import 'package:pixivo/features/content_control/application/content_control_providers.dart';
import 'package:pixivo/features/content_control/domain/content_controls.dart';
import 'package:pixivo/features/spotlights/domain/spotlight.dart';
import 'package:pixivo/features/spotlights/domain/spotlight_link_actions.dart';

import '../../support/spotlight_detail_fakes.dart';
import '../../support/manga_series_fakes.dart' show seriesArtwork;
import '../../support/image_loading.dart';

void main() {
  testWidgets('T3 seeded summary keeps actual metadata and known works only', (
    t,
  ) async {
    final f = await mountSpot(t);
    expect(find.text(spotTitle), findsOneWidget);
    expect(find.text(spotBody), findsOneWidget);
    expect(find.textContaining('24'), findsNothing);
    expect(find.textContaining('阅读约'), findsNothing);
    expect(f.remote.calls, 0);
    expect(f.works.requested.toSet(), {'860001', '860002', '860003'});
  });
  testWidgets('T3 all works preserves article context and returns in place', (
    t,
  ) async {
    final f = await mountSpot(t);
    await spotTap(t, 'spot-works');
    expect(spotKey('spot-bottom'), findsNothing);
    expect(find.text('已提供 4 件作品'), findsOneWidget);
    await spotTap(t, 'spot-work-860004');
    expect(find.text('work:860004'), findsOneWidget);
    f.router.pop();
    await settleImageWidgets(t);
    await t.tap(find.byTooltip('返回'));
    await settleImageWidgets(t);
    expect(spotKey('spot-detail-hero'), findsOneWidget);
  });
  testWidgets(
    'T3 missing optional data does not invent body or related items',
    (t) async {
      final f = await mountSpot(
        t,
        seed: spotArticle(metadata: false, works: false, body: false),
      );
      expect(find.text(spotBody), findsNothing);
      expect(find.textContaining('2026'), findsNothing);
      expect(f.works.requested, isEmpty);
      await spotTap(t, 'spot-works');
      expect(find.textContaining('24'), findsNothing);
      expect(find.text('本期作品清单暂不可用，请在原文中查看。'), findsWidgets);
    },
  );
  testWidgets('T3 direct entry resolves only the first registered list page', (
    t,
  ) async {
    final f = await mountSpot(t, withSeed: false);
    expect(find.text(spotTitle), findsOneWidget);
    expect(f.remote.calls, 1);
    await t.tap(find.byTooltip('返回'));
    await settleImageWidgets(t);
    expect(find.text('synthetic discovery'), findsOneWidget);
  });
  testWidgets(
    'T3 missing row offers canonical official entry without invented metadata',
    (t) async {
      final f = await mountSpot(
        t,
        fixture: SpotFixture(remote: SpotRemote()..articles = []),
        withSeed: false,
      );
      expect(find.text('特辑内容'), findsOneWidget);
      expect(f.remote.calls, 1);
      expect(f.works.requested, isEmpty);
      await spotTap(t, 'spot-browser');
      expect(
        f.links.uris.single.toString(),
        'https://www.pixivision.net/zh/a/$spotId',
      );
    },
  );
  testWidgets('T3 initial error retries source and retains valid route', (
    t,
  ) async {
    final f = await mountSpot(
      t,
      fixture: SpotFixture(remote: SpotRemote()..fail = true),
      withSeed: false,
    );
    expect(find.text('特辑暂时无法加载'), findsOneWidget);
    f.remote.fail = false;
    await spotTap(t, 'spot-reload');
    expect(find.text(spotTitle), findsOneWidget);
    expect(f.remote.calls, 2);
  });
  testWidgets('T3 invalid id cannot invoke an external action', (t) async {
    final f = await mountSpot(t, id: 'invalid', withSeed: false);
    expect(spotKey('spot-browser'), findsNothing);
    expect(f.remote.calls, 0);
    expect(f.links.calls, isEmpty);
    await spotTap(t, 'spot-discover');
    expect(find.text('synthetic discovery'), findsOneWidget);
  });
  testWidgets('T3 mismatched seed URL is discarded before display or links', (
    t,
  ) async {
    final f = await mountSpot(
      t,
      seed: spotArticle(url: 'https://www.pixivision.net/zh/a/1'),
    );
    expect(f.remote.calls, 1);
    await spotTap(t, 'spot-browser');
    expect(f.links.uris.single.path, '/zh/a/$spotId');
  });
  testWidgets('T3 foreign seed is ignored and current article resolves', (
    t,
  ) async {
    final f = await mountSpot(t, seed: spotArticle(id: '920101'));
    expect(f.remote.calls, 1);
    await spotTap(t, 'spot-browser');
    expect(f.links.calls, ['open:$spotId']);
  });
  testWidgets('T3 direct summary timeout cancels and ignores late response', (
    t,
  ) async {
    final remote = SpotRemote()
      ..gate = Completer<PageResult<SpotlightArticle>>();
    await mountSpot(t, fixture: SpotFixture(remote: remote), withSeed: false);
    await t.pump(const Duration(seconds: 21));
    await t.pump();
    expect(find.text('特辑暂时无法加载'), findsOneWidget);
    expect(remote.lastSignal!.isCancelled, true);
    remote.gate!.complete(PageResult(items: [spotArticle()]));
    await settleImageWidgets(t);
    expect(find.text(spotTitle), findsNothing);
  });
  testWidgets(
    'T3 browser success is reported only after adapter confirmation',
    (t) async {
      final links = SpotLinks()..openGate = Completer<bool>();
      await mountSpot(t, fixture: SpotFixture(links: links));
      await t.tap(spotKey('spot-browser'));
      await t.pump();
      expect(find.text('已在浏览器打开，返回后继续浏览'), findsNothing);
      expect(t.widget<FilledButton>(spotKey('spot-browser')).onPressed, isNull);
      links.openGate!.complete(true);
      await settleImageWidgets(t);
      expect(find.text('已在浏览器打开，返回后继续浏览'), findsOneWidget);
    },
  );
  testWidgets('T3 browser failure retains summary and explicit retry', (
    t,
  ) async {
    final f = await mountSpot(
      t,
      fixture: SpotFixture(links: SpotLinks()..opened = false),
    );
    await spotTap(t, 'spot-browser');
    expect(find.text(spotTitle), findsOneWidget);
    expect(find.text('暂时无法打开原文'), findsOneWidget);
    f.links.opened = true;
    await spotTap(t, 'spot-browser-retry');
    expect(f.links.calls.length, 2);
    expect(find.text('已在浏览器打开，返回后继续浏览'), findsOneWidget);
  });
  testWidgets('T3 browser timeout ignores late success and allows recovery', (
    t,
  ) async {
    final links = SpotLinks()..openGate = Completer<bool>();
    await mountSpot(t, fixture: SpotFixture(links: links));
    await t.tap(spotKey('spot-browser'));
    await t.pump();
    await t.pump(const Duration(seconds: 31));
    await t.pump();
    expect(find.text('暂时无法打开原文'), findsOneWidget);
    links.openGate!.complete(true);
    await settleImageWidgets(t);
    expect(find.text('已在浏览器打开，返回后继续浏览'), findsNothing);
  });
  for (final kind in ['account', 'user', 'repository', 'artworks', 'links']) {
    testWidgets('T3 $kind replacement discards late browser feedback', (
      t,
    ) async {
      final links = SpotLinks()..openGate = Completer<bool>();
      final f = await mountSpot(t, fixture: SpotFixture(links: links));
      await t.tap(spotKey('spot-browser'));
      await t.pump();
      f.change(kind);
      await t.pump();
      links.openGate!.complete(true);
      await settleImageWidgets(t);
      expect(find.text('已在浏览器打开，返回后继续浏览'), findsNothing);
    });
  }
  testWidgets('T3 account change discards old route seed metadata', (t) async {
    final f = await mountSpot(t);
    f.remote.articles = [
      SpotlightArticle(id: spotId, title: '新作用域标题', url: spotArticle().url),
    ];
    f.change('account');
    await settleImageWidgets(t);
    expect(find.text(spotTitle), findsNothing);
    expect(find.text('新作用域标题'), findsOneWidget);
  });
  testWidgets(
    'T3 copy uses supplied language URI and reports confirmed completion',
    (t) async {
      final f = await mountSpot(
        t,
        seed: spotArticle(url: 'https://www.pixivision.net/ja/a/$spotId/'),
      );
      await spotTap(t, 'spot-share');
      await spotTap(t, 'spot-share-copy');
      expect(f.links.calls, ['copy:$spotId']);
      expect(f.links.uris.single.path, '/ja/a/$spotId/');
      expect(spotKey('spot-share-feedback'), findsOneWidget);
      expect(find.text('链接已复制'), findsOneWidget);
      expect(
        t.getRect(spotKey('spot-share-feedback')).bottom,
        lessThan(t.getRect(spotKey('spot-share-cancel')).top),
      );
    },
  );
  for (final outcome in SpotlightLinkResult.values.where(
    (v) => [
      SpotlightLinkResult.shared,
      SpotlightLinkResult.dismissed,
      SpotlightLinkResult.unavailable,
    ].contains(v),
  )) {
    testWidgets(
      'T3 system share ${outcome.name} has truthful feedback and valid origin',
      (t) async {
        final f = await mountSpot(
          t,
          fixture: SpotFixture(links: SpotLinks()..outcome = outcome),
        );
        await spotTap(t, 'spot-share');
        await spotTap(t, 'spot-share-system');
        expect(f.links.calls, ['share:$spotId']);
        expect(f.links.origin!.width, greaterThan(0));
        expect(
          spotKey('spot-share-feedback'),
          outcome == SpotlightLinkResult.unavailable
              ? findsOneWidget
              : findsNothing,
        );
      },
    );
  }
  testWidgets('T3 share failure can retry without losing preview', (t) async {
    final f = await mountSpot(
      t,
      fixture: SpotFixture(links: SpotLinks()..fail = true),
    );
    await spotTap(t, 'spot-share');
    await spotTap(t, 'spot-share-copy');
    expect(spotKey('spot-share-feedback'), findsOneWidget);
    expect(
      t.getRect(spotKey('spot-share-feedback')).bottom,
      lessThan(t.getRect(spotKey('spot-share-cancel')).top),
    );
    expect(spotKey('spot-share-preview'), findsOneWidget);
    f.links.fail = false;
    await spotTap(t, 'spot-share-copy');
    expect(f.links.calls.length, 2);
  });
  testWidgets('T3 share browser routes through same trusted target', (t) async {
    final f = await mountSpot(t);
    await spotTap(t, 'spot-share');
    await spotTap(t, 'spot-share-browser');
    expect(f.links.calls, ['open:$spotId']);
    expect(find.text('已在浏览器打开，返回后继续浏览'), findsOneWidget);
  });
  testWidgets(
    'T3 share cancel remains available during native wait and suppresses late output',
    (t) async {
      final links = SpotLinks()..copyGate = Completer<void>();
      await mountSpot(t, fixture: SpotFixture(links: links));
      await spotTap(t, 'spot-share');
      await t.tap(spotKey('spot-share-copy'));
      await t.pump();
      await spotTap(t, 'spot-share-cancel');
      links.copyGate!.complete();
      await settleImageWidgets(t);
      expect(spotKey('spot-share-sheet'), findsNothing);
      expect(spotKey('spot-share-feedback'), findsNothing);
    },
  );
  for (final kind in ['account', 'user', 'repository', 'artworks', 'links']) {
    testWidgets('T3 $kind replacement closes obsolete share sheet', (t) async {
      final f = await mountSpot(t);
      await spotTap(t, 'spot-share');
      f.change(kind);
      await settleImageWidgets(t);
      expect(spotKey('spot-share-sheet'), findsNothing);
      expect(f.links.calls, isEmpty);
    });
  }
  testWidgets('T3 related work failures retry only the selected item', (
    t,
  ) async {
    final works = SpotWorks()..failing.add('860002');
    await mountSpot(t, fixture: SpotFixture(works: works));
    final first = works.requested.where((x) => x == '860001').length;
    works.failing.clear();
    await spotTap(t, 'spot-work-retry-860002');
    expect(spotKey('spot-work-860002'), findsOneWidget);
    expect(works.requested.where((x) => x == '860001').length, first);
  });
  testWidgets('T3 content gate hides related title and prevents navigation', (
    t,
  ) async {
    final f = await mountSpot(t);
    await f.container
        .read(contentControlsProvider.notifier)
        .addRule(
          HiddenContentRule(kind: HiddenContentKind.artwork, value: '860001'),
        );
    await settleImageWidgets(t);
    expect(find.text('第 1 话 · 合成章节'), findsNothing);
    expect(spotKey('spot-work-860001'), findsNothing);
  });
  testWidgets('T3 late hidden related work never displays protected metadata', (
    t,
  ) async {
    final works = SpotWorks()..gate = Completer<ArtworkDetail>();
    final f = await mountSpot(
      t,
      fixture: SpotFixture(works: works),
      seed: SpotlightArticle(
        id: spotId,
        title: spotTitle,
        url: spotArticle().url,
        relatedArtworkIds: ['860001'],
      ),
    );
    f.container.read(contentControlsProvider);
    await t.pump();
    await t.pump();
    await f.container
        .read(contentControlsProvider.notifier)
        .addRule(
          HiddenContentRule(kind: HiddenContentKind.artwork, value: '860001'),
        );
    works.gate!.complete(ArtworkDetail(artwork: seriesArtwork(1)));
    await settleImageWidgets(t);
    expect(spotKey('spot-work-860001'), findsNothing);
  });
  testWidgets('T3 large text keeps browser and share cancellation reachable', (
    t,
  ) async {
    await mountSpot(t, large: true);
    expect(t.takeException(), isNull);
    await spotTap(t, 'spot-share');
    expect(spotKey('spot-share-cancel').hitTestable(), findsOneWidget);
    await spotTap(t, 'spot-share-system');
    expect(t.takeException(), isNull);
    await spotTap(t, 'spot-share-copy');
    expect(spotKey('spot-share-feedback').hitTestable(), findsOneWidget);
    expect(
      t.getRect(spotKey('spot-share-feedback')).bottom,
      lessThan(t.getRect(spotKey('spot-share-cancel')).top),
    );
    await spotTap(t, 'spot-share-cancel');
    await spotTap(t, 'spot-works');
    expect(t.takeException(), isNull);
  });
}

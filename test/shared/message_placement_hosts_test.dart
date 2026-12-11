import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/features/settings/application/app_preferences_provider.dart';
import 'package:pixivo/shared/widgets/app_action_feedback.dart';

import '../support/novel_detail_fakes.dart' as detail;
import '../support/novel_series_fakes.dart' as novel;
import '../support/manga_series_fakes.dart' as manga;
import '../support/spotlight_detail_fakes.dart' as spot;
import '../support/offline_recovery_fakes.dart' as home;
import '../support/novel_comments_fakes.dart' as comments;

Finder k(String name) => find.byKey(ValueKey(name));
void gap(WidgetTester t, String notice, String footer) {
  expect(
    t.getRect(k(footer)).top - t.getRect(k(notice)).bottom,
    closeTo(16, .01),
  );
  expect(t.getRect(k(notice)).left, 16);
  expect(t.getRect(k(notice)).height, greaterThanOrEqualTo(48));
  expect(t.takeException(), isNull);
}

void main() {
  testWidgets('placement novel detail notice stays above actual action bar', (
    t,
  ) async {
    final f = await detail.mountDetail(t);
    f.links.fail = true;
    await detail.detailTap(t, 'novel-share');
    gap(t, 'novel-detail-notice', 'novel-detail-bottom');
    expect(f.links.shares, 1);
    expect(
      (t.widget<Container>(k('novel-detail-notice')).decoration!
              as BoxDecoration)
          .color,
      const Color(0xFF1F2430),
    );
  });
  testWidgets('placement novel series large failure and success retain retry', (
    t,
  ) async {
    final f = await novel.mountSeries(t, large: true);
    f.remote.failWrite = true;
    await novel.nsTap(t, 'ns-watch');
    gap(t, 'ns-notice', 'ns-bottom');
    f.remote.failWrite = false;
    await novel.nsTap(t, 'ns-watch-retry');
    gap(t, 'ns-notice', 'ns-bottom');
    expect(f.remote.writes, 2);
    expect(f.remote.watching, isTrue);
  });
  testWidgets('placement manga series confirmation clears action bar', (
    t,
  ) async {
    final f = await manga.mountSeries(t);
    await manga.seriesTap(t, 'manga-watch-${manga.seriesId}');
    gap(t, 'series-notice', 'series-bottom');
    expect(f.remote.writes, 1);
    expect(f.local.writes, isEmpty);
  });
  testWidgets('placement spotlight failure and manual retry clear action bar', (
    t,
  ) async {
    final f = await spot.mountSpot(
      t,
      fixture: spot.SpotFixture(links: spot.SpotLinks()..opened = false),
    );
    await spot.spotTap(t, 'spot-browser');
    gap(t, 'spot-notice', 'spot-bottom');
    f.links.opened = true;
    await spot.spotTap(t, 'spot-browser-retry');
    gap(t, 'spot-notice', 'spot-bottom');
    expect(f.links.calls.length, 2);
  });
  for (final large in [false, true]) {
    testWidgets(
      'placement home recovery follows full navigation large $large',
      (t) async {
        final f = home.OfflineFixture();
        addTearDown(() => f.dispose(t));
        await f.mount(t, large: large);
        final reads = f.artworks.requests.length;
        await f.connect(t, NetworkAccess.offline);
        await f.connect(t, NetworkAccess.wifi);
        final bottom = t
            .widget<Scaffold>(find.byType(Scaffold))
            .bottomNavigationBar!;
        final rect = t.getRect(k('home-connection-refresh'));
        expect(
          t.getRect(find.byWidget(bottom)).top - rect.bottom,
          closeTo(16, .01),
        );
        expect(f.artworks.requests.length, reads);
        expect(
          t
              .widget<Material>(
                find
                    .ancestor(
                      of: k('home-connection-refresh'),
                      matching: find.byType(Material),
                    )
                    .first,
              )
              .color,
          const Color(0xFF1F2430),
        );
        expect(t.takeException(), isNull);
      },
    );
  }
  testWidgets('placement comment copy uses one shared result above composer', (
    t,
  ) async {
    final f = comments.NovelCommentsFixture();
    addTearDown(() => f.dispose(t));
    await f.mount(t);
    await comments.ncTap(t, 'comment-more-1');
    await comments.ncTap(t, 'comment-menu-copy');
    gap(t, 'action-feedback-body', 'comment-input-bar');
    expect(
      t.widget<AppActionFeedback>(find.byType(AppActionFeedback)).tone,
      AppActionFeedbackTone.success,
    );
    expect(f.actions!.copies.length, 1);
    expect(f.comments.attempts, 0);
  });
  testWidgets(
    'placement visible comment failure follows keyboard and large composer',
    (t) async {
      final f = comments.NovelCommentsFixture();
      addTearDown(() => f.dispose(t));
      f.actions!.fail = true;
      await f.mount(t);
      await comments.ncTap(t, 'comment-more-1');
      await comments.ncTap(t, 'comment-menu-copy');
      gap(t, 'action-feedback-body', 'comment-input-bar');
      await f.mount(t, keyboard: 280, large: true, dark: true);
      gap(t, 'action-feedback-body', 'comment-input-bar');
      expect(t.getRect(k('comment-input-bar')).bottom, 564);
      expect(
        t.widget<AppActionFeedback>(find.byType(AppActionFeedback)).tone,
        AppActionFeedbackTone.failure,
      );
      expect(f.actions!.copies.length, 1);
      expect(f.comments.attempts, 0);
    },
  );
}

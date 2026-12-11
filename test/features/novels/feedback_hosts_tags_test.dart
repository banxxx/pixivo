import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/features/artworks/domain/bookmark_visibility.dart';
import 'package:pixivo/features/novels/application/novel_tag_job.dart';

import '../../support/feedback_hosts_fakes.dart';
import '../../support/image_loading.dart';
import '../../support/novel_favorites_fakes.dart';
import '../../support/novel_tags_fakes.dart';

void main() {
  testWidgets(
    'hosts tags completion floats above footer without resizing list',
    (t) async {
      final f = await mountTags(t);
      final before = t.getRect(nf('nt-tag-合成'));
      await completeTag(t, f);
      final notice = t.getRect(nf('nt-success')),
          footer = t.getRect(nf('nt-footer'));
      expect(notice.left, 16);
      expect(notice.width, 358);
      expect(footer.top - notice.bottom, 16);
      expect(t.getRect(nf('nt-tag-合成')), before);
      expect(find.text('已为 2 篇小说确认“银月”'), findsOneWidget);
      expect(f.remote.writes, 2);
      expect(t.takeException(), isNull);
    },
  );

  testWidgets(
    'hosts tags existing tag confirms count without claiming new writes',
    (t) async {
      final f = await mountTags(t);
      await completeTag(t, f, tag: '合成', count: 1);
      expect(find.text('已为 1 篇小说确认“合成”'), findsOneWidget);
      expect(f.remote.writes, 0);
    },
  );

  testWidgets(
    'hosts tags completion expires and never repeats when manager reopens',
    (t) async {
      final f = await mountTags(t);
      await completeTag(t, f);
      await t.pump(const Duration(seconds: 5));
      await t.pumpAndSettle();
      expect(nf('nt-success'), findsNothing);
      f.router.go('/novels/bookmarks');
      await settleImageWidgets(t);
      f.router.go('/novels/bookmarks/tags');
      await settleImageWidgets(t);
      expect(nf('nt-success'), findsNothing);
      final state = f.container.read(novelTagJobProvider);
      expect(state.complete, true);
      expect(state.added.length, 2);
      await f.container.read(novelTagJobProvider.notifier).retry();
      expect(f.remote.writes, 2);
    },
  );

  testWidgets('hosts tags view preserves private range and encodes exact tag', (
    t,
  ) async {
    final f = TagFixture();
    f.remote.privateRows();
    await mountTags(t, fixture: f, visibility: BookmarkVisibility.private);
    await completeTag(
      t,
      f,
      tag: '银月&/?',
      visibility: BookmarkVisibility.private,
    );
    await favoriteTap(t, 'nt-success-view');
    expect(f.remote.queries.last.visibility, BookmarkVisibility.private);
    expect(f.remote.queries.last.tag, '银月&/?');
    f.router.pop();
    await settleImageWidgets(t);
    expect(nf('nt-success'), findsNothing);
    expect(f.remote.writes, 2);
  });

  testWidgets(
    'hosts tags range change clears feedback and invalidates old view action',
    (t) async {
      final f = await mountTags(t);
      await completeTag(t, f);
      final view = t.widget<TextButton>(nf('nt-success-view')).onPressed!;
      await favoriteTap(t, 'nt-range-private');
      view();
      await settleImageWidgets(t);
      expect(nf('nt-success'), findsNothing);
      expect(
        f.router.routeInformationProvider.value.uri.path,
        '/novels/bookmarks/tags',
      );
      await favoriteTap(t, 'nt-range-public');
      expect(nf('nt-success'), findsNothing);
    },
  );

  testWidgets(
    'hosts tags failed and unknown outcomes never produce success until read-only confirmation',
    (t) async {
      final f = await mountTags(t);
      final remote = f.remote as TagRemote;
      remote.loseResponse = true;
      remote.uncertainIds.add('810001');
      await completeTag(t, f, count: 1);
      expect(nf('nt-success'), findsNothing);
      expect(f.container.read(novelTagJobProvider).uncertain, true);
      expect(remote.writes, 1);
      remote.uncertainIds.clear();
      await f.container.read(novelTagJobProvider.notifier).retry();
      await settleImageWidgets(t);
      expect(nf('nt-success'), findsOneWidget);
      expect(remote.writes, 1);
    },
  );

  testWidgets(
    'hosts tags known partial failure retains results without success notification',
    (t) async {
      final f = await mountTags(t);
      f.remote.failedIds.add('810002');
      await completeTag(t, f);
      expect(nf('nt-success'), findsNothing);
      expect(f.container.read(novelTagJobProvider).added, {'810001'});
      expect(f.container.read(novelTagJobProvider).unresolved, true);
      expect(f.remote.writes, 2);
    },
  );

  testWidgets(
    'hosts tags new job replaces notice and rejects captured previous action',
    (t) async {
      final f = await mountTags(t);
      await completeTag(t, f);
      final view = t.widget<TextButton>(nf('nt-success-view')).onPressed!;
      await completeTag(t, f, tag: '新标签', count: 1);
      view();
      await settleImageWidgets(t);
      expect(find.text('已为 1 篇小说确认“新标签”'), findsOneWidget);
      expect(
        f.router.routeInformationProvider.value.uri.path,
        '/novels/bookmarks/tags',
      );
    },
  );

  for (final kind in ['account', 'user', 'repository']) {
    testWidgets('hosts tags $kind replacement clears notice and stale action', (
      t,
    ) async {
      final f = await mountTags(t);
      await completeTag(t, f);
      final view = t.widget<TextButton>(nf('nt-success-view')).onPressed!;
      f.change(kind);
      await settleImageWidgets(t);
      view();
      await settleImageWidgets(t);
      expect(nf('nt-success'), findsNothing);
      expect(f.container.read(novelTagJobProvider).started, false);
      expect(
        f.router.routeInformationProvider.value.uri.path,
        '/novels/bookmarks/tags',
      );
      expect(t.takeException(), isNull);
    });
  }

  testWidgets(
    'hosts tags large dark completion grows and leaves view action reachable',
    (t) async {
      final f = await mountTags(t, large: true, dark: true);
      await completeTag(t, f, tag: '一个用于验证换行的合成标签名称');
      final notice = t.getRect(nf('nt-success'));
      expect(notice.height, greaterThan(48));
      expect(t.getRect(nf('nt-footer')).top - notice.bottom, 16);
      expect(nf('nt-success-view').hitTestable(), findsOneWidget);
      expect(t.takeException(), isNull);
    },
  );

  testWidgets('hosts tags keyboard moves notice above visible input boundary', (
    t,
  ) async {
    final f = await mountTags(t);
    await completeTag(t, f);
    t.view.viewInsets = const FakeViewPadding(bottom: 280);
    await t.pumpAndSettle();
    expect(t.getRect(nf('nt-success')).bottom, 844 - 280 - 16);
    expect(t.takeException(), isNull);
  });

  testWidgets(
    'hosts tags accessible navigation keeps view available after timeout',
    (t) async {
      t.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(accessibleNavigation: true);
      addTearDown(t.platformDispatcher.clearAccessibilityFeaturesTestValue);
      final f = await mountTags(t);
      await completeTag(t, f);
      await t.pump(const Duration(seconds: 8));
      await t.pump();
      expect(nf('nt-success-view'), findsOneWidget);
      await favoriteTap(t, 'nt-success-view');
      expect(f.remote.queries.last.tag, '银月');
    },
  );
}

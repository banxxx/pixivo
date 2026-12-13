import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/app/router.dart';
import 'package:pixivo/features/artworks/data/demo_artwork_repository.dart';
import 'package:pixivo/features/settings/domain/app_preferences.dart';
import 'package:pixivo/l10n/app_strings.dart';

import 'support/action_feedback_fakes.dart';
import 'support/comments_fakes.dart';
import 'support/detail_fakes.dart';
import 'support/image_loading.dart';
import 'support/mobile_test_app.dart';
import 'support/novel_comments_fakes.dart';
import 'support/viewer_fakes.dart';

Finder _key(String value) => find.byKey(ValueKey(value));

void _screen(WidgetTester t, {required bool narrow}) {
  t.view.devicePixelRatio = 1;
  t.view.physicalSize = narrow ? const Size(320, 640) : const Size(390, 844);
  t.view.padding = const FakeViewPadding(top: 44, bottom: 34);
  t.view.viewPadding = t.view.padding;
  t.platformDispatcher.textScaleFactorTestValue = narrow ? 2 : 1;
  addTearDown(t.view.reset);
  addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
}

Future<void> _checkAction(WidgetTester t, String key) async {
  final action = _key(key);
  await Scrollable.ensureVisible(t.element(action), alignment: .5);
  await settleComments(t);
  expect(action.hitTestable(), findsOneWidget, reason: key);
  expect(t.getSize(action).shortestSide, greaterThanOrEqualTo(48), reason: key);
  final node = t.getSemantics(action);
  expect('${node.label}${node.tooltip}'.trim(), isNotEmpty, reason: key);
  expect(
    node.getSemanticsData().hasAction(ui.SemanticsAction.tap),
    isTrue,
    reason: key,
  );
}

void main() {
  testWidgets(
    'W03 three navigation branches retain their own scroll positions',
    (t) async {
      final container = await mountMobileApp(
        t,
        size: const Size(320, 568),
        scale: 2,
      );
      final router = container.read(appRouterProvider);
      const keys = [
        'home-scroll-recommended',
        'discover-scroll',
        'profile-scroll',
      ];
      const routes = ['/home', '/discover', '/profile'];
      final offsets = <double>[];
      Future<ScrollPosition> select(int index) async {
        final tab = _key('main-navigation-$index');
        await t.tap(tab);
        await settleImageWidgets(t);
        expect(
          router.routerDelegate.currentConfiguration.uri.path,
          routes[index],
        );
        expect(
          t.getSemantics(tab).flagsCollection.isSelected,
          ui.Tristate.isTrue,
        );
        final scroll = find
            .descendant(
              of: find.byKey(PageStorageKey(keys[index])),
              matching: find.byType(Scrollable),
            )
            .first;
        return t.state<ScrollableState>(scroll).position;
      }

      for (var i = 0; i < keys.length; i++) {
        final position = await select(i);
        expect(position.axis, Axis.vertical);
        expect(position.maxScrollExtent, greaterThan(0), reason: routes[i]);
        position.jumpTo((80.0 + 40 * i).clamp(0.0, position.maxScrollExtent));
        await settleImageWidgets(t);
        expect(position.pixels, greaterThan(0));
        offsets.add(position.pixels);
      }
      for (final i in [0, 1, 2]) {
        expect(
          (await select(i)).pixels,
          closeTo(offsets[i], .1),
          reason: routes[i],
        );
      }
      expect(t.takeException(), isNull);
    },
  );

  testWidgets(
    'W03 unknown route has a labeled return to the working home feed',
    (t) async {
      final container = await mountMobileApp(
        t,
        size: const Size(320, 568),
        scale: 2,
      );
      final router = container.read(appRouterProvider);
      router.go('/synthetic-unmapped-route');
      await settleImageWidgets(t);
      expect(find.text(defaultAppStrings.routerTitle), findsOneWidget);
      final back = find.widgetWithText(
        TextButton,
        defaultAppStrings.routerChild,
      );
      expect(back.hitTestable(), findsOneWidget);
      expect(
        t
            .getSemantics(back)
            .getSemanticsData()
            .hasAction(ui.SemanticsAction.tap),
        isTrue,
      );
      await t.tap(back);
      await settleImageWidgets(t);
      expect(router.routerDelegate.currentConfiguration.uri.path, '/home');
      expect(
        find.byKey(const PageStorageKey('home-scroll-recommended')),
        findsOneWidget,
      );
      expect(find.text(defaultAppStrings.routerTitle), findsNothing);
      expect(t.takeException(), isNull);
    },
  );

  testWidgets(
    'W02 H1 missing original keeps the existing page and disables selection',
    (t) async {
      _screen(t, narrow: false);
      final f = ViewerFixture(
        detail: viewerDetail(network: true, noOriginal: true),
      );
      addTearDown(() async {
        await t.pumpWidget(const SizedBox.shrink());
        await f.close(t);
      });
      await f.mount(t);
      expect(find.text('2 / 5'), findsOneWidget);
      expect(
        find.byTooltip(defaultAppStrings.viewerNoOriginal),
        findsOneWidget,
      );
      final node = t.getSemantics(_key('viewer-original'));
      expect(
        node.getSemanticsData().hasAction(ui.SemanticsAction.tap),
        isFalse,
      );
      expect(
        f.images.requests.any((r) => r.$1.path == '/synthetic/1-preview.png'),
        isTrue,
      );
      expect(
        f.images.requests.where((r) => r.$1.path.contains('original')),
        isEmpty,
      );
      expect(
        f.images.prefetches.where((u) => u.path.contains('original')),
        isEmpty,
      );
      expect(t.takeException(), isNull);
    },
  );

  for (final immersive in [false, true]) {
    testWidgets(
      'I1 I2 ratio and continuous scroll to last related card immersive=$immersive',
      (t) async {
        _screen(t, narrow: immersive);
        final f = DetailFixture(related: true);
        addTearDown(() async {
          await t.pumpWidget(const SizedBox.shrink());
          await f.close(t);
        });
        f.preferences.value = AppPreferences(
          appearance: immersive ? AppAppearance.dark : AppAppearance.light,
        );
        await f.mount(t, immersive: immersive);
        final image = t.getRect(detailKey('detail-main-image'));
        expect(image.top, immersive ? 0 : 88);
        expect(image.width, t.view.physicalSize.width);
        expect(image.height, closeTo(image.width * 1376 / 768, .01));
        expect(t.getRect(detailKey('detail-topbar')).top, 44);
        final feed = find.byKey(const PageStorageKey('artwork-100000001'));
        final scrollable = find
            .descendant(of: feed, matching: find.byType(Scrollable))
            .first;
        final position = t.state<ScrollableState>(scrollable).position;
        final work = DemoArtworkRepository.artworks.take(4).last;
        final last = detailKey('artwork-open-${work.id}');
        await t.scrollUntilVisible(
          last,
          290,
          scrollable: scrollable,
          maxScrolls: 22,
        );
        await settleViewer(t);
        position.jumpTo(position.maxScrollExtent);
        await settleViewer(t);
        expect(t.state<ScrollableState>(scrollable).position, same(position));
        expect(last.hitTestable(), findsOneWidget);
        for (final key in [
          'artwork-artist-${work.id}',
          'bookmark-${work.id}',
        ]) {
          final target = detailKey(key);
          expect(target.hitTestable(), findsOneWidget, reason: key);
          expect(
            t.getSize(target).shortestSide,
            greaterThanOrEqualTo(48),
            reason: key,
          );
          expect(
            t.getRect(target).bottom,
            lessThanOrEqualTo(t.view.physicalSize.height - 34),
            reason: key,
          );
        }
        await t.tap(last);
        await settleViewer(t);
        expect(detailKey('detail-main-image'), findsOneWidget);
        expect(
          find.byKey(PageStorageKey('artwork-${work.id}')),
          findsOneWidget,
        );
        await t.binding.handlePopRoute();
        await settleViewer(t);
        expect(last.hitTestable(), findsOneWidget);
        expect(t.takeException(), isNull);
      },
    );
  }

  testWidgets(
    'H1 local retry preserves selected original, page and nearby previews',
    (t) async {
      _screen(t, narrow: false);
      // The fixture resolves all synthetic image identifiers to bundled assets.
      final f = ViewerFixture(network: true);
      addTearDown(() async {
        await t.pumpWidget(const SizedBox.shrink());
        await f.close(t);
      });
      await f.mount(t);
      expect(find.text('2 / 5'), findsOneWidget);
      f.images.broken = true;
      await t.tap(_key('viewer-original'));
      await settleViewer(t);
      final retry = find.widgetWithText(TextButton, '重试图片').hitTestable();
      expect(retry, findsOneWidget);
      f.images.broken = false;
      f.images.evictGate = Completer<void>();
      await t.tap(retry);
      await t.pump();
      await t.tap(retry);
      await t.pump();
      expect(f.images.evictions.single.path, '/synthetic/1-original.png');
      f.images.evictGate!.complete();
      await settleViewer(t);
      expect(retry, findsNothing);
      expect(find.byTooltip('已选择原图'), findsOneWidget);
      expect(find.text('2 / 5'), findsOneWidget);
      expect(
        f.images.prefetches.where((u) => u.path.contains('original')),
        isEmpty,
      );
      expect(t.takeException(), isNull);
    },
  );

  testWidgets(
    'I1 Y3 bookmark semantics distinguish saving, unknown and confirmed',
    (t) async {
      final f = ActionFeedbackFixture();
      await f.mount(t);
      final repo = f.base.repository;
      repo.pendingWrite = Completer<void>();
      repo.commitThenTimeout = true;
      repo.failReadBookmark = true;
      final control = detailKey('bookmark-100000001');
      await t.ensureVisible(control);
      await settleViewer(t);
      expect(t.getSemantics(control).value, '未收藏');
      await t.tap(control);
      await t.pump();
      expect(t.getSemantics(control).value, '正在保存收藏');
      expect(
        t
            .getSemantics(control)
            .getSemanticsData()
            .hasAction(ui.SemanticsAction.tap),
        isFalse,
      );
      repo.pendingWrite!.complete();
      await settleViewer(t);
      final unknown = t.getSemantics(control);
      expect(unknown.value, '收藏状态未知');
      expect(unknown.flagsCollection.isToggled, ui.Tristate.none);
      repo.failReadBookmark = false;
      t.binding.renderViews.single.owner!.semanticsOwner!.performAction(
        unknown.id,
        ui.SemanticsAction.tap,
      );
      await settleViewer(t);
      expect(t.getSemantics(control).value, '已收藏');
      expect(
        t.getSemantics(control).flagsCollection.isToggled,
        ui.Tristate.isTrue,
      );
      expect(repo.writes, 1);
    },
  );

  for (final novel in [false, true]) {
    testWidgets(
      'H4 X1 comment actions expose labeled 48px targets novel=$novel',
      (t) async {
        _screen(t, narrow: true);
        if (novel) {
          final f = NovelCommentsFixture();
          addTearDown(() => f.dispose(t));
          await f.mount(t, large: true, dark: true);
        } else {
          final f = CommentsFixture();
          addTearDown(f.close);
          await f.mount(t, dark: true);
        }
        for (final key in [
          'comment-more-1',
          'comment-replies-1',
          'comment-reply-1',
        ]) {
          await _checkAction(t, key);
        }
        await t.tap(_key('comment-reply-1'));
        await settleComments(t);
        await _checkAction(t, 'comment-reply-target');
        await t.tap(_key('comment-reply-target'));
        await settleComments(t);
        expect(_key('comment-reply-target'), findsNothing);
        expect(t.takeException(), isNull);
      },
    );
  }

  for (final reply in [false, true]) {
    testWidgets(
      'H6 H8 H9 filled input keeps label, draft and keyboard clearance reply=$reply',
      (t) async {
        _screen(t, narrow: true);
        final f = CommentsFixture();
        addTearDown(f.close);
        await f.mount(t, dark: true);
        final open = _key(reply ? 'comment-reply-1' : 'comment-open-composer');
        await t.ensureVisible(open);
        await settleComments(t);
        await t.tap(open);
        await settleComments(t);
        t.view.viewInsets = const FakeViewPadding(bottom: 244);
        t.view.padding = const FakeViewPadding(top: 44);
        final input = _key('comment-input');
        final label = reply ? '写下你的回复…' : '写下你的评论…';
        expect(t.getSemantics(input).label, label);
        const draft = '雨夜 · 雨の夜 · Rain at night';
        await t.enterText(input, draft);
        await settleComments(t);
        await t.ensureVisible(input);
        await settleComments(t);
        expect(t.getSemantics(input).label, label);
        expect(t.getSemantics(input).value, draft);
        expect(t.widget<TextField>(input).focusNode!.hasFocus, isTrue);
        await _checkAction(t, 'comment-submit');
        expect(
          t.getRect(_key('comment-submit')).bottom,
          lessThanOrEqualTo(396),
        );
        expect(t.widget<TextField>(input).controller!.text, draft);
        await t.tap(_key('comment-submit'));
        await settleComments(t);
        expect(
          f.repository.lastWriteQuery,
          reply ? firstReplyQuery : commentsQuery,
        );
        expect(f.repository.writes, 1);
        expect(t.takeException(), isNull);
      },
    );
  }

  test(
    'Chinese calendar and mixed-language download labels keep their values',
    () {
      final l = defaultAppStrings;
      expect(l.novelRankDateHeading(2024, 2, 29), '2024年2月29日');
      expect(l.novelRankMonthHeading(2026, 12), '2026年12月');
      expect(l.novelRankWeekdays.split(' '), [
        '一',
        '二',
        '三',
        '四',
        '五',
        '六',
        '日',
      ]);
      expect(
        l.downloadFailureHeading('雨夜・雨の夜・Rain', 12),
        '雨夜・雨の夜・Rain · 12 张失败页面',
      );
    },
  );
}

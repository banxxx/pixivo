import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/features/artworks/data/demo_artwork_repository.dart';
import 'package:pixivo/features/artworks/domain/bookmark_visibility.dart';
import 'package:pixivo/features/artworks/presentation/widgets/bookmark_edit_sheet.dart';
import 'package:pixivo/features/artworks/presentation/widgets/artwork_share_sheet.dart';
import 'package:pixivo/features/downloads/presentation/download_options_sheet.dart';
import 'package:pixivo/features/settings/domain/app_preferences.dart';

import 'support/closeout_preview.dart';
import 'support/comments_fakes.dart';
import 'support/detail_fakes.dart';
import 'support/novel_comments_fakes.dart';
import 'support/viewer_fakes.dart';

Finder _key(String value) => find.byKey(ValueKey(value));

void _measure(WidgetTester t, String screen, List<String> keys) {
  for (final key in keys) {
    final rect = t.getRect(_key(key));
    debugPrint(
      'geometry $screen $key ${rect.left} ${rect.top} ${rect.width} ${rect.height}',
    );
  }
}

void main() {
  testWidgets('I3 I4 N1 N2 standard actions and range', (t) async {
    await prepareCloseoutView(t, narrow: false);
    final f = DetailFixture(), screen = GlobalKey();
    addTearDown(() async {
      await t.pumpWidget(const SizedBox.shrink());
      await f.close(t);
    });
    await f.mount(t, captureKey: screen);
    final origin = t.element(detailKey('detail-main-image'));
    Future<void> record(String name, List<String> keys) async {
      await settleViewer(t);
      _measure(t, name, keys);
      await closeoutShot(t, screen, 's21-ui-regression-aligned-$name');
    }

    unawaited(
      showBookmarkEditor(
        origin,
        artwork: f.work.artwork,
        editing: false,
        initialVisibility: BookmarkVisibility.public,
      ),
    );
    await record('I3', [
      'bookmark-editor-sheet',
      'artwork-action-preview',
      'bookmark-tag-input',
      'bookmark-save',
    ]);
    await detailTap(t, 'bookmark-cancel');
    expect(f.repository.writes, 0);
    unawaited(showArtworkShareSheet(origin, f.work));
    await record('I4', [
      'artwork-share-sheet',
      'artwork-share-system',
      'artwork-share-cancel',
    ]);
    await detailTap(t, 'artwork-share-cancel');
    expect(f.media.shares, isEmpty);
    final result = showDownloadOptions(origin, detail: f.work);
    await record('N1', [
      'download-options-sheet',
      'download-options-preview',
      'download-confirm',
    ]);
    await t.tap(find.widgetWithText(ChoiceChip, '自定义'));
    await record('N2', [
      'download-options-sheet',
      'download-options-range',
      'download-from-page',
      'download-to-page',
      'download-confirm',
    ]);
    await detailTap(t, 'download-options-close');
    expect(await result, isNull);
  });
  for (final large in [false, true]) {
    final mode = large ? 'dark-large' : 'standard';
    testWidgets('H4 and H8 comment actions and keyboard reply $mode', (
      t,
    ) async {
      await prepareCloseoutView(t, narrow: large);
      final f = CommentsFixture(visual: true), screen = GlobalKey();
      addTearDown(f.close);
      await f.mount(t, dark: large, captureKey: screen);
      final reply = _key('comment-reply-1');
      if (large) await t.ensureVisible(reply);
      await settleComments(t);
      expect(reply.hitTestable(), findsOneWidget);
      if (!large) {
        _measure(t, 'H4', [
          'comments-topbar',
          'comment-work',
          'comment-filters',
          'comment-input-bar',
        ]);
      }
      await closeoutShot(t, screen, 's21-ui-regression-aligned-$mode-comments');
      await t.tap(reply);
      await settleComments(t);
      if (!large) {
        _measure(t, 'H8', [
          'comment-composer-sheet',
          'comment-input-box',
          'comment-reply-target',
        ]);
        expect(_key('comment-stamps'), findsNothing);
        await closeoutShot(t, screen, 's21-ui-regression-aligned-H8');
      }
      t.view.viewInsets = const FakeViewPadding(bottom: 244);
      t.view.padding = const FakeViewPadding(top: 44);
      final input = _key('comment-input');
      await t.enterText(input, '雨夜 · 雨の夜 · Rain at night');
      await settleComments(t);
      await t.ensureVisible(input);
      await settleComments(t);
      expect(t.getSemantics(input).label, '写下你的回复…');
      final submit = _key('comment-submit');
      if (large) {
        expect(input.hitTestable(), findsOneWidget);
        await closeoutShot(t, screen, 's21-ui-regression-dark-large-draft');
        await t.ensureVisible(submit);
        await settleComments(t);
      }
      expect(submit.hitTestable(), findsOneWidget);
      expect(
        t.getRect(submit).bottom,
        lessThanOrEqualTo(t.view.physicalSize.height - 244),
      );
      if (!large) {
        _measure(t, 'H9', [
          'comment-composer-sheet',
          'comment-input-box',
          'comment-submit',
        ]);
      }
      await closeoutShot(t, screen, 's21-ui-regression-aligned-$mode-reply');
      expect(f.repository.writes, 0);
    });

    testWidgets('I1 I2 top bar and last related card $mode', (t) async {
      await prepareCloseoutView(t, narrow: large);
      final f = DetailFixture(related: true), screen = GlobalKey();
      addTearDown(() async {
        await t.pumpWidget(const SizedBox.shrink());
        await f.close(t);
      });
      f.preferences.value = AppPreferences(
        appearance: large ? AppAppearance.dark : AppAppearance.light,
      );
      await f.mount(t, immersive: large, captureKey: screen);
      final image = t.getRect(_key('detail-main-image'));
      expect(image.top, large ? 0 : 88);
      expect(image.height, closeTo(image.width * 1376 / 768, .01));
      _measure(t, mode, ['detail-topbar', 'detail-main-image', 'detail-back']);
      await closeoutShot(t, screen, 's21-ui-regression-aligned-$mode-top');
      final feed = find.byKey(const PageStorageKey('artwork-100000001'));
      final scrollable = find
          .descendant(of: feed, matching: find.byType(Scrollable))
          .first;
      final position = t.state<ScrollableState>(scrollable).position;
      if (!large) {
        position.jumpTo(image.height - 100);
        await settleViewer(t);
        _measure(t, 'I1', [
          'detail-information',
          'detail-title',
          'detail-author-row',
          'detail-date',
          'detail-publication-actions',
          'detail-statistics',
        ]);
        expect(t.getSize(_key('detail-publication-actions')).height, 48);
        for (final key in [
          'share-artwork-100000001',
          'artwork-read-100000001',
          'detail-bookmark-behavior',
          'artwork-content-menu',
        ]) {
          expect(_key(key).hitTestable(), findsOneWidget, reason: key);
          expect(
            t.getSize(_key(key)).shortestSide,
            greaterThanOrEqualTo(48),
            reason: key,
          );
        }
        await closeoutShot(t, screen, 's21-ui-regression-aligned-info');
      }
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
      expect(last.hitTestable(), findsOneWidget);
      await closeoutShot(t, screen, 's21-ui-regression-aligned-$mode-end');
    });
  }

  testWidgets('X1 dark large novel comment actions', (t) async {
    await prepareCloseoutView(t, narrow: true);
    final f = NovelCommentsFixture(), screen = GlobalKey();
    addTearDown(() => f.dispose(t));
    await f.mount(t, dark: true, large: true, captureKey: screen);
    final reply = _key('comment-reply-1');
    await t.ensureVisible(reply);
    await settleComments(t);
    expect(reply.hitTestable(), findsOneWidget);
    await closeoutShot(t, screen, 's21-ui-regression-novel-comments');
  });
}

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/app/router.dart';
import 'package:pixivo/features/artworks/domain/bookmark_visibility.dart';
import 'package:pixivo/features/artworks/presentation/widgets/bookmark_edit_sheet.dart';
import 'package:pixivo/features/settings/domain/app_preferences.dart';

import '../../../support/closeout_preview.dart';
import '../../../support/detail_fakes.dart';
import '../../../support/viewer_fakes.dart';

void main() {
  for (final narrow in [false, true]) {
    final label = narrow ? 'dark-large' : 'standard';
    testWidgets('I3 and I6 representative $label', (t) async {
      await prepareCloseoutView(t, narrow: narrow);
      final f = DetailFixture();
      f.preferences.value = AppPreferences(
        appearance: narrow ? AppAppearance.dark : AppAppearance.light,
      );
      final screen = GlobalKey();
      addTearDown(() async {
        await t.pumpWidget(const SizedBox.shrink());
        await f.close(t);
      });
      final geometry = <String, List<double>>{};
      void measure(String key) {
        final r = t.getRect(detailKey(key));
        geometry[key] = [r.left, r.top, r.width, r.height];
      }

      final prefix = 'bookmark-flow-isolation-$label';
      Future<void> shot(String name) =>
          closeoutShot(t, screen, '$prefix-$name');
      await f.mount(t, captureKey: screen);
      unawaited(
        showBookmarkEditor(
          t.element(detailKey('detail-main-image')),
          artwork: f.work.artwork,
          editing: false,
          initialVisibility: BookmarkVisibility.public,
        ),
      );
      await settleViewer(t);
      measure('bookmark-editor-sheet');
      await shot('editor');
      if (narrow) {
        t.view.viewInsets = const FakeViewPadding(bottom: 240);
        await t.enterText(detailKey('bookmark-tag-input'), '合成标签');
        await settleViewer(t);
        await t.ensureVisible(detailKey('bookmark-cancel'));
        await settleViewer(t);
        expect(
          t.getRect(detailKey('bookmark-save')).bottom,
          lessThanOrEqualTo(t.getRect(detailKey('bookmark-cancel')).top),
        );
        expect(
          t.getRect(detailKey('bookmark-cancel')).bottom,
          lessThanOrEqualTo(400),
        );
        await shot('keyboard');
      }
      for (final key in ['bookmark-save', 'bookmark-cancel']) {
        expect(detailKey(key).hitTestable(), findsOneWidget);
        measure(key);
      }
      await t.tap(detailKey('bookmark-cancel'));
      t.view.resetViewInsets();
      await settleViewer(t);
      f.container.read(appRouterProvider).go('/settings/bookmark-behavior');
      await settleViewer(t);
      measure('bookmark-behavior-intro');
      await shot('behavior');
      f.preferences.fails = true;
      await detailTap(t, 'bookmark-behavior-private');
      final notice = detailKey('bookmark-behavior-save-error');
      await t.scrollUntilVisible(
        notice,
        225,
        scrollable: find.byType(Scrollable).first,
      );
      await t.ensureVisible(notice);
      await settleViewer(t);
      measure('bookmark-behavior-save-error');
      expect(find.text('重试').hitTestable(), findsOneWidget);
      await shot('retry');
      f.preferences.fails = false;
      await t.tap(find.text('重试'));
      await settleViewer(t);
      expect(notice, findsNothing);
      expect(t.takeException(), isNull);
      await t.runAsync(
        () =>
            File('../artifacts/ui-implementation/$prefix-geometry.json')
                .writeAsString(jsonEncode(geometry)),
      );
    });
  }
}

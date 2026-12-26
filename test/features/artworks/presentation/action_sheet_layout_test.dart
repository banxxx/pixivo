import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/features/artworks/domain/bookmark_visibility.dart';
import 'package:pixivo/features/artworks/presentation/widgets/bookmark_edit_sheet.dart';
import 'package:pixivo/shared/widgets/app_chip_label.dart';

import '../../../support/detail_fakes.dart';
import '../../../support/download_options_fakes.dart';
import '../../../support/image_loading.dart';
import '../../../support/viewer_fakes.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    for (final font in ['Noto Sans SC', 'Noto Sans JP', 'Inter']) {
      final file = font.replaceAll(' ', '');
      await (FontLoader(
        font,
      )..addFont(rootBundle.load('assets/fonts/$file.ttf'))).load();
    }
  });

  void configureView(WidgetTester t) {
    t.view.devicePixelRatio = 1;
    t.view.physicalSize = const Size(390, 844);
    t.view.padding = const FakeViewPadding(top: 44, bottom: 34);
    t.view.viewPadding = const FakeViewPadding(top: 44, bottom: 34);
    addTearDown(t.view.reset);
  }

  Future<DetailFixture> detail(WidgetTester t) async {
    configureView(t);
    final f = DetailFixture();
    addTearDown(() async {
      await t.pumpWidget(const SizedBox.shrink());
      await f.close(t);
    });
    await f.mount(t);
    return f;
  }

  testWidgets('I4 share sheet and its four actions match the canvas', (
    t,
  ) async {
    await detail(t);
    await detailTap(t, 'share-artwork-100000001');
    Rect rect(String name) => t.getRect(detailKey('artwork-$name'));
    expect(rect('share-sheet'), const Rect.fromLTWH(0, 411, 390, 433));
    expect(rect('action-preview'), const Rect.fromLTWH(16, 481, 358, 56));
    for (final (index, action) in ['system', 'copy', 'poster', 'qr'].indexed) {
      expect(
        rect('share-$action'),
        Rect.fromLTWH(16 + 98.0 * index, 549, 64, 66),
      );
    }
    expect(rect('share-browser').center.dy, 674);
    expect(rect('share-report').center.dy, 730);
    expect(t.getSize(find.byIcon(Icons.link_rounded)), const Size.square(19));
    expect(rect('share-browser').height, 48);
    expect(rect('share-cancel'), const Rect.fromLTWH(16, 762, 358, 48));
  });

  testWidgets('I3 bookmark editor preserves visual and tap bounds', (t) async {
    final f = await detail(t);
    unawaited(
      showBookmarkEditor(
        t.element(detailKey('detail-main-image')),
        artwork: f.work.artwork,
        editing: false,
        initialVisibility: BookmarkVisibility.public,
      ),
    );
    await settleViewer(t);
    Rect rect(String name) => t.getRect(detailKey(name));
    expect(
      rect('bookmark-editor-sheet'),
      const Rect.fromLTWH(0, 340, 390, 504),
    );
    expect(
      rect('artwork-action-preview'),
      const Rect.fromLTWH(16, 426, 358, 54),
    );
    expect(rect('bookmark-visibility-public').center.dy, 510);
    expect(rect('bookmark-visibility-public').height, greaterThanOrEqualTo(48));
    expect(rect('bookmark-tag-input').center.dy, 589);
    final recommendation = find.widgetWithText(ActionChip, '原创');
    final label = find.descendant(
      of: recommendation,
      matching: find.byType(AppChipLabel),
    );
    expect(t.getSize(label).height, 22);
    expect(t.getSize(recommendation).height, 48);
    expect(rect('bookmark-save'), const Rect.fromLTWH(118, 762, 256, 48));
    await t.tap(recommendation);
    await settleViewer(t);
    expect(detailKey('bookmark-tag-原创'), findsOneWidget);
    expect(f.repository.writes, 0);
  });

  for (final pages in [5, 1]) {
    testWidgets('download options sheet for $pages pages', (t) async {
      configureView(t);
      await mountDownloadOptionsBatch(t, detail: optionsDetail(count: pages));
      await downloadTap(t, 'options-direct');
      Rect rect(String name) => t.getRect(downloadKey('download-$name'));
      final choice = find.widgetWithText(ChoiceChip, '原图');
      final label = find.descendant(
        of: choice,
        matching: find.byType(AppChipLabel),
      );
      expect(t.getSize(label).height, 24);
      expect(t.getSize(choice).height, 48);
      final normalSheet = rect('options-sheet');
      final preview = rect('options-preview');
      expect(rect('confirm'), const Rect.fromLTWH(118, 762, 256, 48));
      if (pages > 1) {
        await t.tap(find.text('自定义'));
        await settleImageWidgets(t);
        expect(rect('from-page').height, 48);
        expect(rect('to-page').left - rect('from-page').right, 8);
        final input = t.widget<TextField>(downloadKey('download-from-page'));
        final border = input.decoration!.border! as OutlineInputBorder;
        expect(border.borderRadius, BorderRadius.circular(8));
        expect(rect('options-sheet'), const Rect.fromLTWH(0, 223, 390, 621));
        expect(rect('confirm'), const Rect.fromLTWH(118, 762, 256, 48));
      }
      expect(normalSheet, const Rect.fromLTWH(0, 339, 390, 505));
      expect(preview, const Rect.fromLTWH(16, 425, 358, 54));
    });
  }
}

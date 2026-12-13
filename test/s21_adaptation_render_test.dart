import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/features/manga/domain/manga_translation.dart';

import 'support/closeout_preview.dart';
import 'support/comments_fakes.dart' show settleComments;
import 'support/download_confirmation_harness.dart';
import 'support/favorites_fakes.dart';
import 'support/image_loading.dart';
import 'support/manga_reader_fakes.dart';
import 'support/manga_region_panels_fakes.dart';
import 'support/manga_typography_fakes.dart';
import 'support/novel_comments_fakes.dart';

Future<void> _capture(
  WidgetTester t,
  GlobalKey screen,
  String name,
  List<String> keys,
) async {
  final prefix = 's21-adaptation-$name';
  await closeoutShot(t, screen, prefix);
  final geometry = <String, List<double>>{};
  for (final key in keys) {
    final rect = t.getRect(find.byKey(ValueKey(key)));
    geometry[key] = [rect.left, rect.top, rect.width, rect.height];
  }
  await t.runAsync(
    () =>
        File('../artifacts/ui-implementation/$prefix-geometry.json')
            .writeAsString(jsonEncode(geometry)),
  );
}

void main() {
  testWidgets('M8 landscape cleanup scrolled to the footer', (t) async {
    await prepareCloseoutView(t, narrow: true);
    final h = DownloadConfirmationHarness();
    await h.start(t, large: true);
    t.view.physicalSize = const Size(844, 390);
    t.view.padding = const FakeViewPadding(left: 44, right: 44, bottom: 21);
    t.view.viewPadding = t.view.padding;
    await settleImageWidgets(t);
    await h.tap(t, find.text('清理'));
    await h.tap(t, h.key('cleanup-images'));
    await t.ensureVisible(find.text('取消').last);
    await settleImageWidgets(t);
    expect(h.key('cleanup-confirm').hitTestable(), findsOneWidget);
    await _capture(t, h.boundary, 'cleanup', [
      'cleanup-confirm',
      'downloads-cleanup-sheet',
    ]);
  });
  testWidgets('M13 dark large confirmation before any removal', (t) async {
    await prepareCloseoutView(t, narrow: true);
    final f = FavoritesFixture(), screen = GlobalKey();
    addTearDown(() => f.dispose(t));
    await f.mount(
      t,
      size: const Size(320, 640),
      scale: 2,
      dark: true,
      captureKey: screen,
    );
    await favoriteSelectAll(t);
    await favoriteTap(t, 'bookmarks-remove-selected');
    await t.ensureVisible(favoriteKey('favorites-confirm-remove'));
    await _capture(t, screen, 'favorites', ['favorites-confirm-remove']);
    expect(f.repository.removes, isEmpty);
  });
  for (final large in [false, true]) {
    testWidgets('X1 expression tabs and comment entry large=$large', (t) async {
      await prepareCloseoutView(t, narrow: large);
      final f = NovelCommentsFixture(), screen = GlobalKey();
      addTearDown(() => f.dispose(t));
      await f.mount(t, large: large, dark: large, captureKey: screen);
      await ncDraft(t, '雨の夜 · Rain · 雨夜');
      await settleComments(t);
      final label = large ? 'dark-large' : 'standard';
      await _capture(t, screen, '$label-editor', [
        'nc-expression-picker',
        'comment-input-box',
        'comment-submit',
      ]);
      await ncTap(t, 'nc-expression-picker');
      await ncTap(t, 'nc-stamp-tab');
      await ncTap(t, 'nc-stamp-101');
      await t.ensureVisible(nc('nc-return-input'));
      await _capture(t, screen, '$label-stamps', [
        'nc-emoji-tab',
        'nc-stamp-tab',
        'nc-return-input',
      ]);
    });
  }
  testWidgets('S3.35 English outside-bubble comparison on a narrow screen', (
    t,
  ) async {
    await prepareCloseoutView(t, narrow: true);
    final screen = GlobalKey();
    await mountRegionPanel(
      t,
      engine: SyntheticMangaRegionEngine(outside: true),
      target: MangaLanguage.english,
      size: const Size(320, 640),
      scale: 2,
      captureKey: screen,
    );
    await t.drag(mangaKey('manga-text-region-scroll'), const Offset(0, -1000));
    await mangaPump(t);
    await mangaTap(t, 'manga-text-row-r4');
    await _capture(t, screen, 'outside-header', [
      'manga-region-previous',
      'manga-region-next',
    ]);
    await t.ensureVisible(mangaKey('manga-text-return'));
    await mangaPump(t);
    await _capture(t, screen, 'outside-footer', [
      'manga-text-return',
      'manga-region-layout',
    ]);
  });
}

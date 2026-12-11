import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/features/manga/domain/manga_reading.dart';
import 'package:pixivo/shared/widgets/app_switch.dart';

import '../../support/manga_reader_fakes.dart';

VoidCallback choice(WidgetTester t, String key) =>
    t.widget<TextButton>(mangaKey(key)).onPressed!;
VoidCallback submit(WidgetTester t) =>
    t.widget<FilledButton>(mangaKey('manga-jump-submit')).onPressed!;
Future<void> open(WidgetTester t, String key) async {
  await showMangaControls(t);
  await mangaTap(t, key);
}

void main() {
  testWidgets(
    'manga sheets IME submits latest text before rebuild and rejects old value',
    (t) async {
      final f = await mountMangaReader(t);
      await open(t, 'manga-page-jump');
      final ime = t
          .widget<TextField>(mangaKey('manga-page-input'))
          .onSubmitted!;
      await t.enterText(mangaKey('manga-page-input'), '18');
      ime('12');
      expect(mangaKey('manga-page-input'), findsOneWidget);
      await t.testTextInput.receiveAction(TextInputAction.done);
      await mangaPump(t);
      expect(find.text('18 / 28'), findsOneWidget);
      expect(f.local.writes.where((v) => v.pageIndex == 17).length, 1);
    },
  );
  testWidgets(
    'manga sheets settings rotation updates double page availability',
    (t) async {
      final f = await mountMangaReader(t);
      await open(t, 'manga-settings');
      expect(mangaKey('manga-double-page'), findsNothing);
      t.view.physicalSize = const Size(844, 390);
      await mangaPump(t);
      await mangaTap(t, 'manga-double-page');
      expect(f.local.library.preferences.doublePage, isTrue);
      t.view.physicalSize = const Size(390, 844);
      await mangaPump(t);
      expect(mangaKey('manga-double-page'), findsNothing);
      expect(f.local.library.preferences.doublePage, isTrue);
      expect(t.takeException(), isNull);
    },
  );
  testWidgets('manga sheets selected setting avoids redundant writes', (
    t,
  ) async {
    final f = await mountMangaReader(t);
    await open(t, 'manga-settings');
    await mangaTap(t, 'manga-option-MangaReadingMode.rightToLeft');
    await mangaTap(t, 'manga-option-MangaImageFit.screen');
    expect(f.local.preferenceWrites, 0);
  });
  testWidgets('manga sheets old choice cannot overwrite a newer setting', (
    t,
  ) async {
    final f = await mountMangaReader(t);
    await open(t, 'manga-settings');
    final old = choice(t, 'manga-option-MangaReadingMode.leftToRight');
    await mangaTap(t, 'manga-option-MangaReadingMode.continuous');
    old();
    await mangaPump(t);
    expect(f.local.preferenceWrites, 1);
    expect(f.local.library.preferences.mode, MangaReadingMode.continuous);
  });
  testWidgets('manga sheets pending setting serializes repeated callbacks', (
    t,
  ) async {
    final f = await mountMangaReader(t);
    await open(t, 'manga-settings');
    f.local.preferenceGate = Completer<void>();
    final old = choice(t, 'manga-option-MangaReadingMode.leftToRight');
    old();
    old();
    await mangaPump(t);
    expect(f.local.preferenceWrites, 1);
    expect(
      t
          .widget<TextButton>(
            mangaKey('manga-option-MangaReadingMode.continuous'),
          )
          .onPressed,
      isNull,
    );
    expect(t.widget<AppSwitch>(mangaKey('manga-show-page')).onChanged, isNull);
    f.local.preferenceGate!.complete();
    await mangaPump(t);
    old();
    await mangaPump(t);
    expect(f.local.preferenceWrites, 1);
    expect(f.local.library.preferences.mode, MangaReadingMode.leftToRight);
  });
  testWidgets(
    'manga sheets closing allows started save but blocks old callbacks',
    (t) async {
      final f = await mountMangaReader(t);
      await open(t, 'manga-settings');
      final old = choice(t, 'manga-option-MangaImageFit.width');
      f.local.preferenceGate = Completer<void>();
      await mangaTap(t, 'manga-option-MangaReadingMode.leftToRight');
      await mangaTap(t, 'manga-sheet-close');
      f.local.preferenceGate!.complete();
      await mangaPump(t);
      old();
      await mangaPump(t);
      expect(f.local.preferenceWrites, 1);
      expect(f.local.library.preferences.mode, MangaReadingMode.leftToRight);
      expect(f.local.library.preferences.imageFit, MangaImageFit.screen);
      expect(t.takeException(), isNull);
    },
  );
  testWidgets(
    'manga sheets failed setting retries only the new explicit choice',
    (t) async {
      final f = await mountMangaReader(t);
      await open(t, 'manga-settings');
      f.local.failPreferences = true;
      final old = choice(t, 'manga-option-MangaReadingMode.leftToRight');
      old();
      await mangaPump(t);
      expect(mangaKey('manga-settings-failed'), findsOneWidget);
      expect(f.local.library.preferences.mode, MangaReadingMode.rightToLeft);
      f.local.failPreferences = false;
      old();
      await mangaPump(t);
      expect(f.local.preferenceWrites, 1);
      await mangaTap(t, 'manga-option-MangaReadingMode.leftToRight');
      expect(f.local.preferenceWrites, 2);
      expect(mangaKey('manga-settings-failed'), findsNothing);
      expect(f.local.library.preferences.mode, MangaReadingMode.leftToRight);
    },
  );
  testWidgets(
    'manga sheets jump label follows draft and rejects stale submit',
    (t) async {
      final f = await mountMangaReader(t);
      await open(t, 'manga-page-jump');
      final before = f.local.writes.length;
      final old = submit(t);
      await t.enterText(mangaKey('manga-page-input'), '18');
      await t.pump();
      expect(find.text('跳转到第 18 页'), findsOneWidget);
      old();
      await mangaPump(t);
      expect(mangaKey('manga-page-input'), findsOneWidget);
      expect(f.local.writes.length, before);
      await mangaTap(t, 'manga-jump-submit');
      expect(f.local.writes.last.pageIndex, 17);
    },
  );
  testWidgets(
    'manga sheets submit IME and cancel callbacks can pop only once',
    (t) async {
      final f = await mountMangaReader(t);
      await open(t, 'manga-page-jump');
      await t.enterText(mangaKey('manga-page-input'), '18');
      await t.pump();
      final go = submit(t);
      final cancel = choice(t, 'manga-jump-cancel');
      final ime = t
          .widget<TextField>(mangaKey('manga-page-input'))
          .onSubmitted!;
      go();
      go();
      ime('18');
      cancel();
      await mangaPump(t);
      expect(find.text('18 / 28'), findsOneWidget);
      expect(f.local.writes.where((v) => v.pageIndex == 17).length, 1);
      expect(t.takeException(), isNull);
    },
  );
  testWidgets('manga sheets cancelled input cannot later jump', (t) async {
    final f = await mountMangaReader(t);
    await open(t, 'manga-page-jump');
    await t.enterText(mangaKey('manga-page-input'), '18');
    await t.pump();
    final go = submit(t);
    final ime = t.widget<TextField>(mangaKey('manga-page-input')).onSubmitted!;
    final before = f.local.writes.length;
    await mangaTap(t, 'manga-jump-cancel');
    go();
    ime('18');
    await mangaPump(t);
    expect(find.text('12 / 28'), findsOneWidget);
    expect(f.local.writes.length, before);
    expect(t.takeException(), isNull);
  });
  for (final page in [1, 12, 28]) {
    testWidgets('manga sheets exact jump to $page preserves index semantics', (
      t,
    ) async {
      final f = await mountMangaReader(t);
      await open(t, 'manga-page-jump');
      final before = f.local.writes.length;
      await t.enterText(mangaKey('manga-page-input'), '$page');
      await t.pump();
      await mangaTap(t, 'manga-jump-submit');
      expect(f.local.writes.last.pageIndex, page - 1);
      expect(f.local.writes.length, before + (page == 12 ? 0 : 1));
    });
  }
  testWidgets(
    'manga sheets unknown total describes only available page range',
    (t) async {
      final f = await mountMangaReader(
        t,
        detail: mangaReaderDetail(known: false),
      );
      await open(t, 'manga-page-jump');
      expect(find.text('可输入 1–28（已知页码），总页数未知'), findsOneWidget);
      await t.enterText(mangaKey('manga-page-input'), '28');
      await t.pump();
      await mangaTap(t, 'manga-jump-submit');
      expect(f.local.writes.last.pageIndex, 27);
      expect(f.local.writes.last.completed, isFalse);
      expect(f.local.writes.last.pageCount, isNull);
    },
  );
  for (final kind in ['account', 'user', 'remote', 'local', 'chapters']) {
    testWidgets(
      'manga sheets $kind replacement blocks old setting before dismissal',
      (t) async {
        final f = await mountMangaReader(t);
        await open(t, 'manga-settings');
        final local = f.local;
        final old = choice(t, 'manga-option-MangaReadingMode.leftToRight');
        f.change(kind);
        old();
        await mangaPump(t);
        expect(local.preferenceWrites, 0);
        expect(f.local.preferenceWrites, 0);
        expect(mangaKey('manga-show-page'), findsNothing);
        expect(t.takeException(), isNull);
      },
    );
    testWidgets('manga sheets $kind replacement blocks old jump callbacks', (
      t,
    ) async {
      final f = await mountMangaReader(t);
      await open(t, 'manga-page-jump');
      await t.enterText(mangaKey('manga-page-input'), '18');
      await t.pump();
      final old = submit(t);
      final ime = t
          .widget<TextField>(mangaKey('manga-page-input'))
          .onSubmitted!;
      f.change(kind);
      // Check immediately, before the old sheet's deferred removal.
      old();
      ime('18');
      await mangaPump(t);
      expect(mangaKey('manga-page-input'), findsNothing);
      expect(f.local.writes.any((v) => v.pageIndex == 17), isFalse);
      expect(t.takeException(), isNull);
    });
  }
  for (final sheet in ['manga-settings', 'manga-page-jump']) {
    testWidgets('manga sheets covered $sheet rejects saved callbacks', (
      t,
    ) async {
      final f = await mountMangaReader(t);
      await open(t, sheet);
      final old = sheet == 'manga-settings'
          ? choice(t, 'manga-option-MangaReadingMode.leftToRight')
          : submit(t);
      f.router.push('/artworks/cover');
      await mangaPump(t);
      old();
      await mangaPump(t);
      expect(find.text('合成作品详情'), findsOneWidget);
      expect(f.local.preferenceWrites, 0);
      expect(t.takeException(), isNull);
    });
  }
  for (final size in [const Size(320, 568), const Size(844, 390)]) {
    testWidgets('manga sheets keyboard and large text remain usable at $size', (
      t,
    ) async {
      final f = MangaFixture();
      await f.mount(
        t,
        size: size,
        scale: 2,
        keyboard: size.height > 500 ? 260 : 120,
      );
      addTearDown(() => f.dispose(t));
      await open(t, 'manga-page-jump');
      await t.ensureVisible(mangaKey('manga-page-input'));
      await t.enterText(mangaKey('manga-page-input'), '');
      await t.pump();
      await t.ensureVisible(mangaKey('manga-page-validation'));
      expect(mangaKey('manga-page-validation').hitTestable(), findsOneWidget);
      expect(
        t.widget<FilledButton>(mangaKey('manga-jump-submit')).onPressed,
        isNull,
      );
      await t.ensureVisible(mangaKey('manga-page-input'));
      await t.enterText(mangaKey('manga-page-input'), '18');
      await t.pump();
      await mangaTap(t, 'manga-jump-submit');
      expect(f.local.writes.last.pageIndex, 17);
      expect(t.takeException(), isNull);
    });
  }
}

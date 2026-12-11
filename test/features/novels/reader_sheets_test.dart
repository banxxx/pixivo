import 'dart:async';
import 'dart:ui' show Tristate;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/features/novels/application/novel_reading_providers.dart';
import 'package:pixivo/features/novels/domain/novel_reading.dart';
import 'package:pixivo/features/novels/presentation/novel_reader_controls.dart';
import 'package:pixivo/features/novels/presentation/novel_widgets.dart';

import '../../support/image_loading.dart';
import '../../support/novel_reader_fakes.dart';

Future<void> showSetting(WidgetTester t, String name) async {
  await t.scrollUntilVisible(
    readerKey(name),
    80,
    scrollable: find
        .descendant(
          of: readerKey('reader-settings-scroll'),
          matching: find.byType(Scrollable),
        )
        .first,
  );
  await t.pump();
  await Scrollable.ensureVisible(t.element(readerKey(name)), alignment: .5);
  await t.pump();
}

void main() {
  testWidgets(
    'current choices and default reset avoid redundant preference writes',
    (t) async {
      final f = await mountReader(t);
      await readerTap(t, 'reader-settings');
      await readerTap(t, 'reader-font-14');
      await readerTap(t, 'reader-line-1.9');
      await readerTap(t, 'reader-theme-paper');
      await readerTap(t, 'reader-settings-reset');
      expect(f.local.preferenceWrites, 0);
    },
  );
  testWidgets('captured setting choice merges with latest preferences', (
    t,
  ) async {
    final f = await mountReader(t);
    await readerTap(t, 'reader-settings');
    final changeFont = t
        .widget<ReaderChoice>(readerKey('reader-font-18'))
        .onSelected;
    await readerTap(t, 'reader-theme-gray');
    changeFont(true);
    await settleImageWidgets(t);
    expect(f.local.library.preferences.theme, NovelTheme.gray);
    expect(f.local.library.preferences.fontSize, 18);
    final writes = f.local.preferenceWrites;
    changeFont(true);
    await settleImageWidgets(t);
    expect(f.local.preferenceWrites, writes);
  });
  testWidgets(
    'more font size retains full range and selected theme after reopening',
    (t) async {
      final f = await mountReader(t);
      await readerTap(t, 'reader-next');
      final offset = f.local.library.entries.single.offset;
      await readerTap(t, 'reader-settings');
      await readerTap(t, 'reader-theme-sepia');
      await readerTap(t, 'reader-font-more');
      t.widget<Slider>(readerKey('novel-font-size')).onChanged!(32);
      await settleImageWidgets(t);
      await readerTap(t, 'reader-sheet-close');
      await readerTap(t, 'reader-settings');
      expect(f.local.library.preferences.fontSize, 32);
      expect(f.local.library.preferences.theme, NovelTheme.sepia);
      expect(
        find.descendant(
          of: readerKey('reader-font-more'),
          matching: find.text('32'),
        ),
        findsOneWidget,
      );
      expect(f.local.library.entries.single.offset, offset);
      await readerTap(t, 'reader-settings-reset');
      expect(f.local.library.preferences.fontSize, 14);
      expect(f.local.library.preferences.theme, NovelTheme.paper);
      expect(f.local.library.entries.single.offset, offset);
    },
  );
  testWidgets(
    'settings close and barrier retain immediate selection and reading anchor',
    (t) async {
      final f = await mountReader(t);
      await readerTap(t, 'reader-next');
      final offset = f.local.library.entries.single.offset;
      await readerTap(t, 'reader-settings');
      await readerTap(t, 'reader-font-20');
      await t.tapAt(const Offset(5, 200));
      await settleImageWidgets(t);
      await t.pump(const Duration(milliseconds: 500));
      expect(readerKey('reader-settings-sheet'), findsNothing);
      expect(f.local.library.preferences.fontSize, 20);
      expect(f.local.library.entries.single.offset, offset);
    },
  );
  testWidgets(
    'covered settings reject captured change reset retry and close actions',
    (t) async {
      final f = await mountReader(
        t,
        local: ReaderLocal()..preferenceFail = true,
      );
      await readerTap(t, 'reader-settings');
      await readerTap(t, 'reader-font-18');
      final choice = t
          .widget<ReaderChoice>(readerKey('reader-font-20'))
          .onSelected;
      final reset = t
          .widget<FilledButton>(readerKey('reader-settings-reset'))
          .onPressed!;
      await showSetting(t, 'reader-settings-retry');
      final retry = t
          .widget<TextButton>(readerKey('reader-settings-retry'))
          .onPressed!;
      final close = t
          .widget<IconButton>(
            find.descendant(
              of: readerKey('reader-sheet-close'),
              matching: find.byType(IconButton),
            ),
          )
          .onPressed!;
      final writes = f.local.preferenceWrites;
      unawaited(
        Navigator.of(t.element(readerKey('reader-settings-sheet'))).push(
          MaterialPageRoute<void>(
            builder: (_) => const Scaffold(body: Text('合成覆盖页')),
          ),
        ),
      );
      await settleImageWidgets(t);
      choice(true);
      reset();
      retry();
      close();
      await settleImageWidgets(t);
      expect(find.text('合成覆盖页'), findsOneWidget);
      expect(f.local.preferenceWrites, writes);
    },
  );
  for (final change in ['account', 'local']) {
    testWidgets(
      '$change replacement rejects captured setting and directory callbacks',
      (t) async {
        final f = await mountReader(t);
        await readerTap(t, 'reader-settings');
        final choice = t
            .widget<ReaderChoice>(readerKey('reader-font-22'))
            .onSelected;
        final old = f.local;
        f.change(
          account: change == 'account',
          storage: change == 'local' ? ReaderLocal() : null,
        );
        await settleImageWidgets(t);
        choice(true);
        await settleImageWidgets(t);
        expect(old.preferenceWrites, 0);
        await readerTap(t, 'reader-toc');
        final row = t
            .widget<ReaderDirectoryRow>(readerKey('reader-toc-0'))
            .onTap;
        final reverse = t
            .widget<ReaderChoice>(readerKey('reader-directory-reverse'))
            .onSelected;
        f.change(
          account: change == 'account',
          storage: change == 'local' ? ReaderLocal() : null,
        );
        await settleImageWidgets(t);
        row();
        reverse(true);
        await settleImageWidgets(t);
        expect(readerKey('reader-pages'), findsOneWidget);
        expect(t.takeException(), isNull);
      },
    );
  }
  testWidgets('covered directory rejects captured item and current actions', (
    t,
  ) async {
    final f = await mountReader(t);
    await readerTap(t, 'reader-toc');
    final row = t.widget<ReaderDirectoryRow>(readerKey('reader-toc-0')).onTap;
    final current = t
        .widget<FilledButton>(readerKey('reader-directory-current'))
        .onPressed!;
    final offset = f.local.library.entries.single.offset;
    unawaited(
      Navigator.of(t.element(readerKey('reader-directory-sheet'))).push(
        MaterialPageRoute<void>(
          builder: (_) => const Scaffold(body: Text('合成覆盖页')),
        ),
      ),
    );
    await settleImageWidgets(t);
    row();
    current();
    await settleImageWidgets(t);
    expect(find.text('合成覆盖页'), findsOneWidget);
    expect(f.local.library.entries.single.offset, offset);
  });
  testWidgets(
    'selected directory row and choice expose merged selection semantics',
    (t) async {
      final semantics = t.ensureSemantics();
      await mountReader(t);
      await readerTap(t, 'reader-toc');
      final current = t.getSemantics(readerKey('reader-toc-0'));
      expect(current.flagsCollection.isSelected, Tristate.isTrue);
      expect(current.flagsCollection.isButton, true);
      expect(
        t
            .getSemantics(readerKey('reader-directory-forward'))
            .flagsCollection
            .isSelected,
        Tristate.isTrue,
      );
      await readerTap(t, 'reader-sheet-close');
      await readerTap(t, 'reader-settings');
      expect(
        t.getSemantics(readerKey('reader-font-14')).flagsCollection.isSelected,
        Tristate.isTrue,
      );
      semantics.dispose();
    },
  );
  testWidgets('series failure can retry without replacing document anchors', (
    t,
  ) async {
    final remote = ReaderRemote()..seriesFail = true;
    final f = await mountReader(t, remote: remote);
    await readerTap(t, 'reader-next');
    final offset = f.local.library.entries.single.offset;
    await readerTap(t, 'reader-toc');
    await readerTap(t, 'reader-directory-series');
    expect(find.textContaining('已加载 0 篇'), findsOneWidget);
    remote.seriesFail = false;
    t.widget<NovelError>(find.byType(NovelError)).retry();
    await settleImageWidgets(t);
    expect(find.textContaining('已加载 3 篇'), findsOneWidget);
    await readerTap(t, 'reader-directory-document');
    expect(readerKey('reader-toc-0'), findsOneWidget);
    await readerTap(t, 'reader-directory-current');
    expect(f.local.library.entries.single.offset, offset);
  });
  for (final viewport in [
    ('narrow', const Size(320, 640), 180.0),
    ('short', const Size(640, 390), 0.0),
  ]) {
    testWidgets(
      '${viewport.$1} enlarged settings keep more size retry reset and close reachable',
      (t) async {
        final f = await mountReader(
          t,
          local: ReaderLocal()..preferenceFail = true,
          size: viewport.$2,
          scale: 2,
          keyboard: viewport.$3,
        );
        await readerTap(t, 'reader-settings');
        await readerTap(t, 'reader-font-more');
        await showSetting(t, 'novel-font-size');
        t.widget<Slider>(readerKey('novel-font-size')).onChanged!(32);
        await settleImageWidgets(t);
        await showSetting(t, 'reader-settings-retry');
        f.local.preferenceFail = false;
        expect(
          readerKey('reader-settings-retry').hitTestable(),
          findsOneWidget,
        );
        await t.tap(readerKey('reader-settings-retry'));
        await settleImageWidgets(t);
        expect(f.local.library.preferences.fontSize, 32);
        expect(
          f.container.read(novelReadingProvider).preferencesFailure,
          isNull,
        );
        await readerTap(t, 'reader-settings-reset');
        await readerTap(t, 'reader-sheet-close');
        expect(f.local.library.preferences.fontSize, 14);
        expect(t.takeException(), isNull);
      },
    );
    testWidgets(
      '${viewport.$1} enlarged directory keeps sorting and current action reachable',
      (t) async {
        final f = await mountReader(
          t,
          size: viewport.$2,
          scale: 2,
          keyboard: viewport.$3,
        );
        await readerTap(t, 'reader-toc');
        await readerTap(t, 'reader-directory-reverse');
        await readerTap(t, 'reader-directory-series');
        await readerTap(t, 'reader-directory-current');
        expect(f.local.library.entries.single.offset, 0);
        expect(t.takeException(), isNull);
      },
    );
  }
}

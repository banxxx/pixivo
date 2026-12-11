import 'dart:async';

import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/features/novels/application/novel_reading_providers.dart';
import 'package:pixivo/features/novels/data/novel_text_parser.dart';
import 'package:pixivo/features/novels/presentation/novel_reader_controls.dart';

import '../../support/image_loading.dart';
import '../../support/novel_reader_fakes.dart';

VoidCallback closeAction(WidgetTester t) => t
    .widget<IconButton>(
      find.descendant(
        of: readerKey('reader-sheet-close'),
        matching: find.byType(IconButton),
      ),
    )
    .onPressed!;
Future<void> inputVisible(WidgetTester t) async {
  await t.scrollUntilVisible(
    readerKey('reader-progress-input'),
    80,
    scrollable: find
        .descendant(
          of: readerKey('reader-progress-scroll'),
          matching: find.byType(Scrollable),
        )
        .first,
  );
  await t.pump();
}

void main() {
  testWidgets(
    'pointer drag preserves draft until release and jumps to source block',
    (t) async {
      final f = await mountReader(t);
      await readerTap(t, 'reader-progress');
      final bounds = t.getRect(readerKey('reader-progress-slider'));
      final writes = f.local.progressWrites;
      final gesture = await t.startGesture(
        Offset(bounds.left + bounds.width * .2, bounds.center.dy),
      );
      await t.pump();
      await gesture.moveTo(
        Offset(bounds.left + bounds.width * .85, bounds.center.dy),
      );
      await t.pump();
      final value = t.widget<Slider>(readerKey('reader-progress-slider')).value;
      expect(value, greaterThan(.7));
      expect(f.local.progressWrites, writes);
      final doc = f.remote.documentValue!;
      final target =
          doc.blocks[doc.blockAt((value * doc.length).floor())].offset;
      await gesture.up();
      await settleImageWidgets(t);
      expect(readerKey('reader-progress-sheet'), findsNothing);
      expect(f.local.library.entries.single.offset, target);
    },
  );
  for (final dismissal in ['close', 'barrier']) {
    testWidgets(
      'slider draft $dismissal preserves source and initial position subtitle',
      (t) async {
        final f = await mountReader(t);
        await readerTap(t, 'reader-next');
        final offset = f.local.library.entries.single.offset;
        final writes = f.local.progressWrites;
        await readerTap(t, 'reader-progress');
        final subtitle = t
            .widget<Text>(readerKey('reader-sheet-subtitle'))
            .data;
        final initial = t
            .widget<Slider>(readerKey('reader-progress-slider'))
            .value;
        t.widget<Slider>(readerKey('reader-progress-slider')).onChanged!(.42);
        await t.pump();
        expect(find.text('本文进度 · 42%'), findsOneWidget);
        expect(
          t.widget<Text>(readerKey('reader-sheet-subtitle')).data,
          subtitle,
        );
        expect(f.local.progressWrites, writes);
        if (dismissal == 'close') {
          await readerTap(t, 'reader-sheet-close');
        } else {
          await t.tapAt(const Offset(5, 200));
          await settleImageWidgets(t);
        }
        expect(f.local.library.entries.single.offset, offset);
        await readerTap(t, 'reader-progress');
        expect(
          t.widget<Slider>(readerKey('reader-progress-slider')).value,
          initial,
        );
      },
    );
  }
  testWidgets(
    'slider release commits once and repeated old callbacks cannot pop reader',
    (t) async {
      final f = await mountReader(t);
      await readerTap(t, 'reader-progress');
      final slider = t.widget<Slider>(readerKey('reader-progress-slider'));
      final submit = t
          .widget<FilledButton>(readerKey('reader-progress-submit'))
          .onPressed!;
      final close = closeAction(t);
      slider.onChanged!(1);
      slider.onChangeEnd!(1);
      slider.onChangeEnd!(0);
      submit();
      close();
      await settleImageWidgets(t);
      final writes = f.local.progressWrites;
      expect(
        f.local.library.entries.single.offset,
        f.remote.documentValue!.blocks.last.offset,
      );
      slider.onChangeEnd!(0);
      slider.onChanged!(.5);
      submit();
      close();
      await settleImageWidgets(t);
      expect(f.local.progressWrites, writes);
      expect(readerKey('reader-pages'), findsOneWidget);
      expect(t.takeException(), isNull);
    },
  );
  testWidgets(
    'correcting range error and keyboard submit use real document item',
    (t) async {
      final f = await mountReader(t);
      await readerTap(t, 'reader-progress');
      await t.enterText(readerKey('reader-progress-input'), '15');
      await readerTap(t, 'reader-progress-submit');
      expect(readerKey('reader-progress-slider'), findsNothing);
      await t.enterText(readerKey('reader-progress-input'), ' 2 ');
      await t.pump();
      expect(readerKey('reader-progress-slider'), findsOneWidget);
      await t.testTextInput.receiveAction(TextInputAction.go);
      await settleImageWidgets(t);
      final doc = f.remote.documentValue!;
      expect(
        f.local.library.entries.single.offset,
        doc.blocks[novelDirectoryAnchors(doc)[1]].offset,
      );
      expect(readerKey('reader-progress-sheet'), findsNothing);
    },
  );
  testWidgets('error return discards input and slider draft', (t) async {
    final f = await mountReader(t);
    final before = f.local.progressWrites;
    await readerTap(t, 'reader-progress');
    t.widget<Slider>(readerKey('reader-progress-slider')).onChanged!(.8);
    await t.enterText(readerKey('reader-progress-input'), '15');
    await readerTap(t, 'reader-progress-submit');
    await readerTap(t, 'reader-progress-cancel');
    expect(f.local.progressWrites, before);
    expect(f.local.library.entries.single.offset, 0);
    expect(readerKey('reader-pages'), findsOneWidget);
  });
  testWidgets(
    'covered progress rejects slider input submit return and close callbacks',
    (t) async {
      final f = await mountReader(t);
      await readerTap(t, 'reader-progress');
      final slider = t.widget<Slider>(readerKey('reader-progress-slider'));
      await t.enterText(readerKey('reader-progress-input'), '15');
      await readerTap(t, 'reader-progress-submit');
      final submit = t
          .widget<FilledButton>(readerKey('reader-progress-submit'))
          .onPressed!;
      final cancel = t
          .widget<TextButton>(readerKey('reader-progress-cancel'))
          .onPressed!;
      final input = t.widget<TextField>(readerKey('reader-progress-input'));
      final close = closeAction(t);
      final writes = f.local.progressWrites;
      unawaited(
        Navigator.of(t.element(readerKey('reader-progress-sheet'))).push(
          MaterialPageRoute<void>(
            builder: (_) => const Scaffold(body: Text('合成覆盖页')),
          ),
        ),
      );
      await settleImageWidgets(t);
      slider.onChanged!(1);
      slider.onChangeEnd!(1);
      input.onChanged!('2');
      submit();
      cancel();
      close();
      input.onSubmitted!('2');
      await settleImageWidgets(t);
      expect(find.text('合成覆盖页'), findsOneWidget);
      expect(f.local.progressWrites, writes);
      Navigator.of(t.element(find.text('合成覆盖页'))).pop();
      await settleImageWidgets(t);
      expect(find.text('请输入 1–3 范围内的目录序号'), findsOneWidget);
      expect(t.takeException(), isNull);
    },
  );
  for (final change in ['account', 'user', 'remote', 'local']) {
    testWidgets(
      '$change replacement rejects progress callbacks before rebuild and after disposal',
      (t) async {
        final f = await mountReader(t);
        await readerTap(t, 'reader-progress');
        final slider = t.widget<Slider>(readerKey('reader-progress-slider'));
        await t.enterText(readerKey('reader-progress-input'), '15');
        await readerTap(t, 'reader-progress-submit');
        final submit = t
            .widget<FilledButton>(readerKey('reader-progress-submit'))
            .onPressed!;
        final cancel = t
            .widget<TextButton>(readerKey('reader-progress-cancel'))
            .onPressed!;
        final input = t.widget<TextField>(readerKey('reader-progress-input'));
        final close = closeAction(t);
        final old = f.local, writes = f.local.progressWrites;
        f.change(
          account: change == 'account',
          userOnly: change == 'user',
          repository: change == 'remote' ? ReaderRemote() : null,
          storage: change == 'local' ? ReaderLocal() : null,
        );
        void stale() {
          slider.onChanged!(1);
          slider.onChangeEnd!(1);
          input.onChanged!('2');
          input.onSubmitted!('2');
          submit();
          cancel();
          close();
        }

        stale();
        expect(old.progressWrites, writes);
        await settleImageWidgets(t);
        expect(readerKey('reader-progress-sheet'), findsNothing);
        final after = f.local.progressWrites;
        stale();
        await settleImageWidgets(t);
        expect(f.local.progressWrites, after);
        expect(readerKey('reader-pages'), findsOneWidget);
        expect(t.takeException(), isNull);
      },
    );
  }
  testWidgets('empty source disables percentage jump and keeps zero position', (
    t,
  ) async {
    final f = await mountReader(
      t,
      remote: ReaderRemote()
        ..documentValue = NovelTextParser().parse('810001', ''),
    );
    await readerTap(t, 'reader-progress');
    final slider = t.widget<Slider>(readerKey('reader-progress-slider'));
    expect(slider.onChanged, isNull);
    expect(slider.onChangeEnd, isNull);
    expect(find.text('本文进度 · 0%'), findsOneWidget);
    await readerTap(t, 'reader-progress-submit');
    expect(f.local.library.entries.single.offset, 0);
    expect(t.takeException(), isNull);
  });
  testWidgets(
    'range error announces validation and slider names the source percentage',
    (t) async {
      final semantics = t.ensureSemantics();
      await mountReader(t);
      await readerTap(t, 'reader-progress');
      final values = <String>[];
      void collect(SemanticsNode node) {
        values.add(node.value);
        node.visitChildren((child) {
          collect(child);
          return true;
        });
      }

      collect(t.getSemantics(readerKey('reader-progress-slider')));
      expect(values, contains('本文进度 · 0%'));
      await t.enterText(readerKey('reader-progress-input'), '15');
      await readerTap(t, 'reader-progress-submit');
      final error = t.getSemantics(readerKey('reader-progress-validation'));
      expect(error.flagsCollection.isLiveRegion, true);
      expect(error.label, '请输入 1–3 范围内的目录序号');
      semantics.dispose();
    },
  );
  for (final viewport in [
    ('narrow', const Size(320, 640), 180.0),
    ('short', const Size(640, 390), 0.0),
  ]) {
    testWidgets(
      '$viewport enlarged progress keeps input error return and keyboard jump reachable',
      (t) async {
        final f = await mountReader(
          t,
          size: viewport.$2,
          scale: 2,
          keyboard: viewport.$3,
        );
        await readerTap(t, 'reader-progress');
        await inputVisible(t);
        await t.enterText(readerKey('reader-progress-input'), '15');
        await readerTap(t, 'reader-progress-submit');
        await inputVisible(t);
        expect(
          readerKey('reader-progress-cancel').hitTestable(),
          findsOneWidget,
        );
        expect(
          readerKey('reader-progress-submit').hitTestable(),
          findsOneWidget,
        );
        await t.enterText(readerKey('reader-progress-input'), '2');
        await t.testTextInput.receiveAction(TextInputAction.go);
        await settleImageWidgets(t);
        expect(f.local.library.entries.single.offset, greaterThan(0));
        expect(t.takeException(), isNull);
      },
    );
  }
  testWidgets(
    'jump save failure stays distinct from successful preference write',
    (t) async {
      final f = await mountReader(t);
      f.local.progressFail = true;
      await readerTap(t, 'reader-progress');
      await t.enterText(readerKey('reader-progress-input'), '2');
      await readerTap(t, 'reader-progress-submit');
      final position = f.container
          .read(novelReadingProvider)
          .library!
          .entries
          .single
          .offset;
      await readerTap(t, 'reader-settings');
      await readerTap(t, 'reader-font-18');
      await readerTap(t, 'reader-sheet-close');
      expect(
        f.container.read(novelReadingProvider).progressFailures,
        isNotEmpty,
      );
      f.local.progressFail = false;
      await readerTap(t, 'reader-progress-retry');
      expect(f.local.library.entries.single.offset, position);
      expect(f.container.read(novelReadingProvider).progressFailures, isEmpty);
    },
  );
}

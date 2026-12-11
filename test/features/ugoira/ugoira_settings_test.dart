import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/ugoira_fakes.dart';
import '../../support/ugoira_player_fakes.dart';

void main() {
  testWidgets(
    'settings speed rows expose one selection and separate touch targets',
    (t) async {
      await mountPlayer(t);
      await playerTap(t, 'ugoira-speed');
      final semantics = t.ensureSemantics();
      try {
        await t.pump();
        for (final speed in [.5, .75, 1.0, 1.5, 2.0]) {
          final r = t.getRect(playerKey('ugoira-speed-$speed'));
          expect(r.height, 50);
          expect(r.width, 358);
          expect(
            t
                .getSemantics(playerKey('ugoira-speed-choice-$speed'))
                .flagsCollection
                .isSelected,
            speed == 1 ? ui.Tristate.isTrue : ui.Tristate.isFalse,
          );
          expect(
            t
                .getSemantics(playerKey('ugoira-speed-choice-$speed'))
                .getSemanticsData()
                .hasAction(ui.SemanticsAction.tap),
            isTrue,
          );
        }
        expect(
          t.getRect(playerKey('ugoira-speed-0.75')).top -
              t.getRect(playerKey('ugoira-speed-0.5')).bottom,
          10,
        );
        expect(find.text('当前速度'), findsOneWidget);
        expect(t.getSize(playerKey('ugoira-sheet-close')), const Size(48, 48));
        expect(t.getSize(playerKey('sheet-close-visual')), const Size(36, 36));
        expect(
          t.getSize(playerKey('sheet-close-icon')).width,
          closeTo(18, .01),
        );
      } finally {
        semantics.dispose();
      }
    },
  );

  testWidgets(
    'settings every speed applies immediately retains source anchor and reopens selected',
    (t) async {
      final f = await mountPlayer(t);
      await playerTap(t, 'ugoira-next-frame');
      for (final speed in [.5, .75, 1.5, 2.0, 1.0]) {
        await playerTap(t, 'ugoira-speed');
        await playerTap(t, 'ugoira-speed-$speed');
        expect(playerKey('ugoira-speed-sheet'), findsOneWidget);
        expect(
          find.descendant(
            of: playerKey('ugoira-speed-$speed'),
            matching: find.text('当前速度'),
          ),
          findsOneWidget,
        );
        await playerTap(t, 'ugoira-sheet-close');
        expect(t.widget<Slider>(playerKey('ugoira-position')).value, 400);
        expect(t.widget<IconButton>(playerKey('ugoira-play')).tooltip, '播放');
        await playerTap(t, 'ugoira-speed');
        expect(
          find.descendant(
            of: playerKey('ugoira-speed-$speed'),
            matching: find.text('当前速度'),
          ),
          findsOneWidget,
        );
        await playerTap(t, 'ugoira-sheet-close');
      }
      expect(f.state.clip!.metadata.frames.map((f) => f.delayMs), [
        400,
        700,
        1100,
      ]);
      expect(f.processor.exports, 0);
    },
  );

  for (final method in ['back', 'barrier']) {
    testWidgets(
      'settings speed $method dismissal retains the applied selection',
      (t) async {
        await mountPlayer(t);
        await playerTap(t, 'ugoira-speed');
        await playerTap(t, 'ugoira-speed-1.5');
        if (method == 'back') {
          await t.binding.handlePopRoute();
        } else {
          await t.tapAt(const Offset(195, 150));
        }
        await playerPump(t);
        expect(playerKey('ugoira-speed-sheet'), findsNothing);
        expect(t.widget<Text>(playerKey('ugoira-speed-text')).data, '1.5×');
      },
    );
  }

  testWidgets(
    'settings export uses source timing and explains actual encoder constraints',
    (t) async {
      final f = await mountPlayer(
        t,
        remote: PlayerRemote()
          ..metadata = syntheticUgoiraMetadata(delays: List.filled(24, 80)),
      );
      await playerTap(t, 'ugoira-speed');
      await playerTap(t, 'ugoira-speed-2.0');
      await playerTap(t, 'ugoira-sheet-close');
      await playerTap(t, 'ugoira-export');
      expect(
        t.widget<Text>(playerKey('ugoira-export-duration-value')).data,
        '24 帧 · 1.92 秒 · 按原始帧间隔',
      );
      expect(find.text('最长边 1024 px · 保持原比例，不放大'), findsOneWidget);
      expect(find.text('256 色 · 原帧时序，按 10 ms 精度编码'), findsOneWidget);
      expect(find.text('WebP'), findsNothing);
      expect(find.text('MP4'), findsNothing);
      expect(t.getSize(playerKey('ugoira-export-gif')).height, 24);
      expect(t.getSize(playerKey('ugoira-start-export')).height, 48);
      await t.tapAt(const Offset(195, 150));
      await playerPump(t);
      expect(playerKey('ugoira-export-sheet'), findsOneWidget);
      await playerTap(t, 'ugoira-sheet-close');
      expect(f.processor.exports, 0);
      expect(f.files.existing, isEmpty);
    },
  );

  testWidgets(
    'settings export keeps single ten millisecond source duration precise',
    (t) async {
      await mountPlayer(
        t,
        remote: PlayerRemote()
          ..metadata = syntheticUgoiraMetadata(delays: [10]),
      );
      await playerTap(t, 'ugoira-export');
      expect(
        t.widget<Text>(playerKey('ugoira-export-duration-value')).data,
        '1 帧 · 0.01 秒 · 按原始帧间隔',
      );
    },
  );

  testWidgets(
    'settings start admits one encoding and cancel returns to retained player',
    (t) async {
      final processor = PlayerProcessor()..gate = Completer<void>();
      final f = await mountPlayer(t, processor: processor);
      await playerTap(t, 'ugoira-export');
      final button = t.widget<FilledButton>(
        find.descendant(
          of: playerKey('ugoira-start-export'),
          matching: find.byType(FilledButton),
        ),
      );
      button.onPressed!();
      button.onPressed!();
      await playerPump(t);
      expect(processor.exports, 1);
      await playerTap(t, 'ugoira-sheet-close');
      expect(playerKey('ugoira-confirm-cancel'), findsOneWidget);
      await playerTap(t, 'ugoira-confirm-cancel');
      processor.gate!.complete();
      await playerPump(t);
      expect(playerKey('ugoira-export-sheet'), findsNothing);
      expect(f.files.existing, isEmpty);
      expect(f.state.clip, isNotNull);
    },
  );

  for (final sheet in ['speed', 'export']) {
    testWidgets(
      'settings $sheet closes on account replacement before actions can escape',
      (t) async {
        final f = await mountPlayer(t);
        await playerTap(t, 'ugoira-$sheet');
        f.change('account');
        await playerPump(t);
        expect(playerKey('ugoira-$sheet-sheet'), findsNothing);
        expect(f.processor.exports, 0);
        expect(t.takeException(), isNull);
      },
    );
    for (final viewport in [
      ('large', const Size(320, 640), 2.0),
      ('short', const Size(640, 390), 2.0),
    ]) {
      testWidgets(
        'settings $sheet ${viewport.$1} retains readable content and reachable actions',
        (t) async {
          await mountPlayer(t, size: viewport.$2, scale: viewport.$3);
          await playerTap(t, 'ugoira-$sheet');
          if (sheet == 'speed') {
            await playerTap(t, 'ugoira-speed-2.0');
            expect(find.text('当前速度'), findsOneWidget);
          } else {
            await t.ensureVisible(playerKey('ugoira-export-foreground'));
            await playerPump(t);
            expect(
              playerKey('ugoira-start-export').hitTestable(),
              findsOneWidget,
            );
            expect(
              t.getRect(playerKey('ugoira-export-foreground')).bottom,
              lessThanOrEqualTo(
                t.getRect(playerKey('ugoira-sheet-footer')).top,
              ),
            );
          }
          expect(playerKey('ugoira-sheet-close').hitTestable(), findsOneWidget);
          await playerTap(t, 'ugoira-sheet-close');
          expect(t.takeException(), isNull);
        },
      );
    }
  }
}

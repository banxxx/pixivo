import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/shared/widgets/app_glyph.dart';

import '../../support/ugoira_player_fakes.dart';

AppGlyph playerGlyph(WidgetTester t, String key) => t
    .widget<AppGlyphIcon>(
      find.descendant(of: playerKey(key), matching: find.byType(AppGlyphIcon)),
    )
    .glyph;

void main() {
  testWidgets(
    'stage and toolbar switch Jelly play pause without altering playback',
    (t) async {
      await mountPlayer(t);
      expect(playerGlyph(t, 'ugoira-stage-play'), AppGlyph.playFilled);
      expect(playerGlyph(t, 'ugoira-play'), AppGlyph.playFilled);
      expect(
        t
            .widget<AppGlyphIcon>(
              find.descendant(
                of: playerKey('ugoira-play'),
                matching: find.byType(AppGlyphIcon),
              ),
            )
            .size,
        16,
      );
      expect(
        t.getSize(playerKey('ugoira-stage-play')).shortestSide,
        greaterThanOrEqualTo(48),
      );
      await t.tap(playerKey('ugoira-stage-play'));
      await t.pump();
      await t.pump(const Duration(milliseconds: 100));
      expect(playerGlyph(t, 'ugoira-play'), AppGlyph.pauseFilled);
      expect(playerKey('ugoira-stage-play'), findsNothing);
      expect(
        t.widget<Slider>(playerKey('ugoira-position')).value,
        greaterThan(0),
      );
      expect(t.widget<IconButton>(playerKey('ugoira-play')).tooltip, '暂停');
      await t.tap(playerKey('ugoira-play'));
      await t.pump();
      final paused = t.widget<Slider>(playerKey('ugoira-position')).value;
      await t.pump(const Duration(milliseconds: 100));
      expect(t.widget<Slider>(playerKey('ugoira-position')).value, paused);
      expect(playerGlyph(t, 'ugoira-play'), AppGlyph.playFilled);
      expect(t.widget<IconButton>(playerKey('ugoira-play')).tooltip, '播放');
    },
  );
  testWidgets(
    'background pause disables playback action and resume preserves Jelly state',
    (t) async {
      await mountPlayer(t);
      await t.tap(playerKey('ugoira-play'));
      await t.pump();
      t.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      await t.pump();
      expect(playerGlyph(t, 'ugoira-play'), AppGlyph.playFilled);
      expect(t.widget<IconButton>(playerKey('ugoira-play')).onPressed, isNull);
      t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await playerPump(t);
      expect(playerGlyph(t, 'ugoira-play'), AppGlyph.playFilled);
      expect(
        t.widget<IconButton>(playerKey('ugoira-play')).onPressed,
        isNotNull,
      );
      expect(t.takeException(), isNull);
    },
  );
}

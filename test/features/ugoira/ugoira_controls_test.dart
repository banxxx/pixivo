import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/features/ugoira/presentation/ugoira_controls.dart';
import 'package:pixivo/shared/widgets/app_image_action.dart';

import '../../support/ugoira_fakes.dart';
import '../../support/ugoira_player_fakes.dart';

void main() {
  test('control clock truncates tenths without crossing minute boundaries', () {
    for (final item in {
      0: '0:00.0',
      99: '0:00.0',
      100: '0:00.1',
      999: '0:00.9',
      59999: '0:59.9',
      60000: '1:00.0',
      119999: '1:59.9',
      120000: '2:00.0',
    }.entries) {
      expect(ugoiraClock(item.key), item.value);
    }
  });

  test(
    'small clips show every source frame rather than a fixed twenty ticks',
    () {
      for (final count in [1, 3, 20]) {
        expect(
          ugoiraTickFrames(count, count - 1),
          List.generate(count, (i) => i),
        );
      }
    },
  );

  test('sampled ruler retains endpoints and every possible active frame', () {
    for (final count in [24, 500]) {
      for (var current = 0; current < count; current++) {
        final ticks = ugoiraTickFrames(count, current);
        expect(ticks.length, 20);
        expect(ticks.toSet().length, 20);
        expect(ticks.first, 0);
        expect(ticks.last, count - 1);
        expect(ticks, contains(current));
        expect(ticks, orderedEquals([...ticks]..sort()));
      }
    }
  });

  testWidgets('compact visuals keep independent full sized touch targets', (
    t,
  ) async {
    await mountPlayer(t);
    expect(t.getSize(playerKey('ugoira-play-visual')), const Size(34, 34));
    for (final key in [
      'ugoira-play',
      'ugoira-loop',
      'ugoira-speed',
      'ugoira-previous-frame',
      'ugoira-next-frame',
      'ugoira-share-artwork',
      'ugoira-export',
    ]) {
      expect(
        t.getSize(playerKey(key)).shortestSide,
        greaterThanOrEqualTo(48),
        reason: key,
      );
    }
    final play = t.getRect(playerKey('ugoira-play'));
    final seek = t.getRect(playerKey('ugoira-position'));
    final loop = t.getRect(playerKey('ugoira-loop'));
    final speed = t.getRect(playerKey('ugoira-speed'));
    expect(play.right, lessThanOrEqualTo(seek.left));
    expect(seek.right, lessThanOrEqualTo(loop.left));
    expect(loop.right, lessThanOrEqualTo(speed.left));
    expect(
      t.getRect(playerKey('ugoira-frame-index')).left,
      t.getRect(playerKey('ugoira-frame-ticks')).left,
    );
    expect(
      t.getRect(playerKey('ugoira-resolution')).right,
      closeTo(t.getRect(playerKey('ugoira-frame-ticks')).right, .01),
    );
    final share = t.widget<AppImageAction>(playerKey('ugoira-share-artwork'));
    expect(share.label, '分享');
    expect(share.tooltip, '分享作品');
    expect(find.text('导出格式'), findsOneWidget);
    expect(find.text('WebP'), findsNothing);
    expect(find.text('MP4'), findsNothing);
    expect(t.takeException(), isNull);
  });

  testWidgets(
    'continuous seeking updates real frame metadata and ruler without quantizing time',
    (t) async {
      final remote = PlayerRemote()
        ..metadata = syntheticUgoiraMetadata(
          delays: List.generate(24, (i) => i.isEven ? 40 : 120),
        );
      await mountPlayer(t, remote: remote);
      expect(find.text('24 帧'), findsOneWidget);
      final track = t.getRect(playerKey('ugoira-position'));
      await t.tapAt(Offset(track.left + track.width * .73, track.center.dy));
      await playerPump(t);
      final position = t
          .widget<Slider>(playerKey('ugoira-position'))
          .value
          .round();
      expect(position, closeTo((remote.metadata.durationMs - 1) * .73, 2));
      final index = remote.metadata.frameAt(position);
      expect(
        t.widget<UgoiraFrameTicks>(find.byType(UgoiraFrameTicks)).current,
        index,
      );
      expect(
        t.widget<Text>(playerKey('ugoira-frame-index')).data,
        '帧 ${index + 1} / 24 · 延迟 ${remote.metadata.frames[index].delayMs}ms',
      );
      expect(position, isNot(remote.metadata.startOf(index)));
      await playerTap(t, 'ugoira-next-frame');
      expect(
        t.widget<Slider>(playerKey('ugoira-position')).value,
        remote.metadata.startOf(index + 1),
      );
      expect(playerKey('ugoira-paused-hint'), findsOneWidget);
    },
  );

  testWidgets(
    'single frame retains valid timeline with both step endpoints disabled',
    (t) async {
      await mountPlayer(
        t,
        remote: PlayerRemote()
          ..metadata = syntheticUgoiraMetadata(delays: [10]),
      );
      expect(find.text('1 帧'), findsOneWidget);
      expect(t.widget<Slider>(playerKey('ugoira-position')).max, 9);
      for (final key in ['ugoira-previous-frame', 'ugoira-next-frame']) {
        expect(t.widget<IconButton>(playerKey(key)).onPressed, isNull);
      }
      final ruler = t.widget<UgoiraFrameTicks>(find.byType(UgoiraFrameTicks));
      expect(ruler.count, 1);
      expect(ruler.current, 0);
      expect(t.takeException(), isNull);
    },
  );

  testWidgets(
    'background disables every playback mutation and resumes at the same source frame',
    (t) async {
      await mountPlayer(t);
      await playerTap(t, 'ugoira-next-frame');
      t.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      await t.pump();
      for (final key in [
        'ugoira-play',
        'ugoira-loop',
        'ugoira-previous-frame',
        'ugoira-next-frame',
      ]) {
        expect(t.widget<IconButton>(playerKey(key)).onPressed, isNull);
      }
      expect(t.widget<Slider>(playerKey('ugoira-position')).onChanged, isNull);
      expect(t.widget<TextButton>(playerKey('ugoira-speed')).onPressed, isNull);
      t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await playerPump(t);
      expect(t.widget<Slider>(playerKey('ugoira-position')).value, 400);
      expect(
        t.widget<Slider>(playerKey('ugoira-position')).onChanged,
        isNotNull,
      );
      expect(t.takeException(), isNull);
    },
  );

  testWidgets(
    'long duration and enlarged text keep timeline and export reachable',
    (t) async {
      await mountPlayer(
        t,
        size: const Size(320, 640),
        scale: 2,
        remote: PlayerRemote()
          ..metadata = syntheticUgoiraMetadata(delays: List.filled(12, 10000)),
      );
      await t.ensureVisible(playerKey('ugoira-position'));
      final slider = t.getRect(playerKey('ugoira-position'));
      expect(slider.width, greaterThan(250));
      expect(
        slider.top,
        greaterThanOrEqualTo(t.getRect(playerKey('ugoira-play')).bottom),
      );
      await t.tapAt(slider.center);
      await playerPump(t);
      expect(
        t.widget<Slider>(playerKey('ugoira-position')).value,
        closeTo(60000, 2),
      );
      await playerTap(t, 'ugoira-export');
      expect(playerKey('ugoira-start-export'), findsOneWidget);
      expect(t.takeException(), isNull);
    },
  );
}

import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/core/errors/app_failure.dart';
import 'package:pixivo/shared/widgets/app_action_feedback.dart';

import '../../support/feedback_hosts_fakes.dart';
import '../../support/ugoira_player_fakes.dart';

void main() {
  Rect rect(WidgetTester t, String key) => t.getRect(playerKey(key));
  void gap(Rect upper, Rect lower) =>
      expect(lower.top - upper.bottom, closeTo(16, .01));

  testWidgets(
    'hosts player paused notice uses current controls and clears on resume',
    (t) async {
      await feedbackPlayer(t);
      expect(playerKey('ugoira-paused-hint'), findsNothing);
      await playerTap(t, 'ugoira-next-frame');
      gap(rect(t, 'ugoira-paused-hint'), rect(t, 'ugoira-controls-slot'));
      expect(rect(t, 'ugoira-paused-hint').left, 16);
      expect(rect(t, 'ugoira-paused-hint').width, 358);
      expect(rect(t, 'ugoira-paused-icon').width, closeTo(16, .01));
      expect(rect(t, 'ugoira-paused-icon').height, closeTo(16, .01));
      expect(
        t.widget<Text>(playerKey('ugoira-paused-text')).style!.height,
        1.6,
      );
      await playerTap(t, 'ugoira-next-frame');
      gap(rect(t, 'ugoira-paused-hint'), rect(t, 'ugoira-controls-slot'));
      await playerTap(t, 'ugoira-stage-play');
      expect(playerKey('ugoira-paused-hint'), findsNothing);
      expect(t.takeException(), isNull);
    },
  );

  testWidgets(
    'hosts player action floats above playing controls without interrupting playback',
    (t) async {
      await feedbackPlayer(t);
      await playerTap(t, 'ugoira-play');
      await playerNotice(t);
      gap(rect(t, 'action-feedback-body'), rect(t, 'ugoira-controls-slot'));
      expect(t.widget<IconButton>(playerKey('ugoira-play')).tooltip, '暂停');
      expect(t.takeException(), isNull);
    },
  );

  testWidgets(
    'hosts player concurrent action leaves pause notice and controls unobscured',
    (t) async {
      await feedbackPlayer(t);
      await playerTap(t, 'ugoira-next-frame');
      await playerNotice(t);
      gap(rect(t, 'action-feedback-body'), rect(t, 'ugoira-paused-hint'));
      gap(rect(t, 'ugoira-paused-hint'), rect(t, 'ugoira-controls-slot'));
      expect(t.widget<Slider>(playerKey('ugoira-position')).value, 400);
      expect(t.takeException(), isNull);
    },
  );

  for (final viewport in [
    (label: 'large', size: const Size(320, 640), scale: 2.0),
    (label: 'short', size: const Size(640, 390), scale: 1.0),
  ]) {
    testWidgets(
      'hosts player ${viewport.label} viewport scrolls controls and reserves feedback',
      (t) async {
        await feedbackPlayer(t, size: viewport.size, scale: viewport.scale);
        await playerTap(t, 'ugoira-next-frame');
        await playerNotice(t);
        gap(rect(t, 'action-feedback-body'), rect(t, 'ugoira-paused-hint'));
        gap(rect(t, 'ugoira-paused-hint'), rect(t, 'ugoira-controls-slot'));
        expect(
          rect(t, 'action-feedback-body').top,
          greaterThanOrEqualTo(rect(t, 'ugoira-header').bottom),
        );
        await t.ensureVisible(playerKey('ugoira-export'));
        await playerPump(t);
        expect(playerKey('ugoira-export').hitTestable(), findsOneWidget);
        expect(t.takeException(), isNull);
      },
    );
  }

  for (final kind in ['account', 'user', 'artwork', 'manager']) {
    testWidgets('hosts player $kind replacement clears scoped feedback', (
      t,
    ) async {
      final f = await feedbackPlayer(t);
      await playerTap(t, 'ugoira-next-frame');
      await playerNotice(t);
      f.change(kind);
      await playerPump(t);
      expect(find.byType(AppActionFeedback), findsNothing);
      expect(playerKey('ugoira-paused-hint'), findsNothing);
      expect(t.takeException(), isNull);
    });
  }

  testWidgets(
    'hosts player bookmark failure waits and remains above controls',
    (t) async {
      final remote = FeedbackPlayerRepository()
        ..gate = Completer<void>()
        ..failure = const AppFailure(AppFailureKind.permissionDenied);
      await feedbackPlayer(t, repository: remote);
      await t.tap(playerKey('bookmark-900065'));
      await t.pump();
      expect(find.byType(AppActionFeedback), findsNothing);
      await t.tap(playerKey('bookmark-900065'));
      await t.pump();
      expect(remote.writes, 1);
      remote.gate!.complete();
      await playerPump(t);
      expect(
        t.widget<AppActionFeedback>(find.byType(AppActionFeedback)).tone,
        AppActionFeedbackTone.failure,
      );
      gap(rect(t, 'action-feedback-body'), rect(t, 'ugoira-controls-slot'));
      expect(t.takeException(), isNull);
    },
  );

  testWidgets(
    'hosts player late bookmark failure cannot enter replacement scope',
    (t) async {
      final remote = FeedbackPlayerRepository()..gate = Completer<void>();
      final f = await feedbackPlayer(t, repository: remote);
      await t.tap(playerKey('bookmark-900065'));
      await t.pump();
      f.change('account');
      await playerPump(t);
      remote.failure = const AppFailure(AppFailureKind.permissionDenied);
      remote.gate!.complete();
      await playerPump(t);
      expect(find.byType(AppActionFeedback), findsNothing);
      expect(t.takeException(), isNull);
    },
  );

  testWidgets(
    'hosts player copied link returns to scoped feedback above paused controls',
    (t) async {
      final links = FeedbackLinks()..gate = Completer<void>();
      await feedbackPlayer(t, links: links);
      await playerTap(t, 'ugoira-next-frame');
      await playerTap(t, 'ugoira-share-artwork');
      await playerTap(t, 'artwork-share-copy');
      expect(find.byType(AppActionFeedback), findsNothing);
      links.gate!.complete();
      await playerPump(t, count: 12);
      expect(links.copies, 1);
      expect(find.text('已复制作品链接'), findsOneWidget);
      gap(rect(t, 'action-feedback-body'), rect(t, 'ugoira-paused-hint'));
      expect(playerKey('artwork-share-copy'), findsNothing);
      expect(t.takeException(), isNull);
    },
  );
}

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/shared/widgets/app_action_feedback.dart';

import '../support/message_placement_fakes.dart';

void main() {
  Future<MessagePlacementFixture> mount(
    WidgetTester t, {
    double footer = 0,
    double safe = 34,
  }) async {
    final f = MessagePlacementFixture()
      ..footer = footer
      ..safeBottom = safe;
    addTearDown(() => f.dispose(t));
    await f.mount(t);
    await f.show(t);
    return f;
  }

  for (final item in [(0.0, 746.0), (76.0, 704.0), (104.0, 676.0)]) {
    testWidgets('placement reference footer ${item.$1} uses actual boundary', (
      t,
    ) async {
      await mount(t, footer: item.$1);
      expect(t.getRect(placementBody()), Rect.fromLTWH(16, item.$2, 358, 48));
      final material = t.widget<Material>(
        find
            .descendant(
              of: find.byType(SnackBar),
              matching: find.byType(Material),
            )
            .first,
      );
      expect(material.color, const Color(0xFF1F2430));
      expect(
        (material.shape! as RoundedRectangleBorder).borderRadius,
        BorderRadius.circular(12),
      );
    });
  }
  for (final safe in [0.0, 20.0]) {
    testWidgets('placement uses device safe inset $safe without hardcoded 34', (
      t,
    ) async {
      await mount(t, safe: safe);
      expect(t.getRect(placementBody()).bottom, 844 - safe - 16);
    });
  }
  testWidgets(
    'placement follows keyboard and changing input bar while visible',
    (t) async {
      final f = await mount(t, footer: 64);
      f.keyboard = 280;
      f.footer = 88;
      await f.mount(t);
      expect(t.getRect(placementFooter()).bottom, 564);
      expect(t.getRect(placementBody()).bottom, 460);
      f.keyboard = 0;
      f.footer = 64;
      await f.mount(t);
      expect(t.getRect(placementBody()).bottom, 764);
      expect(find.byType(AppActionFeedback), findsOneWidget);
    },
  );
  testWidgets(
    'placement recalculates footer orientation and side safe insets',
    (t) async {
      final f = await mount(t, footer: 104);
      f.footer = 76;
      f.safeLeft = 30;
      f.safeRight = 20;
      await f.mount(t, size: const Size(844, 390));
      expect(t.getRect(placementBody()), const Rect.fromLTWH(46, 250, 762, 48));
      expect(t.takeException(), isNull);
    },
  );
  testWidgets(
    'placement long dark large message grows up and keeps lower edge',
    (t) async {
      final f = await mount(t, footer: 76);
      final bottom = t.getRect(placementBody()).bottom;
      f.dark = true;
      f.scale = 2;
      f.tone = AppActionFeedbackTone.information;
      f.message = '收藏结果待确认，请先核对状态。保留当前内容与输入，稍后从原位置继续。';
      await f.mount(t);
      await f.show(t);
      expect(t.getRect(placementBody()).height, greaterThan(48));
      expect(t.getRect(placementBody()).bottom, bottom);
      expect(
        t.widget<AppActionFeedback>(find.byType(AppActionFeedback)).tone,
        AppActionFeedbackTone.information,
      );
      expect(t.takeException(), isNull);
    },
  );
  testWidgets(
    'placement replaces one message and expires without queued leftovers',
    (t) async {
      final f = await mount(t);
      f.message = '新的结果';
      await f.show(t);
      expect(find.text('已加入追更书架'), findsNothing);
      expect(find.byType(AppActionFeedback), findsOneWidget);
      await t.pump(const Duration(seconds: 5));
      await t.pumpAndSettle();
      expect(find.byType(AppActionFeedback), findsNothing);
    },
  );
  testWidgets(
    'placement visible result follows route footer then returns to safe area',
    (t) async {
      await mount(t);
      final navigator = Navigator.of(t.element(find.byType(Scaffold)));
      navigator.push(
        MaterialPageRoute<void>(
          builder: (_) => const Scaffold(
            body: Text('合成下一页'),
            bottomNavigationBar: SizedBox(height: 76),
          ),
        ),
      );
      await t.pumpAndSettle();
      expect(t.getRect(placementBody()), const Rect.fromLTWH(16, 704, 358, 48));
      navigator.pop();
      await t.pumpAndSettle();
      expect(t.getRect(placementBody()), const Rect.fromLTWH(16, 746, 358, 48));
    },
  );
  testWidgets(
    'placement legacy text snackbar inherits readable standard surface',
    (t) async {
      final f = await mount(t);
      presentAppActionFeedback(
        f.messenger.currentState,
        const SnackBar(content: Text('合成提示')),
      );
      await t.pumpAndSettle();
      final surface = find
          .descendant(
            of: find.byType(SnackBar),
            matching: find.byType(Material),
          )
          .first;
      expect(t.getRect(surface), const Rect.fromLTWH(16, 746, 358, 48));
      expect(t.widget<Material>(surface).color, const Color(0xFF1F2430));
      expect(t.takeException(), isNull);
    },
  );
  testWidgets('placement keeps a tappable action and dispatches it once', (
    t,
  ) async {
    final f = await mount(t, footer: 76);
    var calls = 0;
    await f.show(
      t,
      action: SnackBarAction(label: '撤销', onPressed: () => calls++),
    );
    expect(t.getRect(placementBody()).bottom, 752);
    await t.tap(find.text('撤销'));
    await t.pumpAndSettle();
    expect(calls, 1);
  });
  for (final extended in [false, true]) {
    testWidgets(
      'placement stack extended $extended avoids complete footer once',
      (t) async {
        final f = MessagePlacementFixture()
          ..footer = 104
          ..positioned = true
          ..extendBody = extended;
        addTearDown(() => f.dispose(t));
        await f.mount(t);
        expect(
          t.getRect(placementBody()),
          const Rect.fromLTWH(16, 676, 358, 48),
        );
        f.footer = 130;
        await f.mount(t);
        expect(
          t.getRect(placementBody()).bottom,
          t.getRect(placementFooter()).top - 16,
        );
      },
    );
  }
}

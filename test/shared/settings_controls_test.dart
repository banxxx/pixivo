import 'dart:ui' as ui;

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/app/theme/app_theme.dart';
import 'package:pixivo/features/settings/presentation/settings_row.dart';
import 'package:pixivo/shared/widgets/app_segmented_control.dart';
import 'package:pixivo/shared/widgets/app_switch.dart';

Widget host(
  Widget child, {
  bool reduce = false,
  TextDirection direction = TextDirection.ltr,
  double scale = 1,
}) => MaterialApp(
  theme: AppTheme.light,
  home: Scaffold(
    body: Directionality(
      textDirection: direction,
      child: MediaQuery(
        data: MediaQueryData(
          disableAnimations: reduce,
          textScaler: TextScaler.linear(scale),
        ),
        child: Center(child: child),
      ),
    ),
  ),
);

void main() {
  testWidgets('segmented choices expose one checked action per option', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    try {
      for (final compact in [false, true]) {
        var selected = 1;
        await tester.pumpWidget(
          host(
            SizedBox(
              width: 240,
              child: StatefulBuilder(
                builder: (context, update) => AppSegmentedControl<int>(
                  compact: compact,
                  options: const {1: 'One', 2: 'Two'},
                  value: selected,
                  onChanged: (value) => update(() => selected = value),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        for (final label in ['One', 'Two']) {
          final button = find.widgetWithText(TextButton, label);
          final merge = find
              .ancestor(of: button, matching: find.byType(MergeSemantics))
              .first;
          final data = tester.getSemantics(merge).getSemanticsData();
          expect(data.label, label);
          expect(data.flagsCollection.isButton, isTrue);
          expect(data.flagsCollection.isInMutuallyExclusiveGroup, isTrue);
          expect(
            data.flagsCollection.isChecked,
            label == 'One' ? ui.CheckedState.isTrue : ui.CheckedState.isFalse,
          );
          expect(data.hasAction(ui.SemanticsAction.tap), isTrue);
        }
        await tester.tap(find.text('Two'));
        await tester.pumpAndSettle();
        expect(selected, 2);
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox.shrink());
      }
    } finally {
      semantics.dispose();
    }
  });

  testWidgets(
    'switch has one labeled semantic action, 48px target and keyboard control',
    (tester) async {
      final semantics = tester.ensureSemantics();
      try {
        var value = false, calls = 0;
        await tester.pumpWidget(
          host(
            StatefulBuilder(
              builder: (context, update) => SizedBox(
                width: 300,
                child: SettingsSwitch(
                  title: 'Preload images',
                  value: value,
                  onChanged: (next) => update(() {
                    value = next;
                    calls++;
                  }),
                ),
              ),
            ),
          ),
        );
        final control = find.byType(AppSwitch);
        expect(tester.getSize(control), const Size(48, 48));
        final node = tester.getSemantics(find.byType(SettingsSwitch));
        expect(node.label, 'Preload images');
        expect(node.flagsCollection.isToggled, ui.Tristate.isFalse);
        expect(node.getSemanticsData().hasAction(ui.SemanticsAction.tap), true);
        await tester.tap(find.text('Preload images'));
        await tester.pumpAndSettle();
        expect(value, true);
        expect(calls, 1);
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.sendKeyEvent(LogicalKeyboardKey.space);
        await tester.pumpAndSettle();
        expect(value, false);
        expect(calls, 2);
        await tester.sendKeyEvent(LogicalKeyboardKey.enter);
        await tester.pumpAndSettle();
        expect(value, true);
        expect(calls, 3);
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      } finally {
        semantics.dispose();
      }
    },
  );

  testWidgets('disabled switch ignores taps and exposes disabled state', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    try {
      await tester.pumpWidget(
        host(
          const AppSwitch(
            value: true,
            onChanged: null,
            semanticLabel: 'Saving',
          ),
        ),
      );
      await tester.tap(find.byType(AppSwitch));
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.sendKeyEvent(LogicalKeyboardKey.space);
      await tester.pumpAndSettle();
      final node = tester.getSemantics(find.byType(AppSwitch));
      expect(node.flagsCollection.isEnabled, ui.Tristate.isFalse);
      expect(node.flagsCollection.isToggled, ui.Tristate.isTrue);
      expect(node.getSemanticsData().hasAction(ui.SemanticsAction.tap), false);
    } finally {
      semantics.dispose();
    }
  });

  testWidgets(
    'switch immediately updates in reduced motion and honors RTL swipe',
    (tester) async {
      var value = false;
      await tester.pumpWidget(
        host(
          StatefulBuilder(
            builder: (context, update) => AppSwitch(
              value: value,
              onChanged: (next) => update(() => value = next),
            ),
          ),
          reduce: true,
          direction: TextDirection.rtl,
        ),
      );
      await tester.fling(find.byType(AppSwitch), const Offset(-30, 0), 300);
      await tester.pump();
      expect(value, true);
      expect(tester.hasRunningAnimations, false);
      await tester.tap(find.byType(AppSwitch));
      await tester.pump();
      expect(value, false);
      expect(tester.hasRunningAnimations, false);
    },
  );

  testWidgets(
    'segmented control reflows full labels and keeps exclusive selection at 2x',
    (tester) async {
      final semantics = tester.ensureSemantics();
      try {
        var selected = 0;
        await tester.pumpWidget(
          host(
            SizedBox(
              width: 220,
              child: StatefulBuilder(
                builder: (context, update) => AppSegmentedControl<int>(
                  options: const {
                    0: 'Follow system',
                    1: 'Reduce motion',
                    2: 'Full motion',
                  },
                  value: selected,
                  onChanged: (next) => update(() => selected = next),
                ),
              ),
            ),
            scale: 2,
          ),
        );
        await tester.tap(find.text('Reduce motion'));
        await tester.pumpAndSettle();
        expect(selected, 1);
        expect(tester.takeException(), isNull);
        expect(
          tester.getTopLeft(find.text('Full motion')).dy,
          greaterThan(tester.getBottomLeft(find.text('Reduce motion')).dy),
        );
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      } finally {
        semantics.dispose();
      }
    },
  );
}

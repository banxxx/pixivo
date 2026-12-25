import 'dart:typed_data';

import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/app/theme/app_theme.dart';
import 'package:pixivo/shared/theme/app_press.dart';
import 'package:pixivo/shared/widgets/app_image_action.dart';
import 'package:pixivo/shared/widgets/app_segmented_control.dart';

void main() {
  test('local button colors retain their hover and keyboard focus states', () {
    final style = TextButton.styleFrom(foregroundColor: Colors.blue);
    final overlay = style.withoutPressOverlay().overlayColor!;
    for (final state in [WidgetState.hovered, WidgetState.focused]) {
      expect(overlay.resolve({state}), style.overlayColor!.resolve({state}));
      expect(overlay.resolve({state}), isNot(Colors.transparent));
    }
    expect(overlay.resolve({WidgetState.pressed}), Colors.transparent);
    expect(overlay.resolve({WidgetState.dragged}), Colors.transparent);
  });

  for (final brightness in Brightness.values) {
    testWidgets('holding controls leaves ${brightness.name} pixels unchanged', (
      tester,
    ) async {
      final oldShadows = debugDisableShadows;
      debugDisableShadows = false;
      addTearDown(() => debugDisableShadows = oldShadows);
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(360, 640);
      addTearDown(tester.view.reset);
      var taps = 0;
      var holds = 0;
      final boundary = GlobalKey();
      await tester.pumpWidget(
        RepaintBoundary(
          key: boundary,
          child: MaterialApp(
            theme: AppTheme.build(brightness: brightness),
            home: Scaffold(
              body: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    InkWell(
                      onTap: () => taps++,
                      child: const SizedBox(
                        width: 160,
                        height: 50,
                        child: Center(child: Text('entry')),
                      ),
                    ),
                    IconButton(
                      tooltip: 'test search',
                      icon: const Icon(Icons.search),
                      onPressed: () => taps++,
                    ),
                    FilledButton(
                      onPressed: () => taps++,
                      child: const Text('save'),
                    ),
                    IconButton(
                      icon: const Icon(Icons.more_horiz),
                      color: Colors.blue,
                      highlightColor: Colors.transparent,
                      onPressed: () => taps++,
                    ),
                    OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.blue,
                      ).withoutPressOverlay(),
                      onPressed: () => taps++,
                      child: const Text('outline'),
                    ),
                    Checkbox(value: false, onChanged: (_) => taps++),
                    SegmentedButton<int>(
                      segments: const [
                        ButtonSegment(value: 1, label: Text('first')),
                        ButtonSegment(value: 2, label: Text('second')),
                      ],
                      selected: const {1},
                      onSelectionChanged: (_) => taps++,
                    ),
                    ChoiceChip(
                      label: const Text('chip'),
                      selected: false,
                      onSelected: (_) => taps++,
                    ),
                    AppSegmentedControl(
                      options: const {1: 'left', 2: 'right'},
                      value: 1,
                      onChanged: (_) => taps++,
                    ),
                    ColoredBox(
                      color: Colors.black,
                      child: SizedBox(
                        width: 80,
                        child: AppImageAction(
                          label: 'image',
                          tooltip: 'more actions',
                          icon: const Icon(Icons.image),
                          onPressed: () => taps++,
                          onLongPress: () => holds++,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      Future<Uint8List> pixels() async {
        final repaint =
            boundary.currentContext!.findRenderObject()!
                as RenderRepaintBoundary;
        final bytes = await tester.runAsync(() async {
          final image = await repaint.toImage();
          try {
            return (await image.toByteData())!.buffer.asUint8List();
          } finally {
            image.dispose();
          }
        });
        return bytes!;
      }

      final search = find.byTooltip('test search');
      expect(tester.getSemantics(search).tooltip, 'test search');
      for (final target in [
        find.text('entry'),
        search,
        find.text('save'),
        find.byIcon(Icons.more_horiz),
        find.text('outline'),
        find.byType(Checkbox),
        find.text('second'),
        find.text('chip'),
        find.text('right'),
        find.text('image'),
      ]) {
        final before = await pixels();
        final gesture = await tester.startGesture(tester.getCenter(target));
        await tester.pump(const Duration(milliseconds: 120));
        await tester.pump(const Duration(milliseconds: 200));
        expect(
          listEquals(before, await pixels()),
          isTrue,
          reason: 'press on $target',
        );
        await tester.pump(const Duration(milliseconds: 400));
        await tester.pump(const Duration(milliseconds: 200));
        expect(
          listEquals(before, await pixels()),
          isTrue,
          reason: 'hold on $target',
        );
        await gesture.cancel();
        await tester.pumpAndSettle();
      }
      expect(holds, 1);
      expect(taps, 0);
      await tester.tap(search);
      await tester.pumpAndSettle();
      expect(taps, 1);
    });
  }
}

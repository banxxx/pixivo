import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/features/settings/domain/feedback.dart';

import '../../support/feedback_fakes.dart';
import '../../support/feedback_session_harness.dart';
import '../../support/image_loading.dart';

void main() {
  testWidgets('capture feedback form results and narrow dark large text', (
    tester,
  ) async {
    final oldShadows = debugDisableShadows;
    debugDisableShadows = false;
    addTearDown(() => debugDisableShadows = oldShadows);
    await tester.runAsync(() async {
      for (final font in {
        'Noto Sans SC': 'assets/fonts/NotoSansSC.ttf',
        'Noto Sans JP': 'assets/fonts/NotoSansJP.ttf',
        'Inter': 'assets/fonts/Inter.ttf',
        'MaterialIcons': 'E:/Flutter/flutter_windows_3.50.1-stable/flutter/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
      }.entries) {
        final bytes = await File(font.value).readAsBytes();
        await (FontLoader(
          font.key,
        )..addFont(Future.value(ByteData.sublistView(bytes)))).load();
      }
    });
    final h = FeedbackSessionHarness();
    h.controller.update(FeedbackDraft(description: syntheticFeedback));
    await h.mount(tester);
    await tester.runAsync(
      () => precacheImage(
        const AssetImage('assets/textures/frost-noise.png'),
        h.boundary.currentContext!,
      ),
    );
    final states = <Map<String, Object?>>[];
    Future<void> capture(String name) async {
      await settleImageWidgets(tester);
      expect(tester.takeException(), isNull, reason: name);
      final rectangles = <String, List<double>>{};
      for (final key in [
        'feedback-category',
        'feedback-description-panel',
        'feedback-attachment-panel',
        'feedback-contact-panel',
        'feedback-environment-panel',
        'feedback-error',
        'feedback-submit',
        'feedback-receipt',
        'feedback-done',
      ]) {
        final f = find.byKey(ValueKey(key));
        if (f.evaluate().isEmpty) continue;
        final r = tester.getRect(f);
        rectangles[key] = [r.left, r.top, r.width, r.height];
      }
      if (find.byType(AlertDialog).evaluate().isNotEmpty) {
        final r = tester.getRect(find.byType(AlertDialog));
        rectangles['leave-dialog'] = [r.left, r.top, r.width, r.height];
      }
      states.add({
        'name': name,
        'viewport': [
          tester.view.physicalSize.width,
          tester.view.physicalSize.height,
        ],
        'rectangles': rectangles,
      });
      await tester.runAsync(() async {
        final snapshot =
            await (h.boundary.currentContext!.findRenderObject()!
                    as RenderRepaintBoundary)
                .toImage(pixelRatio: 1);
        try {
          final bytes = await snapshot.toByteData(
            format: ui.ImageByteFormat.png,
          );
          await File(
            '../artifacts/ui-implementation/feedback-session-isolation-$name.png',
          ).writeAsBytes(bytes!.buffer.asUint8List());
        } finally {
          snapshot.dispose();
        }
      });
    }

    await capture('o41-light');
    h.repository.failure = FeedbackFailure.rejected;
    await h.controller.submit();
    await tester.pumpAndSettle();
    await capture('o43-light');
    h.repository.failure = null;
    await h.controller.submit();
    await tester.pumpAndSettle();
    await capture('o42-light');
    h.controller.discard();
    h.fill();
    h.dark.value = true;
    h.viewport(tester, const Size(320, 568), scale: 2);
    h.repository.failure = FeedbackFailure.rejected;
    await h.controller.submit();
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const ValueKey('feedback-submit')));
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey('feedback-submit')).hitTestable(),
      findsOneWidget,
    );
    await capture('o43-dark-large');
    await h.ask(tester);
    await tester.ensureVisible(find.text('放弃并离开'));
    await tester.pumpAndSettle();
    expect(find.text('放弃并离开').hitTestable(), findsOneWidget);
    await capture('discard-dark-large');
    await h.tap(tester, find.text('继续编辑'));
    h.repository.failure = null;
    h.repository.pending = Completer();
    final pending = h.controller.submit();
    h.controller.cancel();
    h.repository.pending!.complete(const FeedbackReceipt('late'));
    await pending;
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const ValueKey('feedback-error')));
    await tester.pumpAndSettle();
    await capture('unknown-dark-large');
    h.controller.discard();
    h.fill();
    h.repository.pending = null;
    await h.controller.submit();
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const ValueKey('feedback-done')));
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey('feedback-done')).hitTestable(),
      findsOneWidget,
    );
    await capture('o42-dark-large');
    await tester.runAsync(
      () => File(
        '../artifacts/ui-implementation/feedback-session-isolation-render-states.json',
      ).writeAsString(const JsonEncoder.withIndent('  ').convert(states)),
    );
  });
}

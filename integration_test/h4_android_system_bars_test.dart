import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:pixivo/features/comments/data/demo_artwork_comments.dart';
import 'package:pixivo/features/comments/domain/comment.dart';

import '../test/support/comments_fakes.dart';
import '../test/support/image_loading.dart';

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  const run = String.fromEnvironment('PIXIVO_H4_CAPTURE_RUN');
  const board = String.fromEnvironment(
    'PIXIVO_COMMENTS_BOARD',
    defaultValue: 'H4',
  );
  final base = 'pixivo-${board.toLowerCase()}';
  final prefix = run.isEmpty ? base : '$base-$run';

  testWidgets('$board light and dark with native Android system bars', (
    tester,
  ) async {
    // The host captures the display with adb, including native system bars.
    // Never replace the Flutter surface or override platform view padding.
    final frames = <String, Object>{};
    for (final dark in [false, true]) {
      final theme = dark ? 'dark' : 'light';
      final fixture = CommentsFixture(
        visual: true,
        interactiveArtwork: true,
        query: const CommentQuery(DemoArtworkComments.workId),
      );
      try {
        await fixture.mount(tester, dark: dark);
        await waitForRenderedImages(tester);
        await settleComments(tester);
        expect(find.text('6,603'), findsOneWidget);
        final images = tester.widgetList<RawImage>(find.byType(RawImage));
        expect(images, isNotEmpty);
        expect(images.every((image) => image.image != null), isTrue);
        expect(tester.takeException(), isNull);
        final view = tester.view;
        final dpr = view.devicePixelRatio;
        final info = {
          'width': view.physicalSize.width / dpr,
          'height': view.physicalSize.height / dpr,
          'dpr': dpr,
          'top': view.viewPadding.top / dpr,
          'bottom': view.viewPadding.bottom / dpr,
          for (final id in ['1', '3'])
            'previewHeight$id': tester
                .getSize(find.byKey(ValueKey('comment-preview-$id')))
                .height,
          'titleCenter': tester
              .getCenter(find.byKey(const ValueKey('comments-count')))
              .dy,
          for (final key in [
            'comments-topbar',
            'comment-work-thumb',
            'comment-work-title',
            'comment-work-subtitle',
            'comment-filters',
            'comment-1',
            'comment-4',
            'comment-input-bar',
          ])
            key: tester.getTopLeft(find.byKey(ValueKey(key))).dy,
        };
        if (board == 'H5') {
          final background = tester.getRect(
            find.byKey(const ValueKey('comment-1')),
          );
          await tester.tap(find.byTooltip('评论显示'));
          await settleComments(tester);
          await tester.pumpAndSettle();
          expect(find.text('仅影响本机显示'), findsOneWidget);
          expect(
            tester.getRect(find.byKey(const ValueKey('comment-1'))),
            background,
          );
          for (final key in [
            'comment-display-sheet',
            'comment-only-replies',
            'comment-expand-replies',
            'comment-auto-translate',
          ]) {
            final rect = tester.getRect(find.byKey(ValueKey(key)));
            info[key] = rect.top;
            info['$key-height'] = rect.height;
          }
          expect(tester.takeException(), isNull);
        }
        Future<void> showKeyboard() async {
          final input = find.byKey(const ValueKey('comment-input'));
          await tester.tap(input);
          for (var i = 0; i < 24 && view.viewInsets.bottom == 0; i++) {
            await tester.pump(const Duration(milliseconds: 125));
          }
          await tester.pump(const Duration(milliseconds: 600));
          final keyboard = view.viewInsets.bottom / dpr;
          expect(keyboard, greaterThan(0));
          expect(
            tester
                .widget<EditableText>(
                  find.descendant(
                    of: input,
                    matching: find.byType(EditableText),
                  ),
                )
                .focusNode
                .hasFocus,
            isTrue,
          );
          info['keyboard'] = keyboard;
        }

        if (board == 'H6') {
          await tester.tap(find.byKey(const ValueKey('comment-open-composer')));
          await settleComments(tester);
          await showKeyboard();
          for (final key in [
            'comment-composer-sheet',
            'comment-input-box',
            'comment-stamp-picker',
            'comment-submit',
          ]) {
            final rect = tester.getRect(find.byKey(ValueKey(key)));
            info[key] = rect.top;
            info['$key-height'] = rect.height;
          }
          expect(find.text('发表评论'), findsOneWidget);
          expect(find.byKey(const ValueKey('demo-expire')), findsNothing);
          expect(tester.takeException(), isNull);
        }
        if (board == 'H7') {
          await tester.tap(find.byKey(const ValueKey('comment-more-1')));
          await settleComments(tester);
          await tester.pumpAndSettle();
          expect(find.text('屏蔽 @SikeP'), findsOneWidget);
          for (final key in [
            'comment-more-sheet',
            'comment-menu-copy',
            'comment-menu-report',
            'comment-menu-hide',
            'comment-menu-cancel',
          ]) {
            final rect = tester.getRect(find.byKey(ValueKey(key)));
            info[key] = rect.top;
            info['$key-height'] = rect.height;
          }
          expect(tester.takeException(), isNull);
        }
        if (board == 'H8' || board == 'H9') {
          await tester.tap(find.byKey(const ValueKey('comment-reply-1')));
          await settleComments(tester);
          await tester.pumpAndSettle();
          expect(find.text('回复 @SikeP'), findsOneWidget);
          expect(find.text('发送回复'), findsOneWidget);
          expect(view.viewInsets.bottom, 0);
          info['keyboard'] = view.viewInsets.bottom / dpr;
          if (board == 'H9') {
            await showKeyboard();
            expect(find.text('回复 @SikeP'), findsOneWidget);
            expect(find.text('写下你的回复…'), findsOneWidget);
            final keyboardTop =
                (view.physicalSize.height - view.viewInsets.bottom) / dpr;
            final sheet = tester.getRect(
              find.byKey(const ValueKey('comment-composer-sheet')),
            );
            final send = tester.getRect(
              find.byKey(const ValueKey('comment-submit')),
            );
            info['sheetGap'] = keyboardTop - sheet.bottom;
            info['buttonGap'] = keyboardTop - send.bottom;
          }
          for (final key in [
            'comment-composer-sheet',
            'comment-reply-target',
            'comment-input-box',
            'comment-stamp-picker',
            'comment-submit',
          ]) {
            final rect = tester.getRect(find.byKey(ValueKey(key)));
            info[key] = rect.top;
            info['$key-height'] = rect.height;
            info['$key-width'] = rect.width;
          }
          expect(tester.takeException(), isNull);
        }
        frames[theme] = info;
        final marker = File(
          '${Directory.systemTemp.path}/$prefix-$theme.ready',
        );
        await marker.writeAsString(info.toString(), flush: true);
        try {
          await Future<void>.delayed(const Duration(seconds: 15));
        } finally {
          await marker.delete();
        }
        if (const {'H6', 'H7', 'H8', 'H9'}.contains(board)) {
          await tester.tap(find.text('取消'));
          await settleComments(tester);
          if (board == 'H6' || board == 'H9') {
            for (var i = 0; i < 24 && view.viewInsets.bottom > 0; i++) {
              await tester.pump(const Duration(milliseconds: 125));
            }
            expect(view.viewInsets.bottom, 0);
          }
        }
        await tester.pumpWidget(const SizedBox.shrink());
      } finally {
        fixture.close();
      }
    }
    binding.reportData = {'frames': frames};
  });
}

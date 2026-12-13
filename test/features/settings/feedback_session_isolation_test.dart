import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/features/settings/application/feedback_controller.dart';
import 'package:pixivo/features/settings/domain/feedback.dart';

import '../../support/feedback_fakes.dart';
import '../../support/feedback_session_harness.dart';
import '../../support/image_loading.dart';

void main() {
  Future<FeedbackSessionHarness> mount(WidgetTester tester) async {
    final h = FeedbackSessionHarness()..fill();
    await h.mount(tester);
    return h;
  }

  for (final fails in [false, true]) {
    testWidgets(
      'repository replacement keeps dispatched result unknown fail=$fails',
      (tester) async {
        final h = await mount(tester);
        final old = h.repository..pending = Completer();
        h.submit(tester)();
        await tester.pump();
        h.replaceRepository();
        await tester.pumpAndSettle();
        expect(old.cancellation!.isCancelled, true);
        expect(h.state.uncertain, true);
        expect(h.field(tester, 'feedback-description'), syntheticFeedback);
        await h.controller.submit();
        expect(h.repository.calls, 0);
        if (fails) {
          old.pending!.completeError(
            const FeedbackException(FeedbackFailure.rejected),
          );
        } else {
          old.pending!.complete(const FeedbackReceipt('old'));
        }
        await tester.pumpAndSettle();
        expect(h.state.uncertain, true);
        expect(h.state.receipt, isNull);
      },
    );
  }

  for (final dependency in ['repository', 'environment']) {
    testWidgets(
      'replacement before dispatch cancels environment read $dependency',
      (tester) async {
        final h = await mount(tester);
        h.controller.update(h.state.draft.copyWith(includeEnvironment: true));
        final oldReader = h.environment..pending = Completer();
        final oldRepository = h.repository;
        final pending = h.controller.submit();
        if (dependency == 'repository') {
          h.replaceRepository();
        } else {
          h.replaceEnvironment();
        }
        await tester.pumpAndSettle();
        expect(h.state.failure, FeedbackFailure.canceled);
        expect(h.state.canSubmit, true);
        expect(h.state.draft.includeEnvironment, true);
        oldReader.pending!.complete(
          const FeedbackEnvironment(
            appVersion: '1',
            systemVersion: 'synthetic',
          ),
        );
        await pending;
        expect(oldRepository.calls, 0);
        expect(h.repository.calls, 0);
        await h.controller.submit();
        await tester.pumpAndSettle();
        expect(h.repository.calls, 1);
        expect(h.state.receipt, isNotNull);
      },
    );
  }

  testWidgets(
    'replacement picker ignores old selection and preserves attachments',
    (tester) async {
      final h = await mount(tester);
      h.controller.update(
        h.state.draft.copyWith(attachments: [syntheticAttachment('kept')]),
      );
      final old = h.picker..pending = Completer();
      final pending = h.controller.pickAttachments();
      h.replacePicker();
      await tester.pumpAndSettle();
      expect(old.cancellation!.isCancelled, true);
      expect(h.state.failure, FeedbackFailure.canceled);
      h.picker.selected = [syntheticAttachment('new')];
      await h.controller.pickAttachments();
      old.pending!.complete([syntheticAttachment('late')]);
      await pending;
      expect(h.state.draft.attachments.map((a) => a.id), ['kept', 'new']);
      await settleImageWidgets(tester);
    },
  );

  testWidgets(
    'old submit cannot release a new submission after draft discard',
    (tester) async {
      final h = await mount(tester);
      final old = h.repository..pending = Completer();
      final request = h.controller.submit();
      h.replaceRepository();
      await tester.pumpAndSettle();
      h.controller.discard();
      h.fill(description: '新的合成问题');
      h.repository.pending = Completer();
      final next = h.controller.submit();
      old.pending!.complete(const FeedbackReceipt('old'));
      await request;
      expect(h.state.submitting, true);
      expect(h.state.draft.description, '新的合成问题');
      expect(h.state.receipt, isNull);
      h.repository.pending!.complete(const FeedbackReceipt('new'));
      await next;
      await tester.pumpAndSettle();
      expect(h.state.receipt!.id, 'new');
    },
  );

  for (final invalidate in [false, true]) {
    testWidgets(
      'old leave confirmation cannot discard refreshed draft invalidate=$invalidate',
      (tester) async {
        final h = await mount(tester);
        final back = h.back(tester);
        await h.ask(tester);
        back();
        await tester.pumpAndSettle();
        expect(find.byType(AlertDialog), findsOneWidget);
        if (invalidate) {
          h.container.invalidate(feedbackControllerProvider);
        } else {
          h.controller.discard();
        }
        h.fill(description: '新的合成草稿');
        await tester.pumpAndSettle();
        await h.tap(tester, find.text('放弃并离开'));
        expect(find.text('合成设置页'), findsNothing);
        expect(h.field(tester, 'feedback-description'), '新的合成草稿');
        expect(
          h.field(tester, 'feedback-contact'),
          'synthetic@example.invalid',
        );
        await h.ask(tester);
        await h.tap(tester, find.text('放弃并离开'));
        expect(find.text('合成设置页'), findsOneWidget);
        expect(h.state.draft.dirty, false);
      },
    );
  }

  testWidgets(
    'dependency change invalidates old confirmation while keeping fields',
    (tester) async {
      final h = await mount(tester);
      await h.ask(tester);
      h.replaceRepository();
      await tester.pumpAndSettle();
      await h.tap(tester, find.text('放弃并离开'));
      expect(h.field(tester, 'feedback-description'), syntheticFeedback);
      expect(h.state.draft.dirty, true);
      expect(find.text('合成设置页'), findsNothing);
    },
  );

  testWidgets(
    'covered dialog callback and old page callbacks preserve top route',
    (tester) async {
      final h = await mount(tester);
      final back = h.back(tester), submit = h.submit(tester);
      await h.ask(tester);
      final discard = tester
          .widget<TextButton>(find.widgetWithText(TextButton, '放弃并离开'))
          .onPressed!;
      await h.cover(tester);
      discard();
      back();
      submit();
      await tester.pumpAndSettle();
      expect(find.text('合成覆盖页'), findsOneWidget);
      expect(h.repository.calls, 0);
      expect(h.state.draft.dirty, true);
      await h.uncover(tester);
      await h.tap(tester, find.text('继续编辑'));
      expect(h.field(tester, 'feedback-description'), syntheticFeedback);
    },
  );

  testWidgets(
    'covered between confirmation and frame does not clear draft or pop cover',
    (tester) async {
      final h = await mount(tester);
      await h.ask(tester);
      final discard = tester
          .widget<TextButton>(find.widgetWithText(TextButton, '放弃并离开'))
          .onPressed!;
      discard();
      scheduleMicrotask(() => h.navigator.currentState!.pushNamed('/covered'));
      await tester.pumpAndSettle();
      expect(find.text('合成覆盖页'), findsOneWidget);
      expect(h.state.draft.dirty, true);
      await h.uncover(tester);
      await h.ask(tester);
      await h.tap(tester, find.text('继续编辑'));
    },
  );

  for (final fails in [false, true]) {
    testWidgets(
      'submission change while confirming preserves new outcome fail=$fails',
      (tester) async {
        final h = await mount(tester);
        h.repository.pending = Completer();
        final request = h.controller.submit();
        await tester.pumpAndSettle();
        await h.ask(tester);
        if (fails) {
          h.repository.pending!.completeError(
            const FeedbackException(FeedbackFailure.rejected),
          );
        } else {
          h.repository.pending!.complete(const FeedbackReceipt('confirmed'));
        }
        await request;
        await tester.pumpAndSettle();
        await h.tap(tester, find.text('放弃并离开'));
        expect(find.text('合成设置页'), findsNothing);
        if (fails) {
          expect(h.state.failure, FeedbackFailure.rejected);
          expect(h.field(tester, 'feedback-description'), syntheticFeedback);
        } else {
          expect(find.text('反馈已提交'), findsOneWidget);
          await tester.binding.handlePopRoute();
          await tester.pumpAndSettle();
          expect(find.text('合成设置页'), findsOneWidget);
          expect(h.state.draft.dirty, false);
        }
      },
    );
  }

  testWidgets(
    'stale field and submit callbacks cannot restore a discarded draft',
    (tester) async {
      final h = await mount(tester);
      final edit = tester
          .widget<TextField>(find.byKey(const ValueKey('feedback-description')))
          .onChanged!;
      final submit = h.submit(tester);
      h.controller.discard();
      h.fill(description: '新会话');
      edit('过期输入');
      submit();
      await tester.pumpAndSettle();
      expect(h.field(tester, 'feedback-description'), '新会话');
      expect(h.state.draft.description, '新会话');
      expect(h.repository.calls, 0);
    },
  );

  for (final fails in [false, true]) {
    testWidgets('covered submission completes in original page fail=$fails', (
      tester,
    ) async {
      final h = await mount(tester);
      h.repository.pending = Completer();
      final request = h.controller.submit();
      await h.cover(tester);
      if (fails) {
        h.repository.pending!.completeError(
          const FeedbackException(FeedbackFailure.rejected),
        );
      } else {
        h.repository.pending!.complete(const FeedbackReceipt('confirmed'));
      }
      await request;
      await tester.pumpAndSettle();
      expect(find.text('合成覆盖页'), findsOneWidget);
      await h.uncover(tester);
      expect(find.text(fails ? '提交失败，填写内容已保留，请重试。' : '反馈已提交'), findsOneWidget);
    });
  }
}

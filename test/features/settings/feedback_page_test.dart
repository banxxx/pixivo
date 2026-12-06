import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/features/settings/domain/feedback.dart';
import 'package:pixivo/features/settings/presentation/feedback_page.dart';
import 'package:pixivo/shared/widgets/app_switch.dart';

import '../../support/feedback_fakes.dart';
import '../../support/image_loading.dart';

void main() {
  Future<FeedbackFixture> mount(
    WidgetTester tester, {
    bool configured = true,
    bool filled = false,
    double scale = 1,
    bool dark = false,
  }) async {
    final f = FeedbackFixture(configured: configured);
    if (filled) f.fill();
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = scale > 1
        ? const Size(320, 568)
        : const Size(390, 844);
    tester.platformDispatcher.textScaleFactorTestValue = scale;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    addTearDown(f.dispose);
    await tester.pumpWidget(f.app(dark: dark));
    await settleImageWidgets(tester);
    return f;
  }

  Future<void> tap(WidgetTester t, Finder finder) async {
    await t.ensureVisible(finder);
    await t.pumpAndSettle();
    await t.tap(finder);
    await settleImageWidgets(t);
  }

  testWidgets('description gates submit and category and opt in update draft', (
    tester,
  ) async {
    final f = await mount(tester);
    expect(
      tester
          .widget<FilledButton>(find.byKey(const ValueKey('feedback-submit')))
          .onPressed,
      isNull,
    );
    await tester.enterText(
      find.byKey(const ValueKey('feedback-description')),
      'synthetic report',
    );
    await tap(
      tester,
      find.byKey(const ValueKey('feedback-category-suggestion')),
    );
    await tap(tester, find.byType(AppSwitch));
    expect(f.state.draft.category, FeedbackCategory.suggestion);
    expect(f.state.draft.includeEnvironment, true);
    expect(f.environment.calls, 0);
    expect(f.state.canSubmit, true);
  });
  testWidgets('rejection keeps text and user retry shows confirmed receipt', (
    tester,
  ) async {
    final f = await mount(tester, filled: true);
    f.repository.failure = FeedbackFailure.rejected;
    await tester.enterText(
      find.byKey(const ValueKey('feedback-contact')),
      'reply@example.invalid',
    );
    await tap(tester, find.byKey(const ValueKey('feedback-submit')));
    expect(find.text('提交失败，填写内容已保留，请重试。'), findsOneWidget);
    expect(
      tester
          .widget<TextField>(find.byKey(const ValueKey('feedback-contact')))
          .controller!
          .text,
      'reply@example.invalid',
    );
    f.repository.failure = null;
    await tap(tester, find.text('重新提交'));
    expect(find.text('反馈已提交'), findsOneWidget);
    expect(find.byType(TextField), findsNothing);
    await tap(tester, find.text('返回设置'));
    expect(find.text('synthetic settings'), findsOneWidget);
    expect(f.state.draft.dirty, false);
  });
  testWidgets(
    'unconfigured service never claims success and opens empty manual issue',
    (tester) async {
      final f = await mount(tester, configured: false, filled: true);
      f.launchResult = false;
      await tap(tester, find.byKey(const ValueKey('feedback-submit')));
      expect(find.text('反馈服务尚未开放，填写内容已保留。'), findsOneWidget);
      expect(find.text('反馈已提交'), findsNothing);
      await tap(tester, find.text('前往 GitHub 手动反馈'));
      expect(f.links.single.query, isEmpty);
      expect(f.links.single.path, '/banxxx/pixivo/issues/new');
      expect(find.text('无法打开页面，请重试'), findsOneWidget);
      expect(f.state.draft.description, syntheticFeedback);
    },
  );
  testWidgets('dirty toolbar and system back prompt preserve then discard', (
    tester,
  ) async {
    final f = await mount(tester, filled: true);
    await tap(tester, find.byTooltip('返回'));
    expect(find.text('放弃这次反馈？'), findsOneWidget);
    await tap(tester, find.text('继续编辑'));
    expect(find.byType(FeedbackPage), findsOneWidget);
    expect(f.state.draft.description, syntheticFeedback);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('放弃这次反馈？'), findsOneWidget);
    await tap(tester, find.text('放弃并离开'));
    expect(find.text('synthetic settings'), findsOneWidget);
    expect(f.state.draft.dirty, false);
    f.router!.push('/settings/feedback');
    await settleImageWidgets(tester);
    expect(
      tester
          .widget<TextField>(find.byKey(const ValueKey('feedback-description')))
          .controller!
          .text,
      isEmpty,
    );
  });
  testWidgets(
    'cancel in flight disables retransmission and ignores late success',
    (tester) async {
      final f = await mount(tester, filled: true);
      f.repository.pending = Completer();
      await tap(tester, find.byKey(const ValueKey('feedback-submit')));
      expect(
        tester
            .widget<TextField>(
              find.byKey(const ValueKey('feedback-description')),
            )
            .readOnly,
        true,
      );
      await tap(tester, find.text('取消等待'));
      expect(f.state.uncertain, true);
      expect(
        tester
            .widget<FilledButton>(find.byKey(const ValueKey('feedback-submit')))
            .onPressed,
        isNull,
      );
      f.repository.pending!.complete(const FeedbackReceipt('late'));
      await settleImageWidgets(tester);
      expect(find.text('反馈已提交'), findsNothing);
    },
  );
  testWidgets(
    'attachment selection, remove and cancellation use synthetic picker',
    (tester) async {
      final f = await mount(tester);
      f.picker.selected = [syntheticAttachment()];
      await tap(tester, find.text('添加截图'));
      expect(find.text('1 / 3'), findsOneWidget);
      await tap(tester, find.byTooltip('移除截图 1'));
      expect(find.text('0 / 3'), findsOneWidget);
      f.picker.pending = Completer();
      await tap(tester, find.text('添加截图'));
      await tap(tester, find.text('正在选择截图…'));
      f.picker.pending!.complete([syntheticAttachment('late')]);
      await settleImageWidgets(tester);
      expect(find.text('0 / 3'), findsOneWidget);
    },
  );
  testWidgets(
    'dark narrow large text keyboard and discard dialog do not overflow',
    (tester) async {
      final f = await mount(tester, filled: true, scale: 2, dark: true);
      tester.view.viewInsets = const FakeViewPadding(bottom: 220);
      await tester.pumpAndSettle();
      await tester.ensureVisible(
        find.byKey(const ValueKey('feedback-contact')),
      );
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const ValueKey('feedback-contact')),
        'synthetic@example.invalid',
      );
      tester.testTextInput.hide();
      tester.view.viewInsets = const FakeViewPadding();
      await tester.pumpAndSettle();
      await tap(tester, find.byTooltip('返回'));
      expect(tester.takeException(), isNull);
      await tap(tester, find.text('继续编辑'));
      expect(f.state.draft.contact, 'synthetic@example.invalid');
    },
  );
  test('Unicode formatter and model enforce the same boundary', () {
    final formatter = FeedbackLengthFormatter(1000);
    const old = TextEditingValue(text: 'ok');
    final allowed = TextEditingValue(text: '😀' * 1000);
    expect(formatter.formatEditUpdate(old, allowed), allowed);
    expect(
      formatter.formatEditUpdate(old, TextEditingValue(text: '😀' * 1001)),
      old,
    );
  });
}

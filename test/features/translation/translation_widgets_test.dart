import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/features/translation/domain/translation_configuration.dart';
import 'package:pixivo/features/translation/presentation/translation_components.dart';
import 'package:pixivo/features/translation/presentation/translation_sheets.dart';

import '../../support/translation_fakes.dart';
import '../../support/image_loading.dart';

void main() {
  late TranslationFixture f;
  setUp(() => f = TranslationFixture());
  tearDown(() => f.dispose());
  Future<void> mount(
    WidgetTester tester, {
    bool seeded = true,
    bool reader = false,
  }) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    if (seeded) await f.seed(three: true);
    await tester.pumpWidget(f.app(fromReader: reader));
    await settleImageWidgets(tester);
  }

  Future<void> tap(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  Future<void> edit(WidgetTester tester) async {
    await tap(tester, find.text('我的翻译服务').first);
  }

  testWidgets(
    'save error retains successful test and retries save without another request',
    (tester) async {
      await mount(tester);
      await edit(tester);
      await tap(tester, find.byKey(const ValueKey('translation-test')));
      f.failWrite = true;
      await tap(tester, find.text('保存并使用'));
      expect(find.text('保存并使用'), findsOneWidget);
      expect(find.text('早上好。'), findsOneWidget);
      f.failWrite = false;
      await tap(tester, find.text('保存并使用'));
      expect(find.byType(TranslationTestPanel), findsNothing);
      expect(f.gateway.tests, 1);
    },
  );
  testWidgets('adding a model then closing does not replace editor selection', (
    tester,
  ) async {
    await mount(tester);
    await edit(tester);
    await tap(tester, find.byKey(const ValueKey('translation-model-row')));
    await tap(tester, find.text('手动添加'));
    await tester.enterText(
      find.byKey(const ValueKey('translation-manual-id')),
      'new-synthetic-model',
    );
    await tap(tester, find.text('添加到此厂商'));
    await tap(tester, find.byTooltip('关闭'));
    expect(f.state.draft!.selectedModel, 'translate-standard');
    expect(
      f.state.draft!.models.any((m) => m.id == 'new-synthetic-model'),
      isTrue,
    );
  });
  testWidgets('empty state starts no request and templates only prefill', (
    tester,
  ) async {
    await mount(tester, seeded: false);
    expect(find.text('先添加一个模型厂商'), findsOneWidget);
    await tap(tester, find.text('添加厂商'));
    await tap(tester, find.text('OpenAI'));
    expect(find.text('厂商配置'), findsOneWidget);
    expect(find.text('https://api.openai.com/v1'), findsOneWidget);
    expect(f.gateway.tests + f.gateway.discoveries, 0);
    expect(f.state.directory.vendors, isEmpty);
  });
  testWidgets('key is masked; background and entering a sheet rehide it', (
    tester,
  ) async {
    await mount(tester);
    await edit(tester);
    await tester.enterText(
      find.byKey(const ValueKey('translation-key')),
      'DEMO-NOT-A-KEY',
    );
    await tester.pumpAndSettle();
    TextField field() =>
        tester.widget<TextField>(find.byKey(const ValueKey('translation-key')));
    expect(field().obscureText, isTrue);
    await tap(tester, find.byKey(const ValueKey('translation-key-eye')));
    expect(field().obscureText, isFalse);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    await tester.pump();
    expect(field().obscureText, isTrue);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    tester.binding.focusManager.primaryFocus?.unfocus();
    await tester.pumpAndSettle();
    await tap(tester, find.byKey(const ValueKey('translation-key-eye')));
    await tap(tester, find.text('接口协议'));
    await tap(tester, find.byTooltip('关闭'));
    expect(field().obscureText, isTrue);
    expect(
      tester.getSize(find.byKey(const ValueKey('translation-key-eye'))).width,
      greaterThanOrEqualTo(48),
    );
  });
  testWidgets(
    'model tap and close do not activate or change editor selection',
    (tester) async {
      await mount(tester);
      await edit(tester);
      await tap(tester, find.byKey(const ValueKey('translation-model-row')));
      await tap(tester, find.text('translate-fast'));
      expect(f.state.draft!.selectedModel, 'translate-standard');
      await tap(tester, find.byTooltip('关闭'));
      expect(f.state.directory.active!.selectedModel, 'translate-standard');
      expect(f.state.draft!.selectedModel, 'translate-standard');
    },
  );
  testWidgets('model/manual/test panes use a single modal route', (
    tester,
  ) async {
    await mount(tester);
    await tap(tester, find.text('切换模型'));
    await tap(tester, find.text('手动添加'));
    expect(find.byType(TranslationSheet), findsOneWidget);
    await tester.enterText(
      find.byKey(const ValueKey('translation-manual-id')),
      'translate-custom',
    );
    await tap(tester, find.text('添加到此厂商'));
    expect(find.byType(TranslationSheet), findsOneWidget);
    await tap(tester, find.text('测试并切换'));
    expect(find.byType(TranslationTestPanel), findsOneWidget);
    expect(find.byType(TranslationSheet), findsOneWidget);
    expect(f.state.directory.active!.selectedModel, 'translate-standard');
    await tap(tester, find.text('保存并使用'));
    expect(find.byType(TranslationSheet), findsNothing);
    expect(f.state.directory.active!.selectedModel, 'translate-custom');
  });
  testWidgets('failure retains form and manual retry succeeds', (tester) async {
    await mount(tester);
    await edit(tester);
    f.gateway.failure = TranslationFailure.authentication;
    await tap(tester, find.byKey(const ValueKey('translation-test')));
    expect(find.text('认证失败 · 401'), findsWidgets);
    expect(find.text('重新测试'), findsOneWidget);
    f.gateway.failure = null;
    await tap(tester, find.text('重新测试'));
    expect(find.text('早上好。'), findsOneWidget);
    await tap(tester, find.text('保存并使用'));
    expect(find.text('AI 翻译'), findsOneWidget);
  });
  testWidgets('dismiss pending test cancels; late result cannot appear', (
    tester,
  ) async {
    await mount(tester);
    await edit(tester);
    f.gateway.pendingTest = Completer();
    await tap(tester, find.byKey(const ValueKey('translation-test')));
    expect(find.text('正在测试模型…'), findsOneWidget);
    await tap(tester, find.text('取消测试'));
    expect(f.gateway.signal!.isCancelled, isTrue);
    f.gateway.pendingTest!.complete(
      const TranslationTestReply('late', Duration.zero),
    );
    await tester.pump();
    expect(find.text('late'), findsNothing);
    expect(f.state.reply, isNull);
  });
  testWidgets(
    'unconfigured draft retained on internal back and explicit discard exits',
    (tester) async {
      await mount(tester, seeded: false);
      await tap(tester, find.text('添加厂商'));
      await tap(tester, find.text('自定义兼容服务'));
      await tester.enterText(
        find.byKey(const ValueKey('translation-name')),
        'synthetic unsaved',
      );
      await tap(tester, find.byTooltip('返回'));
      await tester.pumpAndSettle();
      expect(find.text('继续编辑'), findsOneWidget);
      await tap(tester, find.text('继续编辑'));
      expect(find.text('synthetic unsaved'), findsOneWidget);
      await tap(tester, find.byTooltip('返回'));
      await tester.pumpAndSettle();
      await tap(tester, find.text('暂不设置'));
      expect(find.text('放弃未保存配置？'), findsOneWidget);
      await tap(tester, find.text('放弃并返回'));
      expect(find.text('synthetic settings'), findsOneWidget);
      expect(f.controller.hasDrafts, isFalse);
    },
  );
  testWidgets('reader origin uses return label and never begins translation', (
    tester,
  ) async {
    await mount(tester, reader: true);
    expect(find.text('返回漫画'), findsOneWidget);
    await tap(tester, find.text('返回漫画'));
    expect(f.gateway.tests + f.gateway.discoveries, 0);
  });
  testWidgets('narrow large text and keyboard keep actions reachable', (
    tester,
  ) async {
    await mount(tester);
    await edit(tester);
    tester.view.physicalSize = const Size(320, 640);
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await tester.ensureVisible(find.byKey(const ValueKey('translation-key')));
    await tester.tap(find.byKey(const ValueKey('translation-key')));
    await tester.pumpAndSettle();
    tester.view.viewInsets = const FakeViewPadding(bottom: 220);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    tester.view.viewInsets = const FakeViewPadding();
    await tester.pumpAndSettle();
    await tap(tester, find.byKey(const ValueKey('translation-model-row')));
    expect(tester.takeException(), isNull);
    await tap(tester, find.text('手动添加'));
    expect(tester.takeException(), isNull);
  });
}

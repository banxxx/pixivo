import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/features/settings/domain/image_source_editor.dart';
import 'package:pixivo/features/settings/presentation/image_source_editor_page.dart';

import 'package:pixivo/features/settings/domain/image_source_repository.dart';

import '../../support/editor_fakes.dart';
import '../../support/image_loading.dart';

void main() {
  Future<void> mount(
    WidgetTester tester,
    EditorFixture f, {
    double scale = 1,
    bool dark = false,
    Size size = const Size(390, 998),
  }) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = size;
    tester.view.padding = const FakeViewPadding(top: 44, bottom: 34);
    tester.view.viewPadding = const FakeViewPadding(top: 44, bottom: 34);
    tester.platformDispatcher.textScaleFactorTestValue = scale;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    addTearDown(() async {
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
      await f.dispose();
    });
    await tester.pumpWidget(f.app(dark: dark));
    await settleImageWidgets(tester);
  }

  Future<void> fill(WidgetTester tester) async {
    await tester.enterText(find.byKey(const ValueKey('mirror-name')), '我的图片源');
    await tester.enterText(
      find.byKey(const ValueKey('mirror-address')),
      'https://images.example.com',
    );
    tester.testTextInput.hide();
    await tester.pumpAndSettle();
  }

  Future<void> tap(WidgetTester tester, String key) async {
    final finder = find.byKey(ValueKey(key));
    await tester.ensureVisible(finder);
    await tester.tap(finder);
    await settleImageWidgets(tester);
  }

  testWidgets(
    'adding requires a test; failed save preserves inputs and retry returns after commit',
    (tester) async {
      final f = EditorFixture();
      await mount(tester, f);
      await fill(tester);
      expect(
        tester
            .widget<FilledButton>(find.byKey(const ValueKey('mirror-save')))
            .onPressed,
        isNull,
      );
      await tap(tester, 'mirror-test');
      expect(find.text('测试通过'), findsOneWidget);
      f.repo.failWrite = true;
      await tap(tester, 'mirror-save');
      expect(find.text('保存失败，旧来源和配置已保留，请重试。'), findsOneWidget);
      expect(f.repo.value.sources, isEmpty);
      f.repo.failWrite = false;
      await tap(tester, 'mirror-save');
      expect(find.text('synthetic network'), findsOneWidget);
      expect(f.repo.value.selection.selectedId, 'custom-new');
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets(
    'test state is readonly, cancellation retains input and late pass is discarded',
    (tester) async {
      final f = EditorFixture();
      await mount(tester, f);
      await fill(tester);
      f.transport.gate = Completer<CustomImageTestResult>();
      await tap(tester, 'mirror-test');
      expect(
        tester
            .widget<TextField>(find.byKey(const ValueKey('mirror-address')))
            .readOnly,
        isTrue,
      );
      expect(find.text('取消测试'), findsOneWidget);
      await tap(tester, 'mirror-test');
      f.transport.gate!.complete(
        const CustomImageTestResult(CustomImageTestStatus.passed),
      );
      await tester.pumpAndSettle();
      expect(find.text('测试已取消'), findsOneWidget);
      expect(
        tester
            .widget<FilledButton>(find.byKey(const ValueKey('mirror-save')))
            .onPressed,
        isNull,
      );
    },
  );
  testWidgets(
    'route cover and background cancel running test, public drafts survive back',
    (tester) async {
      final f = EditorFixture();
      await mount(tester, f);
      await fill(tester);
      f.transport.gate = Completer<CustomImageTestResult>();
      await tap(tester, 'mirror-test');
      final context = tester.element(find.byType(ImageSourceEditorPage));
      unawaited(
        Navigator.of(context).push<void>(
          MaterialPageRoute(
            builder: (_) => const Scaffold(body: Text('cover')),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(f.transport.cancellations.last.isCancelled, isTrue);
      Navigator.of(tester.element(find.text('cover'))).pop();
      await tester.pumpAndSettle();
      f.transport.gate!.complete(
        const CustomImageTestResult(CustomImageTestStatus.passed),
      );
      await tester.pumpAndSettle();
      f.transport.gate = Completer<CustomImageTestResult>();
      await tap(tester, 'mirror-test');
      for (final state in [
        AppLifecycleState.inactive,
        AppLifecycleState.hidden,
        AppLifecycleState.paused,
      ]) {
        tester.binding.handleAppLifecycleStateChanged(state);
      }
      await tester.pumpAndSettle();
      expect(f.transport.cancellations.last.isCancelled, isTrue);
      f.transport.gate!.complete(
        const CustomImageTestResult(CustomImageTestStatus.passed),
      );
      for (final state in [
        AppLifecycleState.hidden,
        AppLifecycleState.inactive,
        AppLifecycleState.resumed,
      ]) {
        tester.binding.handleAppLifecycleStateChanged(state);
      }
      await tester.pumpAndSettle();
      Navigator.of(tester.element(find.byType(ImageSourceEditorPage))).pop();
      await tester.pumpAndSettle();
      unawaited(
        openImageSourceEditor(tester.element(find.text('synthetic network'))),
      );
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<TextField>(find.byKey(const ValueKey('mirror-address')))
            .controller!
            .text,
        'https://images.example.com',
      );
      expect(f.repo.writes, 0);
    },
  );
  testWidgets(
    'public unconfigured state and template buffer are honest and retained',
    (tester) async {
      final f = EditorFixture(configured: false);
      await mount(tester, f);
      await fill(tester);
      expect(find.text('公开测试样图尚未配置'), findsOneWidget);
      await tester.tap(find.text('URL 模板'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const ValueKey('mirror-address')),
        'https://images.example.com/?url={url_encoded}',
      );
      await tester.tap(find.text('基础地址'));
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<TextField>(find.byKey(const ValueKey('mirror-address')))
            .controller!
            .text,
        'https://images.example.com',
      );
      expect(f.transport.cancellations, isEmpty);
    },
  );
  testWidgets(
    'current removal requires exact fallback confirmation, failure keeps the old source',
    (tester) async {
      final f = EditorFixture(id: 'custom-1', customs: 1, selected: true);
      await mount(tester, f, size: const Size(390, 1066));
      await tap(tester, 'mirror-remove');
      expect(find.textContaining('内置镜像 1'), findsOneWidget);
      await tester.tap(find.text('取消'));
      await tester.pumpAndSettle();
      expect(f.repo.writes, 0);
      f.repo.failWrite = true;
      await tap(tester, 'mirror-remove');
      await tap(tester, 'mirror-remove-confirm');
      expect(f.repo.value.sources, hasLength(1));
      f.repo.failWrite = false;
      await tap(tester, 'mirror-remove');
      await tap(tester, 'mirror-remove-confirm');
      expect(f.repo.value.sources, isEmpty);
      expect(f.repo.value.selection.preferredId, 'source-1');
      expect(find.text('synthetic network'), findsOneWidget);
    },
  );
  testWidgets(
    '320px, dark, double text and keyboard retain reachable save and form',
    (tester) async {
      final f = EditorFixture();
      await mount(tester, f, scale: 2, dark: true, size: const Size(320, 568));
      for (final key in [
        'mirror-name',
        'mirror-address',
        'mirror-test',
        'mirror-backup',
        'mirror-save',
      ]) {
        await tester.ensureVisible(find.byKey(ValueKey(key)));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: key);
      }
      tester.view.viewInsets = const FakeViewPadding(bottom: 250);
      await tester.pumpAndSettle();
      final save = tester.getRect(find.byKey(const ValueKey('mirror-save')));
      expect(save.bottom, lessThanOrEqualTo(318));
      await tester.ensureVisible(find.byKey(const ValueKey('mirror-address')));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('saved connection retest shows running and failure states', (
    tester,
  ) async {
    final f = EditorFixture(id: 'custom-1', customs: 1);
    await mount(tester, f, size: const Size(390, 1066));
    expect(find.text('当前配置已验证'), findsOneWidget);
    f.transport.gate = Completer<CustomImageTestResult>();
    await tap(tester, 'mirror-test');
    expect(find.text('正在验证图片加载'), findsOneWidget);
    f.transport.gate!.complete(
      const CustomImageTestResult(CustomImageTestStatus.timeout),
    );
    await tester.pumpAndSettle();
    expect(find.text('连接超时'), findsOneWidget);
    expect(find.text('重新测试'), findsOneWidget);
  });
  testWidgets(
    'conflict offers explicit reload and restores latest public record',
    (tester) async {
      final f = EditorFixture(id: 'custom-1', customs: 1);
      await mount(tester, f, size: const Size(390, 1066));
      await tester.enterText(find.byKey(const ValueKey('mirror-name')), '草稿');
      await tester.pumpAndSettle();
      f.repo.value = ImageSourceConfiguration(
        revision: 1,
        selection: f.repo.value.selection,
        sources: f.repo.value.sources,
      );
      await tap(tester, 'mirror-save');
      expect(find.text('来源配置已变化，请重新载入配置后重试。'), findsOneWidget);
      await tester.ensureVisible(find.text('重新载入配置'));
      await tester.tap(find.text('重新载入配置'));
      await settleImageWidgets(tester);
      expect(f.state.expectedRevision, 1);
      expect(
        tester
            .widget<TextField>(find.byKey(const ValueKey('mirror-name')))
            .controller!
            .text,
        '我的图片源',
      );
      expect(tester.takeException(), isNull);
    },
  );
}

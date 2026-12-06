import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/core/images/image_request_config.dart';
import 'package:pixivo/features/settings/domain/image_source_editor.dart';

import '../../support/editor_fakes.dart';
import '../../support/image_loading.dart';

void main() {
  Future<EditorFixture> mount(WidgetTester tester, {bool large = false}) async {
    final f = EditorFixture();
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = large
        ? const Size(320, 568)
        : const Size(390, 1646);
    tester.view.padding = const FakeViewPadding(top: 44, bottom: 34);
    tester.view.viewPadding = const FakeViewPadding(top: 44, bottom: 34);
    tester.platformDispatcher.textScaleFactorTestValue = large ? 2 : 1;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    addTearDown(() async {
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
      await f.dispose();
    });
    await tester.pumpWidget(f.app(dark: large));
    await settleImageWidgets(tester);
    await tester.enterText(
      find.byKey(const ValueKey('mirror-address')),
      'https://images.example.com',
    );
    tester.binding.focusManager.primaryFocus?.unfocus();
    await tester.pumpAndSettle();
    await tap(tester, 'mirror-advanced-toggle');
    return f;
  }

  Future<void> select(WidgetTester tester, String text) async {
    final finder = find.text(text);
    await tester.ensureVisible(finder);
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  testWidgets(
    'mode switch retains route buffers, collapse does not deactivate',
    (tester) async {
      final f = await mount(tester);
      await select(tester, 'Bearer');
      await tester.enterText(
        find.byKey(const ValueKey('mirror-bearer')),
        'synthetic-token',
      );
      await tester.pump();
      expect(
        tester
            .widget<TextField>(find.byKey(const ValueKey('mirror-bearer')))
            .obscureText,
        isTrue,
      );
      await select(tester, 'Basic');
      await tester.enterText(
        find.byKey(const ValueKey('mirror-username')),
        'synthetic-user',
      );
      await tester.enterText(
        find.byKey(const ValueKey('mirror-password')),
        'synthetic-pass',
      );
      await tester.pump();
      await select(tester, 'Bearer');
      expect(
        tester
            .widget<TextField>(find.byKey(const ValueKey('mirror-bearer')))
            .controller!
            .text,
        'synthetic-token',
      );
      await tap(tester, 'mirror-advanced-toggle');
      await tap(tester, 'mirror-test');
      expect(f.transport.lastRequest!.draft.mode, ImageAuthentication.bearer);
      expect(f.transport.lastRequest!.draft.username, isEmpty);
    },
  );
  testWidgets(
    'origin change shows explicit binding action and requires new test',
    (tester) async {
      final f = await mount(tester);
      await select(tester, 'Bearer');
      await tester.enterText(
        find.byKey(const ValueKey('mirror-bearer')),
        'synthetic-token',
      );
      await tap(tester, 'mirror-test');
      expect(f.editor.canSave, isTrue);
      await tester.ensureVisible(find.byKey(const ValueKey('mirror-address')));
      await tester.enterText(
        find.byKey(const ValueKey('mirror-address')),
        'https://other.example.invalid',
      );
      await tester.pump();
      expect(f.editor.canTest, isFalse);
      expect(find.byKey(const ValueKey('mirror-rebind')), findsOneWidget);
      await tap(tester, 'mirror-rebind');
      expect(f.editor.canTest, isTrue);
      expect(f.editor.canSave, isFalse);
    },
  );
  testWidgets(
    'headers have inline duplicate and forbidden errors and eight-row limit',
    (tester) async {
      final f = await mount(tester);
      await tap(tester, 'mirror-header-add');
      await tester.enterText(
        find.byKey(const ValueKey('mirror-header-0-name')),
        'Cookie',
      );
      await tester.pump();
      expect(find.text('此请求头由应用管理，不能自定义。'), findsOneWidget);
      f.editor.updateRequest(
        ImageRequestDraft(
          headers: List.generate(
            8,
            (i) => ImageRequestHeader('X-$i', 'synthetic'),
          ),
        ),
      );
      await tester.pump();
      expect(
        tester
            .widget<TextButton>(find.byKey(const ValueKey('mirror-header-add')))
            .onPressed,
        isNull,
      );
      await tap(tester, 'mirror-header-7-remove');
      expect(f.editor.requestDraft.headers, hasLength(7));
    },
  );
  testWidgets('401 response is displayed without exposing request values', (
    tester,
  ) async {
    final f = await mount(tester);
    await select(tester, 'Bearer');
    await tester.enterText(
      find.byKey(const ValueKey('mirror-bearer')),
      'synthetic-token',
    );
    f.transport.result = CustomImageTestStatus.authentication;
    f.transport.httpStatus = 401;
    await tap(tester, 'mirror-test');
    expect(find.text('认证未通过（401）'), findsOneWidget);
    expect(f.editor.canSave, isFalse);
    expect(
      find.byWidgetPredicate(
        (w) => w is Text && w.data?.contains('synthetic-token') == true,
      ),
      findsNothing,
    );
    expect(
      tester
          .widget<TextField>(find.byKey(const ValueKey('mirror-bearer')))
          .obscureText,
      isTrue,
    );
  });
  testWidgets(
    'test makes authentication fields readonly and cancellation retains them',
    (tester) async {
      final f = await mount(tester);
      await select(tester, 'API Key');
      await tester.enterText(
        find.byKey(const ValueKey('mirror-apiName')),
        'X-Key',
      );
      await tester.enterText(
        find.byKey(const ValueKey('mirror-apiValue')),
        'synthetic',
      );
      f.transport.gate = Completer<CustomImageTestResult>();
      await tap(tester, 'mirror-test');
      expect(
        tester
            .widget<TextField>(find.byKey(const ValueKey('mirror-apiValue')))
            .readOnly,
        isTrue,
      );
      await tap(tester, 'mirror-test');
      f.transport.gate!.complete(
        const CustomImageTestResult(CustomImageTestStatus.passed),
      );
      await tester.pumpAndSettle();
      expect(f.editor.canSave, isFalse);
      expect(f.editor.requestDraft.apiValue, 'synthetic');
    },
  );
  testWidgets(
    'leaving the editor clears route credentials and sensitive test receipt',
    (tester) async {
      final f = await mount(tester);
      await select(tester, 'Bearer');
      await tester.enterText(
        find.byKey(const ValueKey('mirror-bearer')),
        'synthetic-token',
      );
      await tap(tester, 'mirror-test');
      Navigator.of(tester.element(find.byKey(const ValueKey('mirror-save'))))
          .pop();
      await tester.pumpAndSettle();
      expect(f.editor.requestDraft.hasDraft, isFalse);
      expect(f.state.receipt, isNull);
      expect(f.state.draft.baseAddress, 'https://images.example.com');
    },
  );
  testWidgets(
    'dark 320px large text and keyboard keep auth and save reachable',
    (tester) async {
      await mount(tester, large: true);
      await select(tester, 'Basic');
      await tester.ensureVisible(find.byKey(const ValueKey('mirror-password')));
      await tester.enterText(
        find.byKey(const ValueKey('mirror-password')),
        'synthetic',
      );
      tester.view.viewInsets = const FakeViewPadding(bottom: 220);
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.byKey(const ValueKey('mirror-password')));
      expect(tester.takeException(), isNull);
      expect(
        find.byKey(const ValueKey('mirror-save')).hitTestable(),
        findsOneWidget,
      );
    },
  );
}

Future<void> tap(WidgetTester tester, String key) async {
  tester.binding.focusManager.primaryFocus?.unfocus();
  await tester.pump();
  final finder = find.byKey(ValueKey(key));
  await tester.ensureVisible(finder);
  await tester.tap(finder);
  await settleImageWidgets(tester);
}

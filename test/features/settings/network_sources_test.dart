import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/core/images/image_source.dart';
import 'package:pixivo/features/settings/application/image_source_controller.dart';
import 'package:pixivo/features/settings/domain/app_preferences.dart';
import 'package:pixivo/shared/widgets/app_switch.dart';

import '../../support/network_fakes.dart';
import '../../support/image_loading.dart';

void main() {
  void report(NetworkFixture f, {String? actual, bool failed = false}) {
    f.container
        .read(imageSourceControllerProvider.notifier)
        .report(
          f.container.read(imageRoutePlanProvider)!,
          0,
          ImageRouteResult(
            attempted: ['source-1', 'source-2', 'source-3'],
            actualId: actual,
            failed: failed,
          ),
        );
  }

  testWidgets(
    'source selection failure preserves old choice and retry activates only after save',
    (tester) async {
      final f = NetworkFixture();
      await f.mount(tester);
      f.sourceSelection.failWrite = true;
      await tester.tap(find.byKey(const ValueKey('select-source-source-2')));
      await settleImageWidgets(tester);
      expect(f.sourceSelection.value.preferredId, 'source-1');
      expect(find.text('重试'), findsOneWidget);
      f.sourceSelection.failWrite = false;
      await tester.ensureVisible(find.text('重试'));
      await tester.tap(find.text('重试'));
      await settleImageWidgets(tester);
      expect(f.sourceSelection.value.preferredId, 'source-2');
    },
  );
  testWidgets('fallback reports preferred and actual, switch off pins actual', (
    tester,
  ) async {
    final f = NetworkFixture();
    await f.mount(tester);
    report(f, actual: 'source-2');
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey('network-route-switched')),
      findsOneWidget,
    );
    expect(find.text('首选 · 暂不可用'), findsOneWidget);
    final toggle = find.byType(AppSwitch).first;
    await tester.ensureVisible(toggle);
    await tester.tap(toggle);
    await settleImageWidgets(tester);
    expect(f.sourceSelection.value.selectedId, 'source-2');
    expect(f.sourceSelection.value.preferredId, 'source-1');
    expect(find.byKey(const ValueKey('network-route-switched')), findsNothing);
  });
  testWidgets(
    'unavailable offers one explicit reload without changing selection',
    (tester) async {
      final f = NetworkFixture();
      await f.mount(tester);
      report(f, failed: true);
      await tester.pumpAndSettle();
      expect(find.text('暂时没有可用来源'), findsOneWidget);
      final reload = find.byKey(const ValueKey('network-reload-images'));
      await tester.ensureVisible(reload);
      await tester.tap(reload);
      await settleImageWidgets(tester);
      expect(
        f.container.read(imageSourceControllerProvider).retryGeneration,
        1,
      );
      expect(f.sourceSelection.value.preferredId, 'source-1');
      expect(f.sourceSelection.writes, 0);
    },
  );
  testWidgets(
    'five saved custom rows remain selectable, adding explains capacity',
    (tester) async {
      final f = NetworkFixture(customCount: 5);
      await f.mount(tester, size: const Size(390, 1518));
      expect(find.text('5 / 5'), findsOneWidget);
      expect(find.text('已达添加上限'), findsOneWidget);
      expect(find.text('已验证 · 未参与备用'), findsNWidgets(5));
      final radio = find.byKey(const ValueKey('select-source-custom-5'));
      await tester.ensureVisible(radio);
      await tester.tap(radio);
      await settleImageWidgets(tester);
      expect(f.sourceSelection.value.preferredId, 'custom-5');
      expect(find.text('编辑'), findsNWidgets(5));
    },
  );
  testWidgets('failed restore disables source selection and can be reloaded', (
    tester,
  ) async {
    final f = NetworkFixture()..sourceSelection.failRead = true;
    await f.mount(tester);
    expect(
      tester
          .widget<IconButton>(
            find.byKey(const ValueKey('select-source-source-2')),
          )
          .onPressed,
      isNull,
    );
    f.sourceSelection.failRead = false;
    await tester.ensureVisible(find.text('重试'));
    await tester.tap(find.text('重试'));
    await settleImageWidgets(tester);
    expect(f.container.read(imageSourceControllerProvider).ready, isTrue);
  });
  testWidgets(
    'custom list and route failure scroll on narrow dark large text',
    (tester) async {
      final f = NetworkFixture(customCount: 5)
        ..preferences.value = const AppPreferences(
          appearance: AppAppearance.dark,
        );
      await f.mount(tester, size: const Size(320, 568), scale: 2);
      report(f, failed: true);
      await tester.pumpAndSettle();
      for (final key in [
        'select-source-custom-1',
        'select-source-custom-5',
        'network-reload-images',
        'network-quality-control',
      ]) {
        await tester.ensureVisible(find.byKey(ValueKey(key)));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: key);
      }
    },
  );
}

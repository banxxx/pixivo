import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/features/settings/application/app_preferences_provider.dart';
import 'package:pixivo/features/settings/application/image_probe_controller.dart';
import 'package:pixivo/features/settings/domain/app_preferences.dart';
import 'package:pixivo/features/settings/domain/image_source_probe.dart';
import 'package:pixivo/shared/widgets/app_switch.dart';

import '../../support/network_fakes.dart';
import '../../support/image_loading.dart';

void main() {
  testWidgets(
    'unconfigured production state never invents sources, latency or fallback',
    (tester) async {
      final f = NetworkFixture(configured: false);
      await f.mount(tester);
      expect(find.text('内置镜像尚未配置'), findsOneWidget);
      expect(find.text('Pixiv 官方图片源'), findsOneWidget);
      expect(find.textContaining('180'), findsNothing);
      expect(f.probes.requests, isEmpty);
      expect(
        tester
            .widget<TextButton>(
              find.byKey(const ValueKey('network-probe-action')),
            )
            .onPressed,
        isNull,
      );
      final switches = tester
          .widgetList<AppSwitch>(find.byType(AppSwitch))
          .toList();
      expect(switches.first.value, isFalse);
      expect(switches.first.onChanged, isNotNull);
    },
  );

  testWidgets(
    'three quality options save and retry changes only its latest field',
    (tester) async {
      final f = NetworkFixture(configured: false);
      await f.mount(tester);
      for (final entry in {
        '自适应': ListImageQuality.adaptive,
        '高清': ListImageQuality.large,
      }.entries) {
        await tester.tap(find.widgetWithText(TextButton, entry.key));
        await settleImageWidgets(tester);
        expect(f.preferences.value.listQuality, entry.value);
      }
      f.preferences.fail = true;
      await tester.tap(find.widgetWithText(TextButton, '标准'));
      await settleImageWidgets(tester);
      expect(f.preferences.value.listQuality, ListImageQuality.large);
      expect(find.text('重试'), findsOneWidget);
      f.preferences.fail = false;
      await f.container
          .read(appPreferencesProvider.notifier)
          .update(f.preferences.value.copyWith(cellularPreload: true));
      await tester.pump();
      await tester.tap(find.text('重试'));
      await settleImageWidgets(tester);
      expect(f.preferences.value.listQuality, ListImageQuality.medium);
      expect(f.preferences.value.cellularPreload, isTrue);
      expect(find.text('重试'), findsNothing);
    },
  );

  testWidgets(
    'mobile detection is explicit, cancellable and independent of preferences',
    (tester) async {
      final f = NetworkFixture(
        network: const ProbeNetwork(connection: ProbeConnection.cellular),
      )..probes.immediate = false;
      await f.mount(tester);
      expect(find.text('移动网络 · 等待手动检测'), findsOneWidget);
      await tester.tap(find.text('立即检测'));
      await tester.pump();
      expect(find.text('取消检测'), findsOneWidget);
      await tester.ensureVisible(find.text('高清'));
      await tester.tap(find.text('高清'));
      await settleImageWidgets(tester);
      expect(f.preferences.value.listQuality, ListImageQuality.large);
      await tester.ensureVisible(find.text('取消检测'));
      await tester.tap(find.text('取消检测'));
      await tester.pump();
      expect(f.container.read(imageProbeControllerProvider).running, isFalse);
      expect(find.textContaining('检测未完成'), findsNWidgets(3));
    },
  );

  testWidgets('page cover and app background cancel current batch', (
    tester,
  ) async {
    final f = NetworkFixture()..probes.immediate = false;
    await f.mount(tester);
    final navigator = tester.state<NavigatorState>(find.byType(Navigator));
    navigator.pushNamed('/covered');
    await tester.pumpAndSettle();
    expect(f.container.read(imageProbeControllerProvider).running, isFalse);
    navigator.pop();
    await tester.pumpAndSettle();
    expect(f.container.read(imageProbeControllerProvider).running, isTrue);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await tester.pump();
    expect(f.container.read(imageProbeControllerProvider).running, isFalse);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();
    expect(f.container.read(imageProbeControllerProvider).running, isTrue);
  });

  testWidgets('restore failure disables writes and reload recovers', (
    tester,
  ) async {
    final f = NetworkFixture(configured: false)..preferences.failRead = true;
    await f.mount(tester);
    final high = tester.widget<TextButton>(
      find.widgetWithText(TextButton, '高清'),
    );
    expect(high.onPressed, isNull);
    f.preferences.failRead = false;
    await tester.ensureVisible(find.text('重新读取'));
    await tester.tap(find.text('重新读取'));
    await settleImageWidgets(tester);
    expect(f.container.read(appPreferencesProvider).restoreFailed, isFalse);
  });

  testWidgets(
    'narrow dark large text scrolls without overflow, reduced motion is explained',
    (tester) async {
      final f = NetworkFixture()
        ..preferences.value = const AppPreferences(
          appearance: AppAppearance.dark,
          motion: MotionPreference.reduce,
        );
      await f.mount(tester, size: const Size(320, 568), scale: 2);
      for (final key in [
        'network-quality-control',
        'cellular-preload-setting',
        'network-autoplay-control',
      ]) {
        await tester.ensureVisible(find.byKey(ValueKey(key)));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: key);
      }
      await tester.ensureVisible(find.text('减少动态效果已开启，动图不会自动播放。'));
      expect(tester.takeException(), isNull);
    },
  );
}

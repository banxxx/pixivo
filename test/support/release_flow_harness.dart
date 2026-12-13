import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/app/theme/app_theme.dart';
import 'package:pixivo/core/network/cancellation_signal.dart';
import 'package:pixivo/features/settings/application/about_providers.dart';
import 'package:pixivo/features/settings/domain/app_info.dart';
import 'package:pixivo/features/settings/domain/app_release.dart';
import 'package:pixivo/features/settings/presentation/about_page.dart';
import 'package:pixivo/features/settings/presentation/release_update_dialog.dart';
import 'package:pixivo/l10n/generated/app_localizations.dart';
import 'package:pixivo/shared/widgets/app_modal.dart';

import 'image_loading.dart';

AppRelease flowRelease({int patch = 0}) => AppRelease(
  tag: 'v0.3.$patch',
  version: ReleaseVersion(0, 3, patch),
  url: Uri.https('github.com', '/banxxx/pixivo/releases/tag/v0.3.$patch'),
  notes: '- 新增漫画双页阅读与 RTL 方向\n- 优化长图加载与内存占用\n- 修复收藏标签同步与动图导出\n- 合成第四项说明',
  publishedAt: DateTime.utc(2026, 12, 1),
  androidPackageBytes: 19503514,
);

class FlowReleaseRepository implements ReleaseRepository {
  final signals = <CancellationSignal>[];
  Completer<AppRelease?>? pending;
  bool fail = false;
  AppRelease? value = flowRelease();
  @override
  Future<AppRelease?> latest(CancellationSignal signal) async {
    signals.add(signal);
    if (fail) throw StateError('Synthetic release failure');
    return pending?.future ?? value;
  }
}

class FlowLauncher {
  final links = <Uri>[];
  Completer<bool>? pending;
  bool result = true;
  late final Future<bool> Function(Uri) launch = _launch;
  Future<bool> _launch(Uri uri) async {
    links.add(uri);
    return pending?.future ?? result;
  }
}

class ReleaseFlowHarness {
  ReleaseFlowHarness() {
    container = ProviderContainer(
      overrides: [
        releaseRepositoryProvider.overrideWith((_) => repository),
        externalLinkLauncherProvider.overrideWith((_) => launcher.launch),
        appBuildInfoProvider.overrideWith((_) async => installed),
      ],
    );
    container.listen(releaseCheckProvider, (_, _) {});
  }
  var repository = FlowReleaseRepository();
  var launcher = FlowLauncher();
  var installed = const AppBuildInfo('0.2.0', '24');
  final navigator = GlobalKey<NavigatorState>();
  final boundary = GlobalKey();
  final dark = ValueNotifier(false);
  final dialogRelease = ValueNotifier(flowRelease());
  late final ProviderContainer container;
  late GoRouter router;
  ReleaseCheckController get controller =>
      container.read(releaseCheckProvider.notifier);
  ReleaseCheckState get state => container.read(releaseCheckProvider);
  void replaceRepository() {
    repository = FlowReleaseRepository();
    container.invalidate(releaseRepositoryProvider);
  }

  void replaceLauncher() {
    launcher = FlowLauncher();
    container.invalidate(externalLinkLauncherProvider);
  }

  void replaceInstalled() {
    installed = const AppBuildInfo('0.4.0', '40');
    container.invalidate(appBuildInfoProvider);
  }

  void viewport(WidgetTester tester, Size size, {double scale = 1}) {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = size;
    tester.view.padding = const FakeViewPadding(top: 44, bottom: 34);
    tester.view.viewPadding = const FakeViewPadding(top: 44, bottom: 34);
    tester.platformDispatcher.textScaleFactorTestValue = scale;
  }

  Future<void> mount(WidgetTester tester, {String page = 'update'}) async {
    viewport(tester, const Size(390, 844));
    router = GoRouter(
      navigatorKey: navigator,
      initialLocation: '/settings/$page',
      routes: [
        GoRoute(
          path: '/settings',
          builder: (_, _) => const Scaffold(body: Text('合成设置页')),
          routes: [
            GoRoute(path: 'about', builder: (_, _) => const AboutPage()),
            GoRoute(path: 'update', builder: (_, _) => const UpdatePage()),
          ],
        ),
      ],
    );
    addTearDown(() async {
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
      router.dispose();
      container.dispose();
      dark.dispose();
      dialogRelease.dispose();
      tester.view.reset();
      tester.platformDispatcher.clearTextScaleFactorTestValue();
    });
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: RepaintBoundary(
          key: boundary,
          child: ValueListenableBuilder(
            valueListenable: dark,
            builder: (context, isDark, _) => MaterialApp.router(
              routerConfig: router,
              debugShowCheckedModeBanner: false,
              theme: (isDark ? AppTheme.dark : AppTheme.light).copyWith(
                platform: TargetPlatform.android,
              ),
              locale: const Locale('zh', 'CN'),
              localizationsDelegates: [
                AppLocalizations.delegate,
                ...GlobalMaterialLocalizations.delegates,
              ],
              supportedLocales: const [Locale('zh', 'CN')],
            ),
          ),
        ),
      ),
    );
    await settleImageWidgets(tester);
  }

  Future<void> tap(WidgetTester t, Finder f) async {
    await t.ensureVisible(f);
    await t.pumpAndSettle();
    expect(f.hitTestable(), findsOneWidget);
    await t.tap(f);
    await settleImageWidgets(t);
  }

  VoidCallback check(WidgetTester t) => t
      .widget<FilledButton>(find.widgetWithText(FilledButton, '检查更新'))
      .onPressed!;
  VoidCallback confirm(WidgetTester t) => t
      .widget<FilledButton>(find.byKey(const ValueKey('release-confirm')))
      .onPressed!;
  Future<void> showDialog(WidgetTester t) async {
    showAppDialog<void>(
      context: navigator.currentContext!,
      useSafeArea: false,
      builder: (_) => ValueListenableBuilder(
        valueListenable: dialogRelease,
        builder: (_, release, _) => ReleaseUpdateDialog(release: release),
      ),
    );
    await settleImageWidgets(t);
  }

  Future<void> cover(WidgetTester t) async {
    navigator.currentState!.push(
      MaterialPageRoute<void>(
        builder: (_) => const Scaffold(body: Text('合成覆盖页')),
      ),
    );
    await t.pumpAndSettle();
  }

  Future<void> uncover(WidgetTester t) async {
    navigator.currentState!.pop();
    await t.pumpAndSettle();
  }
}

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/app/theme/app_theme.dart';
import 'package:pixivo/features/settings/application/app_preferences_provider.dart';
import 'package:pixivo/features/settings/application/image_probe_controller.dart';
import 'package:pixivo/features/settings/application/image_source_controller.dart';
import 'package:pixivo/features/settings/domain/app_preferences.dart';
import 'package:pixivo/features/settings/domain/image_source_probe.dart';
import 'package:pixivo/features/settings/presentation/network_settings_page.dart';
import 'package:pixivo/l10n/generated/app_localizations.dart';
import 'package:pixivo/shared/widgets/app_notice.dart';
import 'package:pixivo/shared/widgets/app_segmented_control.dart';
import 'package:pixivo/shared/widgets/app_switch.dart';

import 'image_loading.dart';
import 'network_fakes.dart';
import 'source_fakes.dart';

class NetworkPreferencesMemory implements AppPreferencesRepository {
  AppPreferences value = const AppPreferences();
  bool failRead = false, failWrite = false;
  Completer<void>? readGate, writeGate;
  final writes = <AppPreferences>[];

  @override
  Future<AppPreferences> read() async {
    await readGate?.future;
    if (failRead) throw StateError('synthetic read failure');
    return value;
  }

  @override
  Future<void> write(AppPreferences next) async {
    writes.add(next);
    final fail = failWrite;
    await writeGate?.future;
    if (fail) throw StateError('synthetic write failure');
    value = next;
  }
}

class NetworkSaveHarness {
  var repo = NetworkPreferencesMemory();
  final boundary = GlobalKey();
  final navigator = GlobalKey<NavigatorState>();
  final dark = ValueNotifier(false);
  final probes = SyntheticImageProbes();
  final selection = MemorySourceSelection();
  final changes = StreamController<ProbeNetwork>.broadcast();
  var network = const ProbeNetwork(connection: ProbeConnection.cellular);
  late final ProviderContainer container;

  void replace(NetworkPreferencesMemory next) {
    repo = next;
    container.invalidate(appPreferencesRepositoryProvider);
  }

  void viewport(WidgetTester tester, Size size, {double scale = 1}) {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = size;
    tester.view.padding = const FakeViewPadding(top: 44, bottom: 34);
    tester.view.viewPadding = const FakeViewPadding(top: 44, bottom: 34);
    tester.platformDispatcher.textScaleFactorTestValue = scale;
  }

  Future<void> mount(
    WidgetTester tester, {
    Size size = const Size(390, 1098),
    double scale = 1,
  }) async {
    viewport(tester, size, scale: scale);
    container = ProviderContainer(
      overrides: [
        appPreferencesRepositoryProvider.overrideWith((_) => repo),
        imageSourceBaseRegistryProvider.overrideWithValue(syntheticSources()),
        imageSourceSelectionRepositoryProvider.overrideWithValue(selection),
        imageProbeCatalogProvider.overrideWithValue(syntheticProbeCatalog()),
        imageProbeTransportProvider.overrideWithValue(probes),
        imageProbeNetworkProvider.overrideWith((_) async* {
          yield network;
          yield* changes.stream;
        }),
        imageProbeClockProvider.overrideWithValue(
          () => DateTime.utc(2026, 12, 12, 4),
        ),
      ],
    );
    addTearDown(() async {
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
      container.dispose();
      dark.dispose();
      await changes.close();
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
            builder: (context, isDark, _) => MaterialApp(
              navigatorKey: navigator,
              debugShowCheckedModeBanner: false,
              theme: isDark ? AppTheme.dark : AppTheme.light,
              locale: const Locale('zh', 'CN'),
              localizationsDelegates: [
                AppLocalizations.delegate,
                ...GlobalMaterialLocalizations.delegates,
              ],
              supportedLocales: const [Locale('zh', 'CN')],
              initialRoute: '/network',
              routes: {
                '/': (_) => const Scaffold(body: Text('合成起始页')),
                '/network': (_) => const NetworkSettingsPage(),
                '/covered': (_) => const Scaffold(body: Text('合成覆盖页')),
              },
            ),
          ),
        ),
      ),
    );
    await settleImageWidgets(tester);
  }

  AppSegmentedControl<ListImageQuality> quality(WidgetTester tester) =>
      tester.widget(find.byKey(const ValueKey('network-quality-control')));
  AppSegmentedControl<AnimationAutoplay> autoplay(WidgetTester tester) =>
      tester.widget(find.byKey(const ValueKey('network-autoplay-control')));
  AppSwitch preload(WidgetTester tester) => tester.widget(
    find.descendant(
      of: find.byKey(const ValueKey('cellular-preload-setting')),
      matching: find.byType(AppSwitch),
    ),
  );
  VoidCallback retry(WidgetTester tester) =>
      tester.widget<AppNotice>(find.byType(AppNotice)).onAction!;

  Future<void> chooseHigh(WidgetTester tester) async {
    quality(tester).onChanged!(ListImageQuality.large);
    await tester.pump();
    await tester.pump();
  }
}

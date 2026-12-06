import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/app/theme/app_theme.dart';
import 'package:pixivo/features/settings/application/app_preferences_provider.dart';
import 'package:pixivo/features/settings/application/image_probe_controller.dart';
import 'package:pixivo/features/settings/domain/app_preferences.dart';
import 'package:pixivo/features/settings/domain/image_source_probe.dart';
import 'package:pixivo/features/settings/presentation/network_settings_page.dart';
import 'package:pixivo/l10n/generated/app_localizations.dart';

import 'appearance_fakes.dart' show AppearancePreferences;
import 'image_loading.dart';
import 'source_fakes.dart';

import 'package:pixivo/core/images/image_source.dart';
import 'package:pixivo/features/settings/application/image_source_controller.dart';

ImageProbeCatalog syntheticProbeCatalog({String revision = 'synthetic-v1'}) =>
    ImageProbeCatalog(
      revision: revision,
      sources: [
        for (var i = 1; i <= 3; i++)
          BuiltInImageProbe(
            id: 'source-$i',
            label: '内置镜像 $i',
            uri: Uri.https('source-$i.example.invalid', '/public-fixture.png'),
          ),
      ],
    );

class SyntheticImageProbes implements ImageProbeTransport {
  final requests = <String>[];
  final pending = <String, Completer<ImageProbeResult>>{};
  final cancellations = <ImageProbeCancellation>[];
  bool immediate = true, fail = false;
  bool allTimeouts = false;
  int active = 0, maximumActive = 0;
  @override
  Future<ImageProbeResult> probe(
    BuiltInImageProbe source,
    ImageProbeCancellation cancellation,
  ) async {
    requests.add(source.id);
    cancellations.add(cancellation);
    active++;
    if (active > maximumActive) maximumActive = active;
    try {
      if (fail) throw StateError('synthetic');
      if (!immediate) {
        return await (pending[source.id] = Completer<ImageProbeResult>())
            .future;
      }
      return allTimeouts || source.id == 'source-3'
          ? const ImageProbeResult(ImageProbeStatus.timeout)
          : ImageProbeResult(
              ImageProbeStatus.available,
              elapsed: Duration(
                milliseconds: source.id == 'source-1' ? 180 : 260,
              ),
            );
    } finally {
      active--;
    }
  }
}

class NetworkFixture {
  NetworkFixture({
    this.configured = true,
    this.customCount = 0,
    this.network = const ProbeNetwork(
      connection: ProbeConnection.wifi,
      metered: false,
      generation: 1,
    ),
  });
  final bool configured;
  final int customCount;
  late ImageSourceRegistry sourceRegistry = configured
      ? syntheticSources(customs: customCount)
      : ImageSourceRegistry.official();
  late final sourceSelection = MemorySourceSelection(
    configured
        ? const ImageSourceSelection(preferredId: 'source-1', automatic: true)
        : const ImageSourceSelection(),
  );
  final preferences = AppearancePreferences();
  final probes = SyntheticImageProbes();
  final changes = StreamController<ProbeNetwork>.broadcast();
  late ImageProbeCatalog catalog = configured
      ? syntheticProbeCatalog()
      : ImageProbeCatalog(revision: 'unconfigured');
  ProbeNetwork network;
  DateTime now = DateTime.utc(2026, 12, 6, 12);
  late final container = ProviderContainer(
    overrides: [
      imageSourceBaseRegistryProvider.overrideWith((_) => sourceRegistry),
      imageSourceSelectionRepositoryProvider.overrideWithValue(sourceSelection),
      appPreferencesRepositoryProvider.overrideWithValue(preferences),
      imageProbeCatalogProvider.overrideWith((_) => catalog),
      imageProbeTransportProvider.overrideWithValue(probes),
      imageProbeNetworkProvider.overrideWith((_) async* {
        yield network;
        yield* changes.stream;
      }),
      imageProbeClockProvider.overrideWithValue(() => now),
    ],
  );

  void changeNetwork(ProbeNetwork value) {
    network = value;
    changes.add(value);
  }

  Widget app({GlobalKey? boundary}) => UncontrolledProviderScope(
    container: container,
    child: RepaintBoundary(
      key: boundary,
      child: Consumer(
        builder: (context, ref, _) {
          final p = ref.watch(appPreferencesProvider).value;
          return MaterialApp(
            debugShowCheckedModeBanner: false,
            theme: AppTheme.light,
            darkTheme: AppTheme.dark,
            themeMode: p.appearance == AppAppearance.dark
                ? ThemeMode.dark
                : ThemeMode.light,
            locale: const Locale('zh', 'CN'),
            localizationsDelegates: [
              AppLocalizations.delegate,
              ...GlobalMaterialLocalizations.delegates,
            ],
            supportedLocales: const [Locale('zh', 'CN')],
            initialRoute: '/network',
            routes: {
              '/': (_) => const Scaffold(),
              '/network': (_) => const NetworkSettingsPage(),
              '/covered': (_) => const Scaffold(body: Text('合成覆盖页')),
            },
          );
        },
      ),
    ),
  );

  Future<void> mount(
    WidgetTester tester, {
    Size size = const Size(390, 1098),
    double scale = 1,
  }) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = size;
    tester.platformDispatcher.textScaleFactorTestValue = scale;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    addTearDown(() async {
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
      container.dispose();
      await changes.close();
    });
    await tester.pumpWidget(app());
    await settleImageWidgets(tester);
  }
}

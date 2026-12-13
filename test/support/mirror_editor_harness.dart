import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/app/theme/app_theme.dart';
import 'package:pixivo/core/images/image_source.dart';
import 'package:pixivo/features/settings/application/image_probe_controller.dart';
import 'package:pixivo/features/settings/application/image_source_controller.dart';
import 'package:pixivo/features/settings/application/image_source_editor_controller.dart';
import 'package:pixivo/features/settings/domain/image_source_probe.dart';
import 'package:pixivo/features/settings/domain/image_source_repository.dart';
import 'package:pixivo/features/settings/presentation/image_source_editor_page.dart';
import 'package:pixivo/l10n/generated/app_localizations.dart';

import 'editor_fakes.dart';
import 'image_loading.dart';
import 'source_fakes.dart';

class MirrorConfigurationMemory extends MemorySourceConfiguration {
  MirrorConfigurationMemory({String label = '我的图片源'})
    : super(
        ImageSourceConfiguration(
          sources: [
            ImageSource(
              id: 'custom-1',
              label: label,
              kind: ImageSourceKind.custom,
              mapping: BaseImageMapping('https://custom-1.example.invalid'),
              revision: '1',
              verifiedRevision: '1',
            ),
          ],
          selection: const ImageSourceSelection(
            preferredId: 'custom-1',
            automatic: true,
          ),
        ),
      );
  Completer<void>? readGate;
  @override
  Future<ImageSourceConfiguration> readConfiguration() async {
    await readGate?.future;
    return super.readConfiguration();
  }
}

class MirrorEditorHarness {
  MirrorEditorHarness({this.id = 'custom-1'});
  final String? id;
  var repo = MirrorConfigurationMemory();
  final transport = SyntheticCustomTest();
  final navigator = GlobalKey<NavigatorState>();
  final boundary = GlobalKey();
  final dark = ValueNotifier(false);
  late final ProviderContainer container;
  ImageSourceEditorController get editor =>
      container.read(imageSourceEditorProvider(id).notifier);
  ImageSourceEditorState get state =>
      container.read(imageSourceEditorProvider(id));
  void replace(MirrorConfigurationMemory next) {
    repo = next;
    container.invalidate(imageSourceSelectionRepositoryProvider);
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
    Size size = const Size(390, 1066),
    double scale = 1,
  }) async {
    viewport(tester, size, scale: scale);
    container = ProviderContainer(
      overrides: [
        imageSourceSelectionRepositoryProvider.overrideWith((_) => repo),
        imageSourceBaseRegistryProvider.overrideWithValue(syntheticSources()),
        customImageFixturesProvider.overrideWithValue(
          syntheticCustomFixtures(),
        ),
        customImageTestTransportProvider.overrideWithValue(transport),
        customImageIdProvider.overrideWithValue(() => 'custom-new'),
        imageProbeClockProvider.overrideWithValue(
          () => DateTime.utc(2026, 12, 12, 4),
        ),
        imageProbeNetworkProvider.overrideWith(
          (_) => Stream.value(
            const ProbeNetwork(
              connection: ProbeConnection.wifi,
              generation: 1,
              metered: false,
            ),
          ),
        ),
      ],
    );
    addTearDown(() async {
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
      container.dispose();
      dark.dispose();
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
              initialRoute: '/editor',
              routes: {
                '/': (_) => const Scaffold(body: Text('合成网络页')),
                '/editor': (_) => ImageSourceEditorPage(sourceId: id),
                '/covered': (_) => const Scaffold(body: Text('合成覆盖页')),
              },
            ),
          ),
        ),
      ),
    );
    await settleImageWidgets(tester);
  }

  String field(WidgetTester tester, String key) =>
      tester.widget<TextField>(find.byKey(ValueKey(key))).controller!.text;
  VoidCallback save(WidgetTester tester) => tester
      .widget<FilledButton>(find.byKey(const ValueKey('mirror-save')))
      .onPressed!;
  Future<void> name(WidgetTester tester, String text) async {
    final f = find.byKey(const ValueKey('mirror-name'));
    await tester.ensureVisible(f);
    await tester.pumpAndSettle();
    await tester.enterText(f, text);
    tester.testTextInput.hide();
    await tester.pumpAndSettle();
  }

  Future<void> tap(WidgetTester tester, String key) async {
    final f = find.byKey(ValueKey(key));
    await tester.ensureVisible(f);
    await tester.pumpAndSettle();
    await tester.tap(f);
    await tester.pump();
    await tester.pump();
  }
}

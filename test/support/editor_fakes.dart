import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/app/theme/app_theme.dart';
import 'package:pixivo/core/images/image_source.dart';
import 'package:pixivo/core/images/image_request_config.dart';
import 'package:pixivo/features/settings/application/image_probe_controller.dart';
import 'package:pixivo/features/settings/application/image_source_controller.dart';
import 'package:pixivo/features/settings/application/image_source_editor_controller.dart';
import 'package:pixivo/features/settings/domain/image_source_editor.dart';
import 'package:pixivo/features/settings/domain/image_source_probe.dart';
import 'package:pixivo/features/settings/domain/image_source_repository.dart';
import 'package:pixivo/features/settings/presentation/image_source_editor_page.dart';
import 'package:pixivo/l10n/generated/app_localizations.dart';

import 'source_fakes.dart';

CustomImageFixtures syntheticCustomFixtures({
  String revision = 'synthetic-v1',
}) => CustomImageFixtures(
  revision: revision,
  images: [
    for (final host in ['i.pximg.net', 's.pximg.net'])
      for (final kind in CustomImageFixtureKind.values)
        CustomImageFixture(
          uri: Uri.https(host, '/synthetic/${kind.name}.png'),
          kind: kind,
        ),
  ],
);

class MemorySourceConfiguration implements ImageSourceRequestRepository {
  MemorySourceConfiguration(this.value);
  ImageSourceConfiguration value;
  bool failWrite = false, failRead = false;
  ImageSourceWriteFailure? failWith;
  int writes = 0;
  final requests = <String, ImageRequestConfig>{};
  @override
  Future<ImageRequestConfig?> readRequest(ImageSource source) async {
    if (failRead) throw StateError('synthetic');
    return requests[source.requestId];
  }

  @override
  Future<void> commitWithRequests(
    ImageSourceConfiguration next, {
    required int expectedRevision,
    Map<String, ImageRequestConfig> requests = const {},
  }) async {
    await commit(next, expectedRevision: expectedRevision);
    this.requests.addAll(requests);
    this.requests.removeWhere(
      (id, _) => !next.sources.any((s) => s.requestId == id),
    );
  }

  Completer<void>? gate;
  @override
  Future<ImageSourceConfiguration> readConfiguration() async {
    if (failRead) throw StateError('synthetic');
    return value;
  }

  @override
  Future<ImageSourceSelection> read() async =>
      (await readConfiguration()).selection;
  @override
  Future<void> write(ImageSourceSelection selection) => commit(
    ImageSourceConfiguration(
      revision: value.revision + 1,
      selection: selection,
      sources: value.sources,
    ),
    expectedRevision: value.revision,
  );
  @override
  Future<void> commit(
    ImageSourceConfiguration next, {
    required int expectedRevision,
  }) async {
    writes++;
    await gate?.future;
    if (failWith != null) throw ImageSourceWriteException(failWith!);
    if (failWrite) {
      throw const ImageSourceWriteException(ImageSourceWriteFailure.storage);
    }
    if (expectedRevision != value.revision) {
      throw const ImageSourceWriteException(ImageSourceWriteFailure.conflict);
    }
    value = next;
  }
}

class SyntheticCustomTest implements CustomImageTestTransport {
  ImageRequestConfig? lastRequest;
  int? httpStatus;
  CustomImageTestStatus result = CustomImageTestStatus.passed;
  final cancellations = <ImageProbeCancellation>[];
  Completer<CustomImageTestResult>? gate;
  @override
  Future<CustomImageTestResult> test(
    ImageSource source,
    CustomImageFixtures fixtures,
    ImageProbeCancellation cancellation, {
    ImageRequestConfig? request,
  }) async {
    cancellations.add(cancellation);
    lastRequest = request;
    return gate == null
        ? CustomImageTestResult(result, httpStatus: httpStatus)
        : gate!.future;
  }
}

class EditorFixture {
  EditorFixture({
    this.id,
    int customs = 0,
    this.configured = true,
    bool automatic = true,
    bool selected = false,
  }) {
    final entries = syntheticSources(customs: customs).sources
        .where((s) => s.kind == ImageSourceKind.custom)
        .toList();
    repo = MemorySourceConfiguration(
      ImageSourceConfiguration(
        sources: entries,
        selection: ImageSourceSelection(
          preferredId: selected ? 'custom-1' : 'source-1',
          automatic: automatic,
        ),
      ),
    );
  }
  final String? id;
  final bool configured;
  late final MemorySourceConfiguration repo;
  final transport = SyntheticCustomTest();
  final changes = StreamController<ProbeNetwork>.broadcast();
  DateTime now = DateTime.utc(2026, 12, 6, 12);
  ProbeNetwork network = const ProbeNetwork(
    connection: ProbeConnection.wifi,
    generation: 1,
    metered: false,
  );
  late CustomImageFixtures fixtures = configured
      ? syntheticCustomFixtures()
      : CustomImageFixtures(revision: 'unconfigured');
  late final container = ProviderContainer(
    overrides: [
      imageSourceSelectionRepositoryProvider.overrideWithValue(repo),
      imageSourceBaseRegistryProvider.overrideWithValue(syntheticSources()),
      customImageFixturesProvider.overrideWith((_) => fixtures),
      customImageTestTransportProvider.overrideWithValue(transport),
      customImageIdProvider.overrideWithValue(() => 'custom-new'),
      imageProbeClockProvider.overrideWithValue(() => now),
      imageProbeNetworkProvider.overrideWith((_) async* {
        yield network;
        yield* changes.stream;
      }),
    ],
  );
  ImageSourceEditorController get editor =>
      container.read(imageSourceEditorProvider(id).notifier);
  ImageSourceEditorState get state =>
      container.read(imageSourceEditorProvider(id));
  Future<void> start() async {
    container.read(imageSourceControllerProvider);
    container.listen(imageProbeNetworkProvider, (_, _) {});
    await Future<void>.delayed(Duration.zero);
    container.listen(imageSourceEditorProvider(id), (_, _) {});
    editor.setForeground(true);
  }

  void fill() => editor.update(
    const ImageSourceDraft(
      name: '我的图片源',
      baseAddress: 'https://images.example.com',
    ),
  );
  Future<void> dispose() async {
    container.dispose();
    await changes.close();
  }

  Widget app({GlobalKey? boundary, bool dark = false}) =>
      UncontrolledProviderScope(
        container: container,
        child: RepaintBoundary(
          key: boundary,
          child: MaterialApp(
            debugShowCheckedModeBanner: false,
            theme: dark ? AppTheme.dark : AppTheme.light,
            locale: const Locale('zh', 'CN'),
            localizationsDelegates: [
              AppLocalizations.delegate,
              ...GlobalMaterialLocalizations.delegates,
            ],
            supportedLocales: const [Locale('zh', 'CN')],
            initialRoute: '/editor',
            routes: {
              '/': (_) => const Scaffold(body: Text('synthetic network')),
              '/editor': (_) => ImageSourceEditorPage(sourceId: id),
            },
          ),
        ),
      );
}

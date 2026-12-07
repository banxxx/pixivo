import 'dart:async';
import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:photo_view/photo_view.dart';
import 'package:photo_view/photo_view_gallery.dart';
import 'package:pixivo/app/app.dart';
import 'package:pixivo/app/providers.dart';
import 'package:pixivo/app/router.dart';
import 'package:pixivo/core/errors/app_failure.dart';
import 'package:pixivo/core/network/cancellation_signal.dart';
import 'package:pixivo/core/storage/app_database.dart' hide DownloadPreferences;
import 'package:pixivo/features/artworks/application/artwork_providers.dart';
import 'package:pixivo/features/artworks/data/demo_artwork_repository.dart';
import 'package:pixivo/features/artworks/domain/artist.dart';
import 'package:pixivo/features/artworks/domain/artwork.dart';
import 'package:pixivo/features/artworks/domain/artwork_detail.dart';
import 'package:pixivo/features/artworks/domain/artwork_page.dart';
import 'package:pixivo/features/artworks/domain/image_size.dart';
import 'package:pixivo/features/artworks/domain/image_variants.dart';
import 'package:pixivo/features/downloads/application/download_controller.dart';
import 'package:pixivo/features/downloads/application/download_manager.dart';
import 'package:pixivo/features/downloads/data/drift_download_store.dart';
import 'package:pixivo/features/downloads/data/file_download_files.dart';
import 'package:pixivo/features/downloads/domain/download_models.dart';

import 'image_loading.dart';

const _workId = '987654321';
const _scope = 'synthetic-download-account';

/// Exercises normal routes with temporary files, SQLite and fake system actions.
void registerDownloadFlowTests() {
  testWidgets('save, view, export, restore and delete a local download', (
    tester,
  ) async {
    final directory = await _temporaryDirectory(tester);
    final first = await _mount(tester, directory);
    await tester.tap(find.byKey(const ValueKey('save-original-$_workId')));
    await _wait(
      tester,
      () => first.manager.state.jobs.any((job) => job.isCompleted),
    );
    final job = first.manager.state.jobs.single;
    expect(job.format, DownloadFormat.original);
    expect(job.pages.single.index, 0);
    expect(job.pages.single.byteCount, greaterThan(0));
    final savedPath = job.pages.single.relativePath!;
    expect(savedPath, startsWith('pixivo_downloads/$_scope/'));
    expect(savedPath, endsWith('.webp'));
    expect(first.transport.started, isEmpty);

    await tester.tap(find.text('查看').hitTestable());
    await _settle(tester);
    expect(find.text('下载管理'), findsOneWidget);
    expect(find.text('合成下载作品'), findsOneWidget);
    await tester.tap(find.text('打开'));
    await _wait(
      tester,
      () => find.byType(PhotoViewGallery).evaluate().isNotEmpty,
    );
    expect(find.text('第 1 页 · 1 / 1'), findsOneWidget);
    await tester.tap(find.byTooltip('返回'));
    await _settle(tester);

    await tester.tap(find.byKey(const ValueKey('downloads-edit')));
    await tester.pump();
    await tester.tap(find.byKey(ValueKey('download-select-${job.id}')));
    await tester.pump();
    first.media.denyExport = true;
    await _exportSelection(tester);
    await _wait(
      tester,
      () =>
          find.text('部分图片未保存，请重试保留的选择').evaluate().isNotEmpty &&
          !first.manager.state.isBusy,
    );
    expect(first.media.exported, isEmpty);
    expect(find.text('已选 1 项'), findsOneWidget);
    expect(find.text('部分图片未保存，请重试保留的选择'), findsOneWidget);

    first.media.denyExport = false;
    await _exportSelection(tester);
    await _wait(
      tester,
      () => first.media.exported.length == 1 && !first.manager.state.isBusy,
    );
    expect(first.media.exported.single.scheme, 'file');
    expect(first.manager.state.jobs.single.isCompleted, isTrue);
    await first.close(tester);

    final restored = await _mount(
      tester,
      directory,
      downloads: true,
      offline: true,
    );
    final restoredJob = restored.manager.state.jobs.single;
    expect(restoredJob.id, job.id);
    expect(restoredJob.pages.single.relativePath, savedPath);
    expect(restoredJob.isCompleted, isTrue);
    expect(restored.repository.detailRequests, 0);
    await tester.tap(find.text('打开'));
    await _wait(
      tester,
      () => find.byType(PhotoViewGallery).evaluate().isNotEmpty,
    );
    expect(restored.repository.detailRequests, 0);
    await tester.tap(find.byTooltip('返回'));
    await _settle(tester);
    await tester.tap(find.byKey(const ValueKey('downloads-edit')));
    await tester.pump();
    await tester.tap(find.byKey(ValueKey('download-select-${job.id}')));
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('downloads-delete-selected')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('确认删除'));
    await _wait(
      tester,
      () =>
          restored.manager.state.jobs.isEmpty && !restored.manager.state.isBusy,
    );
    expect(find.text('还没有完成的下载'), findsOneWidget);
    final fileExists = await tester.runAsync(
      () => File.fromUri(directory.uri.resolve(savedPath)).exists(),
    );
    expect(fileExists, isFalse);
    final storedJobs = await tester.runAsync(
      () => restored.store.readJobs(_scope),
    );
    expect(storedJobs, isEmpty);
    expect(tester.takeException(), isNull);
    await restored.close(tester);
  });

  testWidgets('the detail share action supplies only the artwork link inputs', (
    tester,
  ) async {
    final directory = await _temporaryDirectory(tester);
    final scenario = await _mount(tester, directory);
    final share = find.byKey(const ValueKey('share-artwork-$_workId'));
    await tester.scrollUntilVisible(
      share,
      200,
      scrollable: find.byType(Scrollable).first,
      maxScrolls: 10,
    );
    await _settle(tester);
    await tester.tap(share);
    await _settle(tester);
    await tester.tap(find.byKey(const ValueKey('artwork-share-system')));
    await _wait(
      tester,
      () => scenario.media.shared.length == 1 && !scenario.manager.state.isBusy,
    );
    expect(scenario.media.shared.single, (_workId, '合成下载作品'));
    expect(scenario.media.origins.single, isNotNull);
    expect(scenario.media.origins.single!.width, greaterThan(0));
    expect(scenario.manager.state.jobs, isEmpty);
    expect(tester.takeException(), isNull);
    await scenario.close(tester);
  });
}

Future<void> _exportSelection(WidgetTester tester) async {
  await tester.tap(find.byKey(const ValueKey('downloads-export-selected')));
  await tester.pumpAndSettle();
  await tester.tap(find.text('开始保存'));
  await tester.pump();
}

Future<Directory> _temporaryDirectory(WidgetTester tester) async {
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  final directory = (await tester.runAsync(
    () => Directory.systemTemp.createTemp('pixivo-s14-flow-'),
  ))!;
  addTearDown(() async {
    if (await directory.exists()) await directory.delete(recursive: true);
  });
  return directory;
}

Future<_DownloadScenario> _mount(
  WidgetTester tester,
  Directory directory, {
  bool downloads = false,
  bool offline = false,
}) async {
  final components = (await tester.runAsync(() async {
    final database = AppDatabase(
      NativeDatabase(File.fromUri(directory.uri.resolve('downloads.sqlite'))),
    );
    final store = DriftDownloadStore(database);
    final files = FileDownloadFiles(
      rootDirectory: () async => directory,
      scopeDirectory: 'pixivo_downloads/$_scope',
      availableBytes: () async => 1024 * 1024 * 1024,
    );
    final media = _SyntheticMediaActions();
    final transport = _UnusedTransport();
    final manager = DownloadManager(
      scope: _scope,
      store: store,
      transport: transport,
      files: files,
      mediaActions: media,
    );
    await manager.initialize();
    return (
      database: database,
      store: store,
      media: media,
      transport: transport,
      manager: manager,
    );
  }))!;
  final (:database, :store, :media, :transport, :manager) = components;
  final repository = _DownloadArtworkRepository(offline: offline);
  final container = ProviderContainer(
    overrides: [
      artworkRepositoryProvider.overrideWithValue(repository),
      artistRepositoryOverride,
      discoveryRepositoryOverride,
      demoCurrentUserIdOverride,
      downloadManagerProvider.overrideWithValue(manager),
    ],
  );
  container
      .read(appRouterProvider)
      .go(downloads ? '/downloads' : '/artworks/$_workId');
  final scenario = _DownloadScenario(
    container,
    manager,
    database,
    store,
    repository,
    transport,
    media,
  );
  addTearDown(() => scenario.close(tester));
  await tester.pumpWidget(
    UncontrolledProviderScope(container: container, child: const PixivoApp()),
  );
  await _settle(tester);
  return scenario;
}

Future<void> _wait(WidgetTester tester, bool Function() ready) async {
  for (var attempt = 0; attempt < 200 && !ready(); attempt++) {
    await tester.pump(const Duration(milliseconds: 20));
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 10)),
    );
  }
  expect(
    ready(),
    isTrue,
    reason: 'The synthetic download operation did not finish.',
  );
  await _settle(tester);
}

Future<void> _settle(WidgetTester tester) async {
  await tester.pump();
  await tester.runAsync(
    () => Future<void>.delayed(const Duration(milliseconds: 10)),
  );
  await tester.pump();
  await waitForRenderedImages(tester);
  for (final element in find.byType(PhotoView).evaluate()) {
    final provider = (element.widget as PhotoView).imageProvider;
    if (provider != null) {
      await waitForImageProvider(tester, provider, element);
    }
  }
  await tester.pumpAndSettle(
    const Duration(milliseconds: 50),
    EnginePhase.sendSemanticsUpdate,
    const Duration(seconds: 5),
  );
}

final class _DownloadScenario {
  _DownloadScenario(
    this.container,
    this.manager,
    this.database,
    this.store,
    this.repository,
    this.transport,
    this.media,
  );
  final ProviderContainer container;
  final DownloadManager manager;
  final AppDatabase database;
  final DriftDownloadStore store;
  final _DownloadArtworkRepository repository;
  final _UnusedTransport transport;
  final _SyntheticMediaActions media;
  bool _disposed = false;

  Future<void> close(WidgetTester tester) async {
    if (_disposed) return;
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
    var finished = false;
    Object? failure;
    final closing = dispose().then<void>(
      (_) => finished = true,
      onError: (Object error, StackTrace _) {
        failure = error;
        finished = true;
      },
    );
    for (var attempt = 0; attempt < 300 && !finished; attempt++) {
      await tester.pump(const Duration(milliseconds: 20));
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 10)),
      );
    }
    expect(finished, isTrue, reason: 'The synthetic storage did not close.');
    await closing;
    if (failure != null) throw failure!;
  }

  Future<void> dispose() async {
    if (_disposed) return;
    _disposed = true;
    final closing = manager.close();
    container.dispose();
    await closing;
    await database.close();
  }
}

final class _SyntheticMediaActions implements DownloadMediaActions {
  bool denyExport = false;
  final exported = <Uri>[];
  final shared = <(String, String)>[];
  final origins = <ShareOrigin?>[];

  @override
  Future<void> exportImage(Uri file) async {
    if (denyExport) {
      throw const DownloadFailure(DownloadFailureKind.permissionDenied);
    }
    exported.add(file);
  }

  @override
  Future<DownloadShareOutcome> shareArtwork({
    required String artworkId,
    required String title,
    ShareOrigin? origin,
  }) async {
    shared.add((artworkId, title));
    origins.add(origin);
    return DownloadShareOutcome.dismissed;
  }
}

final class _UnusedTransport implements DownloadTransport {
  final _updates = StreamController<TransferUpdate>.broadcast();
  final started = <TransferRequest>[];
  @override
  Stream<TransferUpdate> get updates => _updates.stream;
  @override
  Future<void> initialize() async {}
  @override
  Future<void> configure(DownloadPreferences preferences) async {}
  @override
  Future<bool> start(TransferRequest request) async {
    started.add(request);
    throw const DownloadFailure(DownloadFailureKind.network);
  }

  @override
  Future<bool> pause(String transferId) async => false;
  @override
  Future<bool> resume(String transferId) async => false;
  @override
  Future<void> cancel(String transferId) async {}
  @override
  Future<void> forget(Set<String> transferIds) async {}
  @override
  Future<Map<String, TransferUpdate>> recover(Set<String> transferIds) async =>
      {};
  @override
  Future<void> close() => _updates.close();
}

final class _DownloadArtworkRepository extends DemoArtworkRepository {
  _DownloadArtworkRepository({required this.offline})
    : super(details: [_detail()]);
  final bool offline;
  int detailRequests = 0;

  @override
  Future<ArtworkDetail> getDetail(
    String artworkId, {
    CancellationSignal? cancellation,
  }) {
    detailRequests++;
    if (offline) throw const AppFailure(AppFailureKind.network);
    return super.getDetail(artworkId, cancellation: cancellation);
  }
}

ArtworkDetail _detail() {
  final images = ImageVariants(
    original: Uri.parse('asset:///assets/demo/silver.webp'),
    large: Uri.parse('asset:///assets/demo/silver.webp'),
  );
  return ArtworkDetail(
    artwork: Artwork(
      id: _workId,
      title: '合成下载作品',
      artist: const Artist(id: 'synthetic-artist', name: '合成作者'),
      images: images,
      size: ImageSize(width: 1024, height: 1024),
      pageCount: 1,
    ),
    pages: [
      ArtworkPage(
        index: 0,
        images: images,
        size: ImageSize(width: 1024, height: 1024),
      ),
    ],
  );
}

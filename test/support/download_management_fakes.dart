import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/app/theme/app_theme.dart';
import 'package:pixivo/core/images/image_cache_service_provider.dart';
import 'package:pixivo/features/artworks/application/artwork_account_scope.dart';
import 'package:pixivo/features/downloads/application/download_action_scope.dart';
import 'package:pixivo/features/downloads/application/download_controller.dart';
import 'package:pixivo/features/downloads/application/download_manager.dart';
import 'package:pixivo/features/downloads/domain/download_models.dart';
import 'package:pixivo/features/downloads/presentation/download_settings_page.dart';
import 'package:pixivo/features/downloads/presentation/downloads_page.dart';
import 'package:pixivo/l10n/app_strings.dart';

import 'image_loading.dart';
import 'storage_settings_fakes.dart';
import 'viewer_fakes.dart';

const managementScope = 'synthetic-download-management';
final managementNow = DateTime.utc(2026, 12, 7, 8);

DownloadJob managementJob(
  String id,
  DownloadPageStatus status, {
  int pages = 3,
  int complete = 0,
  bool known = true,
  bool earlier = false,
  DownloadKind kind = DownloadKind.images,
  String? title,
  int image = 0,
}) => DownloadJob(
  id: id,
  artworkId: '990001',
  title: title ?? '合成作品 $id',
  artistName: '合成作者',
  thumbnail: Uri.parse('https://images.example.invalid/$image-preview.png'),
  quality: DownloadQuality.original,
  format: DownloadFormat.original,
  kind: kind,
  createdAt: managementNow.subtract(Duration(days: earlier ? 2 : 0)),
  updatedAt: managementNow,
  pages: List.generate(pages, (i) {
    final done = status == DownloadPageStatus.completed || i < complete;
    return DownloadPage(
      index: i,
      source: Uri.parse('https://images.example.invalid/$id/$i.png'),
      status: done ? DownloadPageStatus.completed : status,
      transferId: '$id-page-$i',
      relativePath: done
          ? 'pixivo_downloads/$managementScope/$id/$i.png'
          : null,
      receivedBytes: done ? 1048576 : 524288,
      byteCount: done ? 1048576 : 0,
      totalBytes: known ? 1048576 : null,
      speedBytesPerSecond:
          known && !done && status == DownloadPageStatus.downloading
          ? 102400
          : null,
      remainingSeconds:
          known && !done && status == DownloadPageStatus.downloading ? 5 : null,
      failure: status == DownloadPageStatus.failed && !done
          ? const DownloadFailure(DownloadFailureKind.network)
          : null,
    );
  }),
);

class ManagementStore extends SyntheticDownloadStore {
  final failJobWrites = <String>{};
  final failRecordDeletes = <String>{};
  @override
  Future<void> deleteJob(String scope, String id) async {
    if (failRecordDeletes.contains(id)) {
      throw const DownloadFailure(DownloadFailureKind.storage);
    }
    await super.deleteJob(scope, id);
  }

  @override
  Future<void> saveJob(String scope, DownloadJob job) async {
    if (failJobWrites.contains(job.id)) {
      throw const DownloadFailure(DownloadFailureKind.storage);
    }
    await super.saveJob(scope, job);
  }
}

class ManagementTransport extends SyntheticStorageTransport {
  final recovered = <String, TransferUpdate>{};
  final pauses = <String>[], resumes = <String>[], cancels = <String>[];
  @override
  Future<Map<String, TransferUpdate>> recover(Set<String> ids) async => {
    for (final id in ids)
      if (recovered.containsKey(id)) id: recovered[id]!,
  };
  @override
  Future<bool> pause(String id) async {
    pauses.add(id);
    return true;
  }

  @override
  Future<bool> resume(String id) async {
    resumes.add(id);
    return true;
  }

  @override
  Future<void> cancel(String id) async {
    cancels.add(id);
  }
}

class ManagementFiles extends SyntheticStorageFiles {
  final failures = <String>{};
  final attempts = <String>[];
  final missingPaths = <String>{};
  final inspected = <String>[], opened = <String>[];
  Completer<void>? openGate;
  @override
  Future<DownloadedFile?> inspect(String path) async {
    inspected.add(path);
    return missingPaths.contains(path) ? null : super.inspect(path);
  }

  @override
  Future<Uri?> fileUri(String path) async {
    opened.add(path);
    await openGate?.future;
    return missingPaths.contains(path) ? null : super.fileUri(path);
  }

  Completer<void>? deleteGate;
  @override
  Future<void> deleteJob(String directory) async {
    attempts.add(directory);
    await deleteGate?.future;
    if (failures.any(directory.endsWith)) {
      throw const DownloadFailure(DownloadFailureKind.storage);
    }
    await super.deleteJob(directory);
  }
}

class ManagementMedia extends ViewerMedia {
  final exported = <Uri>[];
  final failures = <String>{};
  Completer<void>? gate;
  @override
  Future<void> exportImage(Uri file) async {
    await gate?.future;
    if (failures.any((id) => file.path.contains('/$id/'))) {
      throw const DownloadFailure(DownloadFailureKind.permissionDenied);
    }
    exported.add(file);
  }
}

class ManagementCache extends ViewerImages {
  int clears = 0;
  bool failClear = false, failUsage = false;
  Completer<void>? clearGate;
  @override
  Future<int> diskUsageBytes() async {
    if (failUsage) throw StateError('synthetic cache measurement');
    return 2097152;
  }

  @override
  Future<void> dispose() async {
    clears++;
    await clearGate?.future;
    if (failClear) throw StateError('synthetic cache cleanup');
  }
}

class ManagementFixture {
  final extraManagers = <DownloadManager>[];
  final store = ManagementStore(),
      files = ManagementFiles(),
      transport = ManagementTransport(),
      media = ManagementMedia();
  ManagementCache cache = ManagementCache();
  late final manager = DownloadManager(
    scope: managementScope,
    store: store,
    files: files,
    transport: transport,
    mediaActions: media,
    clock: () => managementNow,
  );
  late DownloadManager currentManager = manager;
  late final container = ProviderContainer(
    overrides: [
      downloadManagerProvider.overrideWith((ref) => currentManager),
      artworkAccountScopeProvider.overrideWith(
        (ref) => ref.watch(viewerScopeProvider),
      ),
      downloadDisplayClockProvider.overrideWithValue(() => managementNow),
      imageCacheServiceProvider.overrideWith((ref) => cache),
    ],
  );
  late GoRouter router;

  void seed(List<DownloadJob> jobs) {
    for (final job in jobs) {
      store.jobs[job.id] = job;
      for (final p in job.pages.where((p) => p.isActive)) {
        transport.recovered[p.transferId!] = TransferUpdate(
          id: p.transferId!,
          status: p.status,
          receivedBytes: p.receivedBytes,
          totalBytes: p.totalBytes,
          speedBytesPerSecond: p.speedBytesPerSecond,
          remainingSeconds: p.remainingSeconds,
        );
      }
    }
    files.usedBytes = jobs.fold(
      0,
      (sum, j) =>
          sum +
          j.pages.fold(
            0,
            (bytes, p) =>
                bytes +
                (p.status == DownloadPageStatus.completed
                    ? p.byteCount
                    : p.receivedBytes),
          ),
    );
  }

  Future<void> mount(
    WidgetTester t, {
    String route = '/downloads',
    bool dark = false,
    GlobalKey? captureKey,
    Widget? fixturePage,
  }) async {
    await manager.initialize();
    router = GoRouter(
      initialLocation: route,
      routes: [
        GoRoute(
          path: '/fixture',
          builder: (_, _) => fixturePage ?? const SizedBox.shrink(),
        ),
        GoRoute(
          path: '/discover',
          builder: (_, _) => const Scaffold(body: Text('synthetic discover')),
        ),
        GoRoute(path: '/downloads', builder: (_, _) => const DownloadsPage()),
        GoRoute(
          path: '/settings/downloads',
          builder: (_, _) => const DownloadSettingsPage(),
        ),
        GoRoute(
          path: '/downloads/:id/view',
          builder: (_, state) => Scaffold(
            body: Text('synthetic offline ${state.pathParameters['id']}'),
          ),
        ),
        GoRoute(
          path: '/artworks/:id/ugoira',
          builder: (_, _) => const Scaffold(body: Text('synthetic GIF')),
        ),
        GoRoute(
          path: '/profile',
          builder: (_, _) => const Scaffold(body: Text('synthetic profile')),
        ),
      ],
    );
    await t.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp.router(
          routerConfig: router,
          theme: dark ? AppTheme.dark : AppTheme.light,
          locale: const Locale('zh'),
          debugShowCheckedModeBanner: false,
          localizationsDelegates: [
            AppLocalizations.delegate,
            ...GlobalMaterialLocalizations.delegates,
          ],
          supportedLocales: AppLocalizations.supportedLocales,
          builder: (context, child) =>
              RepaintBoundary(key: captureKey, child: child!),
        ),
      ),
    );
    await settleImageWidgets(t);
  }

  Future<void> dispose(WidgetTester t) async {
    await t.pumpWidget(const SizedBox.shrink());
    await t.pump();
    router.dispose();
    container.dispose();
    var done = false;
    final closing = Future.wait([
      manager.close(),
      for (final extra in extraManagers) extra.close(),
    ]).whenComplete(() => done = true);
    for (var i = 0; i < 40 && !done; i++) {
      await t.pump(const Duration(milliseconds: 1));
      await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 1)),
      );
    }
    expect(done, isTrue);
    await closing;
  }
}

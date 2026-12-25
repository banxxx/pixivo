import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/app/theme/app_theme.dart';
import 'package:pixivo/core/network/cancellation_signal.dart';
import 'package:pixivo/core/images/image_cache_service_provider.dart';
import 'package:pixivo/features/artworks/application/artwork_account_scope.dart';
import 'package:pixivo/features/artworks/application/artwork_providers.dart';
import 'package:pixivo/features/artworks/data/demo_artwork_repository.dart';
import 'package:pixivo/features/artworks/domain/artist.dart';
import 'package:pixivo/features/artworks/domain/artwork.dart';
import 'package:pixivo/features/artworks/domain/artwork_detail.dart';
import 'package:pixivo/features/artworks/domain/artwork_page.dart';
import 'package:pixivo/features/artworks/domain/image_variants.dart';
import 'package:pixivo/features/downloads/application/download_controller.dart';
import 'package:pixivo/features/downloads/application/download_manager.dart';
import 'package:pixivo/features/downloads/domain/download_models.dart';
import 'package:pixivo/features/downloads/presentation/artwork_download_actions.dart';
import 'package:pixivo/features/downloads/presentation/download_options_sheet.dart';
import 'package:pixivo/features/downloads/presentation/download_settings_page.dart';
import 'package:pixivo/features/downloads/presentation/downloads_page.dart';

final _accountProvider = NotifierProvider<_Account, ArtworkAccountScope>(
  _Account.new,
);

void main() {
  testWidgets('missing quality requires explicit choice and keeps JPG', (
    tester,
  ) async {
    DownloadOptions? selected;
    await _mountOptions(
      tester,
      _detail(count: 1, original: false),
      (value) => selected = value,
    );
    expect(find.text('仅 1 页 · 单页作品，无需选择范围'), findsOneWidget);
    expect(find.text('自定义'), findsNothing);
    expect(find.text('原图'), findsNothing);
    expect(
      tester
          .widget<ChoiceChip>(find.widgetWithText(ChoiceChip, 'JPG'))
          .selected,
      isTrue,
    );
    expect(
      find.byKey(const ValueKey('download-missing-quality')),
      findsOneWidget,
    );
    expect(
      tester
          .widget<FilledButton>(find.byKey(const ValueKey('download-confirm')))
          .onPressed,
      isNull,
    );
    await tester.tap(find.widgetWithText(ChoiceChip, '大图'));
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('download-confirm')));
    await tester.pumpAndSettle();
    expect(selected?.quality, DownloadQuality.large);
    expect(selected?.format, DownloadFormat.jpeg);
    expect(selected?.fromPage, 0);
    expect(selected?.toPage, 0);
  });

  testWidgets('custom range validates endpoints and preserves its values', (
    tester,
  ) async {
    DownloadOptions? selected;
    await _mountOptions(tester, _detail(count: 3), (value) => selected = value);
    await tester.tap(find.text('自定义'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('download-from-page')),
      '3',
    );
    await tester.enterText(find.byKey(const ValueKey('download-to-page')), '2');
    await tester.pump();
    expect(
      tester
          .widget<FilledButton>(find.byKey(const ValueKey('download-confirm')))
          .onPressed,
      isNull,
    );
    await tester.enterText(
      find.byKey(const ValueKey('download-from-page')),
      '2',
    );
    await tester.enterText(find.byKey(const ValueKey('download-to-page')), '3');
    await tester.tap(find.text('全部'));
    await tester.pump();
    await tester.tap(find.text('自定义'));
    await tester.pump();
    expect(
      tester
          .widget<TextField>(find.byKey(const ValueKey('download-from-page')))
          .controller!
          .text,
      '2',
    );
    await tester.tap(find.text('PNG'));
    await tester.pump();
    await tester.ensureVisible(find.byKey(const ValueKey('download-confirm')));
    await tester.tap(find.byKey(const ValueKey('download-confirm')));
    await tester.pumpAndSettle();
    expect(selected?.fromPage, 1);
    expect(selected?.toPage, 2);
    expect(selected?.format, DownloadFormat.png);
  });

  testWidgets('missing page blocks whole range and current page still works', (
    tester,
  ) async {
    DownloadOptions? selected;
    await _mountOptions(
      tester,
      _detail(count: 3, missing: 1),
      (value) => selected = value,
      currentPage: 2,
    );
    expect(find.textContaining('缺少图片资源'), findsOneWidget);
    expect(
      tester
          .widget<FilledButton>(find.byKey(const ValueKey('download-confirm')))
          .onPressed,
      isNull,
    );
    await tester.tap(find.text('当前页'));
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('download-confirm')));
    await tester.pumpAndSettle();
    expect(selected?.fromPage, 2);
    expect(selected?.toPage, 2);
  });

  testWidgets('tap saves current original and long press opens options', (
    tester,
  ) async {
    final fixture = _Fixture();
    await fixture.mount(
      tester,
      Scaffold(body: ArtworkSaveButton(detail: _detail(), currentPage: 1)),
    );
    await tester.tap(find.byTooltip('保存原图'));
    await tester.pumpAndSettle();
    expect(fixture.manager.state.jobs.single.format, DownloadFormat.original);
    expect(fixture.manager.state.jobs.single.pages.single.index, 1);
    expect(find.text('下载作品'), findsNothing);
    await tester.longPress(find.byTooltip('保存原图'));
    await tester.pumpAndSettle();
    expect(find.text('下载作品'), findsOneWidget);
    expect(find.textContaining('长按“保存原图”打开'), findsOneWidget);
  });

  testWidgets('account change discards an open download choice', (
    tester,
  ) async {
    final fixture = _Fixture();
    final container = await fixture.mount(
      tester,
      Scaffold(body: ArtworkSaveButton(detail: _detail())),
    );
    await tester.longPress(find.byTooltip('保存原图'));
    await tester.pumpAndSettle();
    container.read(_accountProvider.notifier).change();
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('download-confirm')), findsNothing);
    expect(fixture.manager.state.jobs, isEmpty);
  });

  testWidgets('share uses artwork id and an anchored system sheet', (
    tester,
  ) async {
    final fixture = _Fixture();
    await fixture.mount(
      tester,
      Scaffold(body: ArtworkShareButton(detail: _detail())),
    );
    await tester.tap(find.byTooltip('分享'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('artwork-share-system')));
    await tester.pumpAndSettle();
    expect(fixture.media.shared, ['synthetic-work']);
    expect(fixture.media.origin?.width, greaterThan(0));
    expect(tester.takeException(), isNull);
  });

  testWidgets('downloads default to active and settings update preferences', (
    tester,
  ) async {
    final fixture = _Fixture();
    fixture.store.jobs['paused'] = _job('paused', DownloadPageStatus.paused);
    fixture.store.jobs['completed'] = _job(
      'completed',
      DownloadPageStatus.completed,
    );
    await fixture.mount(tester, const DownloadsPage());
    expect(find.text('作品 paused'), findsOneWidget);
    expect(find.text('作品 completed'), findsNothing);
    await tester.tap(find.byTooltip('下载设置'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('downloads-wifi-only')));
    await tester.pumpAndSettle();
    expect(fixture.manager.state.preferences.wifiOnly, isTrue);
    await tester.tap(
      find.descendant(
        of: find.byKey(const ValueKey('downloads-concurrent')),
        matching: find.text('4'),
      ),
    );
    await tester.pumpAndSettle();
    expect(fixture.manager.state.preferences.maxConcurrent, 4);
  });

  testWidgets('delete confirms and preserves failed selections', (
    tester,
  ) async {
    final fixture = _Fixture();
    fixture.store.jobs['completed'] = _job(
      'completed',
      DownloadPageStatus.completed,
    );
    fixture.files.failDelete = true;
    await fixture.mount(tester, const DownloadsPage());
    await tester.tap(find.text('编辑'));
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('download-select-completed')));
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('downloads-delete-selected')));
    await tester.pumpAndSettle();
    expect(find.textContaining('相册副本不受影响'), findsOneWidget);
    expect(fixture.store.jobs, hasLength(1));
    await tester.tap(find.text('确认删除'));
    await tester.pumpAndSettle();
    expect(find.text('已选 1 项'), findsOneWidget);
    expect(fixture.store.jobs, hasLength(1));
    fixture.files.failDelete = false;
    await tester.tap(find.byKey(const ValueKey('downloads-delete-selected')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('确认删除'));
    await tester.pumpAndSettle();
    expect(fixture.store.jobs, isEmpty);
    expect(find.text('还没有下载任务'), findsOneWidget);
  });

  testWidgets('album export requires the explicit add-photos action', (
    tester,
  ) async {
    final fixture = _Fixture();
    fixture.store.jobs['completed'] = _job(
      'completed',
      DownloadPageStatus.completed,
    );
    await fixture.mount(tester, const DownloadsPage());
    await tester.tap(find.text('编辑'));
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('download-select-completed')));
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('downloads-export-selected')));
    await tester.pumpAndSettle();
    expect(fixture.media.exported, isEmpty);
    expect(find.textContaining('系统可能请求'), findsOneWidget);
    await tester.tap(find.text('开始保存'));
    await tester.pumpAndSettle();
    expect(fixture.media.exported, hasLength(1));
    expect(fixture.store.jobs, hasLength(1));
  });

  testWidgets(
    'image cache cleanup keeps private downloads and reports failure',
    (tester) async {
      final fixture = _Fixture();
      fixture.store.jobs['completed'] = _job(
        'completed',
        DownloadPageStatus.completed,
      );
      var attempts = 0;
      await fixture.mount(
        tester,
        const DownloadsPage(),
        clearImageCache: () async {
          attempts++;
          throw const DownloadFailure(DownloadFailureKind.storage);
        },
      );
      await tester.tap(find.text('清理'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('cleanup-images')));
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey('cleanup-confirm')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('确认清理'));
      await tester.pumpAndSettle();
      expect(attempts, 1);
      expect(fixture.store.jobs, hasLength(1));
      expect(find.text('图片缓存未清理，可单独重试。'), findsOneWidget);
    },
  );

  testWidgets('large text download settings remain scrollable', (tester) async {
    final fixture = _Fixture();
    await fixture.mount(
      tester,
      MediaQuery(
        data: const MediaQueryData(textScaler: TextScaler.linear(2)),
        child: const DownloadSettingsPage(),
      ),
      width: 320,
    );
    await tester.scrollUntilVisible(
      find.text('应用私有目录'),
      160,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('应用私有目录'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}

Future<void> _mountOptions(
  WidgetTester tester,
  ArtworkDetail detail,
  void Function(DownloadOptions?) result, {
  int currentPage = 0,
}) async {
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(
    ProviderScope(
      child: MaterialApp(
        theme: AppTheme.light,
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () async {
                result(
                  await showDownloadOptions(
                    context,
                    detail: detail,
                    currentPage: currentPage,
                  ),
                );
              },
              child: const Text('打开选项'),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('打开选项'));
  await tester.pumpAndSettle();
}

ArtworkDetail _detail({int count = 2, bool original = true, int? missing}) {
  ImageVariants images(int index) => ImageVariants(
    original: original
        ? Uri.https('images.example.invalid', '/$index.png')
        : null,
    large: Uri.https('images.example.invalid', '/$index-large.jpg'),
  );
  return ArtworkDetail(
    artwork: Artwork(
      id: 'synthetic-work',
      title: '合成下载作品',
      artist: const Artist(name: '合成作者'),
      images: images(0),
      pageCount: count,
    ),
    pages: [
      for (var index = 0; index < count; index++)
        if (index != missing) ArtworkPage(index: index, images: images(index)),
    ],
  );
}

DownloadJob _job(String id, DownloadPageStatus status) => DownloadJob(
  id: id,
  artworkId: 'synthetic-$id',
  title: '作品 $id',
  artistName: '合成作者',
  quality: DownloadQuality.original,
  format: DownloadFormat.original,
  pages: [
    DownloadPage(
      index: 0,
      source: Uri.https('images.example.invalid', '/$id.png'),
      status: status,
      relativePath: status == DownloadPageStatus.completed
          ? 'pixivo_downloads/synthetic/$id/0.png'
          : null,
      byteCount: status == DownloadPageStatus.completed ? 100 : 0,
    ),
  ],
  createdAt: DateTime.utc(2026, 12, 4),
  updatedAt: DateTime.utc(2026, 12, 4),
);

class _Account extends Notifier<ArtworkAccountScope> {
  @override
  ArtworkAccountScope build() =>
      const ArtworkAccountScope(accountScope: 'synthetic-a', accountEpoch: 1);
  void change() => state = const ArtworkAccountScope(
    accountScope: 'synthetic-b',
    accountEpoch: 2,
  );
}

class _Fixture {
  final store = _Store();
  final transport = _Transport();
  final files = _Files();
  final media = _Media();
  late final manager = DownloadManager(
    scope: 'synthetic',
    store: store,
    transport: transport,
    files: files,
    mediaActions: media,
  );

  Future<ProviderContainer> mount(
    WidgetTester tester,
    Widget page, {
    double width = 390,
    Future<void> Function()? clearImageCache,
  }) async {
    tester.view.physicalSize = Size(width, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await manager.initialize();
    final container = ProviderContainer(
      overrides: [
        artworkRepositoryProvider.overrideWithValue(
          DemoArtworkRepository(details: [_detail()]),
        ),
        downloadManagerProvider.overrideWithValue(manager),
        if (clearImageCache != null)
          clearImageCacheProvider.overrideWithValue(clearImageCache),
        artworkAccountScopeProvider.overrideWith(
          (ref) => ref.watch(_accountProvider),
        ),
      ],
    );
    addTearDown(() async {
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
      container.dispose();
      var closed = false;
      final closing = manager.close().whenComplete(() => closed = true);
      for (var turn = 0; turn < 30 && !closed; turn++) {
        await tester.pump(const Duration(milliseconds: 1));
      }
      expect(closed, isTrue, reason: 'Synthetic download manager must close');
      await closing;
    });
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          theme: AppTheme.light,
          locale: const Locale('zh', 'CN'),
          supportedLocales: const [Locale('zh', 'CN')],
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          home: page,
        ),
      ),
    );
    await tester.pumpAndSettle();
    return container;
  }
}

class _Store implements DownloadStore {
  final jobs = <String, DownloadJob>{};
  DownloadPreferences preferences = const DownloadPreferences();
  @override
  Future<List<DownloadJob>> readJobs(String scope) async =>
      jobs.values.toList();
  @override
  Future<void> saveJob(String scope, DownloadJob job) async =>
      jobs[job.id] = job;
  @override
  Future<void> deleteJob(String scope, String id) async => jobs.remove(id);
  @override
  Future<DownloadPreferences> readPreferences(String scope) async =>
      preferences;
  @override
  Future<void> writePreferences(
    String scope,
    DownloadPreferences value,
  ) async => preferences = value;
}

class _Transport implements DownloadTransport {
  final events = StreamController<TransferUpdate>.broadcast();
  @override
  Stream<TransferUpdate> get updates => events.stream;
  @override
  Future<void> initialize() async {}
  @override
  Future<void> configure(DownloadPreferences value) async {}
  @override
  Future<bool> start(TransferRequest request) async => true;
  @override
  Future<bool> pause(String id) async => true;
  @override
  Future<bool> resume(String id) async => true;
  @override
  Future<void> cancel(String id) async {}
  @override
  Future<void> forget(Set<String> ids) async {}
  @override
  Future<Map<String, TransferUpdate>> recover(Set<String> ids) async => {};
  @override
  Future<void> close() async => events.close();
}

class _Files implements DownloadFiles {
  bool failDelete = false;
  @override
  Future<void> prepare(String path) async {}
  @override
  Future<void> copyAsset(
    Uri asset,
    String path, {
    CancellationSignal? cancellation,
  }) async {}
  @override
  Future<DownloadedFile> finish({
    required String partPath,
    required String destinationStem,
    required DownloadFormat format,
    CancellationSignal? cancellation,
  }) async =>
      DownloadedFile(relativePath: '$destinationStem.png', byteCount: 100);
  @override
  Future<DownloadedFile?> inspect(String path) async =>
      DownloadedFile(relativePath: path, byteCount: 100);
  @override
  Future<Uri?> fileUri(String path) async => Uri.file('/synthetic/$path');
  @override
  Future<void> deleteFiles(List<String> paths) async {}
  @override
  Future<void> deleteJob(String path) async {
    if (failDelete) throw const DownloadFailure(DownloadFailureKind.storage);
  }

  @override
  Future<DownloadStorageUsage> usage(String path) async =>
      const DownloadStorageUsage(usedBytes: 100, availableBytes: 100000);
}

class _Media implements DownloadMediaActions {
  final exported = <Uri>[];
  final shared = <String>[];
  ShareOrigin? origin;
  @override
  Future<void> exportImage(Uri file) async => exported.add(file);
  @override
  Future<DownloadShareOutcome> shareArtwork({
    required String artworkId,
    required String title,
    ShareOrigin? origin,
  }) async {
    shared.add(artworkId);
    this.origin = origin;
    return DownloadShareOutcome.shared;
  }
}

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/app/theme/app_theme.dart';
import 'package:pixivo/features/artworks/application/artwork_account_scope.dart';
import 'package:pixivo/features/artworks/domain/artist.dart';
import 'package:pixivo/features/artworks/domain/artwork.dart';
import 'package:pixivo/features/artworks/domain/artwork_detail.dart';
import 'package:pixivo/features/artworks/domain/image_variants.dart';
import 'package:pixivo/features/downloads/application/download_controller.dart';
import 'package:pixivo/features/downloads/domain/download_models.dart';
import 'package:pixivo/features/settings/application/storage_usage_provider.dart';
import 'package:pixivo/features/settings/presentation/storage_settings_page.dart';
import 'package:pixivo/shared/widgets/app_segmented_control.dart';
import 'package:pixivo/shared/widgets/app_switch.dart';

import '../../support/storage_settings_fakes.dart';

final _account = NotifierProvider<_Account, ArtworkAccountScope>(_Account.new);

class _Account extends Notifier<ArtworkAccountScope> {
  @override
  ArtworkAccountScope build() =>
      const ArtworkAccountScope(accountScope: 'synthetic-a', accountEpoch: 1);
  void change() => state = const ArtworkAccountScope(
    accountScope: 'synthetic-b',
    accountEpoch: 2,
  );
}

ArtworkDetail _detail(String id) => ArtworkDetail(
  artwork: Artwork(
    id: id,
    title: '合成作品',
    artist: const Artist(name: '合成作者'),
    images: ImageVariants(
      original: Uri.https('images.example.invalid', '/$id-original.png'),
      large: Uri.https('images.example.invalid', '/$id-large.png'),
      medium: Uri.https('images.example.invalid', '/$id-medium.png'),
    ),
  ),
);

void main() {
  test('new tasks use confirmed defaults while original and explicit overrides remain stable', () async {
    final f = SyntheticStorageFixture();
    addTearDown(f.manager.close);
    await f.manager.initialize();
    final first = await f.manager.enqueue(_detail('before'));
    await f.manager.setPreferences(
      const DownloadPreferences(quality: DownloadQuality.large),
    );
    final second = await f.manager.enqueue(_detail('after'));
    final third = await f.manager.enqueue(
      _detail('override'),
      quality: DownloadQuality.medium,
    );
    final original = await f.manager.saveOriginal(_detail('original'));
    final jobs = {for (final j in f.manager.state.jobs) j.id: j};
    expect(jobs[first]!.quality, DownloadQuality.original);
    expect(jobs[second]!.quality, DownloadQuality.large);
    expect(jobs[third]!.quality, DownloadQuality.medium);
    expect(jobs[original]!.quality, DownloadQuality.original);
    expect(f.transport.started.map((r) => r.url.path), [
      '/before-original.png',
      '/after-large.png',
      '/override-medium.png',
      '/original-original.png',
    ]);
    f.store.failWrite = true;
    await f.manager.setPreferences(
      const DownloadPreferences(quality: DownloadQuality.medium),
    );
    expect(f.manager.state.preferences.quality, DownloadQuality.large);
    expect(f.transport.preferences.quality, DownloadQuality.large);
  });

  test('failed measurements are unknown and retry restores evidence', () async {
    final f = SyntheticStorageFixture();
    addTearDown(f.manager.close);
    f.files.usedBytes = 4096;
    await f.manager.initialize();
    expect(f.manager.state.usageKnown, isTrue);
    f.files.failUsage = true;
    await f.manager.refresh();
    expect(f.manager.state.usageKnown, isFalse);
    f.files.failUsage = false;
    await f.manager.refresh();
    expect(f.manager.state.usage.usedBytes, 4096);
    expect(f.manager.state.usageKnown, isTrue);
  });

  Future<ProviderContainer> mount(
    WidgetTester tester,
    SyntheticStorageFixture f, {
    bool cacheFailure = false,
    bool large = false,
  }) async {
    await f.manager.initialize();
    tester.view.physicalSize = large
        ? const Size(320, 568)
        : const Size(390, 1100);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = large ? 2 : 1;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final c = ProviderContainer(
      overrides: [
        downloadManagerProvider.overrideWithValue(f.manager),
        artworkAccountScopeProvider.overrideWith((ref) => ref.watch(_account)),
        imageCacheUsageProvider.overrideWith((_) async {
          if (cacheFailure) throw StateError('synthetic');
          return 2048;
        }),
      ],
    );
    addTearDown(() async {
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
      c.dispose();
      var closed = false;
      final close = f.manager.close().whenComplete(() => closed = true);
      for (var i = 0; i < 50 && !closed; i++) {
        await tester.pump(const Duration(milliseconds: 1));
      }
      await close;
    });
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: c,
        child: MaterialApp(
          theme: large ? AppTheme.dark : AppTheme.light,
          home: const StorageSettingsPage(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return c;
  }

  Future<void> choose(WidgetTester tester, String text) async {
    final target = find.widgetWithText(TextButton, text).first;
    await tester.ensureVisible(target);
    await tester.pumpAndSettle();
    await tester.tap(target);
    await tester.pumpAndSettle();
  }

  testWidgets(
    'save failure keeps the confirmed value and retry updates only its field',
    (tester) async {
      final f = SyntheticStorageFixture();
      await mount(tester, f);
      f.store.failWrite = true;
      await choose(tester, '大图');
      expect(find.byKey(const ValueKey('storage-save-error')), findsOneWidget);
      expect(f.manager.state.preferences.quality, DownloadQuality.original);
      f.store.failWrite = false;
      await f.manager.setPreferences(
        f.manager.state.preferences.copyWith(wifiOnly: true),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('重试'));
      await tester.pumpAndSettle();
      expect(f.manager.state.preferences.quality, DownloadQuality.large);
      expect(f.manager.state.preferences.wifiOnly, isTrue);
      expect(find.byKey(const ValueKey('storage-save-error')), findsNothing);
    },
  );

  testWidgets('pending writes do not publish and disable duplicate controls', (
    tester,
  ) async {
    final f = SyntheticStorageFixture();
    await mount(tester, f);
    f.store.writeGate = Completer<void>();
    await tester.tap(find.widgetWithText(TextButton, '大图'));
    await tester.pump();
    expect(f.manager.state.preferences.quality, DownloadQuality.original);
    expect(
      tester
          .widget<AppSegmentedControl<DownloadQuality>>(
            find.byKey(const ValueKey('storage-quality')),
          )
          .onChanged,
      isNull,
    );
    expect(tester.widget<AppSwitch>(find.byType(AppSwitch)).onChanged, isNull);
    f.store.writeGate!.complete();
    await tester.pumpAndSettle();
    expect(f.store.writes, 1);
    expect(f.manager.state.preferences.quality, DownloadQuality.large);
  });

  testWidgets('failed restoration disables controls until explicit reload', (
    tester,
  ) async {
    final f = SyntheticStorageFixture();
    f.store.failRead = true;
    await mount(tester, f);
    expect(find.text('设置读取失败，请重新读取'), findsOneWidget);
    expect(
      tester
          .widget<AppSegmentedControl<DownloadQuality>>(
            find.byKey(const ValueKey('storage-quality')),
          )
          .onChanged,
      isNull,
    );
    f.store.failRead = false;
    await tester.tap(find.text('重新读取'));
    await tester.runAsync(() => Future<void>.delayed(Duration.zero));
    for (var i = 0; i < 20; i++) {
      await tester.pump(const Duration(milliseconds: 10));
    }
    expect(
      f.manager.state.isReady,
      isTrue,
      reason:
          'loading=${f.manager.state.isLoading} busy=${f.manager.state.isBusy} error=${f.manager.state.error}',
    );
    expect(find.byType(LinearProgressIndicator), findsNothing);
    await choose(tester, '中图');
    expect(f.store.preferences.quality, DownloadQuality.medium);
  });

  testWidgets('unknown cache never turns into a fabricated total', (
    tester,
  ) async {
    final f = SyntheticStorageFixture();
    f.files.usedBytes = 1024;
    f.files.availableBytes = null;
    await mount(tester, f, cacheFailure: true);
    expect(find.text('存储统计暂不可用'), findsOneWidget);
    expect(find.text('本机可用 —'), findsOneWidget);
    expect(find.text('图片缓存 —'), findsOneWidget);
    expect(find.text('离线下载 1.0 KB'), findsOneWidget);
  });

  testWidgets('cleanup cancellation and changed account never delete files', (
    tester,
  ) async {
    final f = SyntheticStorageFixture();
    await f.manager.initialize();
    await f.manager.enqueue(_detail('cleanup'));
    final c = await mount(tester, f);
    final row = find.byKey(const ValueKey('storage-clean-downloads'));
    await tester.ensureVisible(row);
    await tester.tap(row);
    await tester.pumpAndSettle();
    await tester.tap(find.text('取消'));
    await tester.pumpAndSettle();
    expect(f.files.deleted, isEmpty);
    await tester.tap(row);
    await tester.pumpAndSettle();
    c.read(_account.notifier).change();
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('downloads-cleanup-sheet')), findsNothing);
    expect(f.files.deleted, isEmpty);
    expect(f.manager.state.jobs, hasLength(1));
  });

  testWidgets('cleanup failure remains retryable and success refreshes usage', (
    tester,
  ) async {
    final f = SyntheticStorageFixture();
    await f.manager.initialize();
    await f.manager.enqueue(_detail('cleanup'));
    await f.manager.pause(f.manager.state.jobs.single.id);
    f.files.usedBytes = 100;
    await f.manager.refresh();
    await mount(tester, f);
    final row = find.byKey(const ValueKey('storage-clean-downloads'));
    await tester.ensureVisible(row);
    await tester.pumpAndSettle();
    f.files.failDelete = true;
    await tester.tap(row);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('cleanup-confirm')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('清除'));
    await tester.pumpAndSettle();
    expect(find.text('部分下载未清理，可重试剩余任务。'), findsOneWidget);
    expect(f.manager.state.jobs, hasLength(1));
    f.files.failDelete = false;
    final retry = find.descendant(
      of: find.byKey(const ValueKey('storage-download-failure')),
      matching: find.byType(TextButton),
    );
    await tester.ensureVisible(retry);
    await tester.tap(retry);
    await tester.pumpAndSettle();
    await tester.tap(find.text('清除'));
    await tester.pumpAndSettle();
    expect(find.text('下载已清理'), findsOneWidget);
    expect(f.manager.state.jobs, isEmpty);
    expect(f.manager.state.usage.usedBytes, 0);
  });

  testWidgets(
    'large text preserves choices and cache access on narrow dark page',
    (tester) async {
      final f = SyntheticStorageFixture();
      await mount(tester, f, large: true);
      await choose(tester, '中图');
      expect(f.store.preferences.quality, DownloadQuality.medium);
      await choose(tester, '4');
      expect(f.store.preferences.maxConcurrent, 4);
      final cache = find.byKey(const ValueKey('storage-cache'));
      await tester.ensureVisible(cache);
      await tester.pumpAndSettle();
      await tester.tap(cache);
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('cache-dialog')), findsOneWidget);
      expect(
        find.byKey(const ValueKey('cache-history-option')),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    },
  );
}

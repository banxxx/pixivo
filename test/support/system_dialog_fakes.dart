import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/app/theme/app_theme.dart';
import 'package:pixivo/core/images/image_cache_service_provider.dart';
import 'package:pixivo/features/artworks/application/artwork_account_scope.dart';
import 'package:pixivo/features/downloads/application/download_controller.dart';
import 'package:pixivo/features/history/application/history_controller.dart';
import 'package:pixivo/features/history/domain/history_entry.dart';
import 'package:pixivo/features/history/domain/history_repository.dart';
import 'package:pixivo/features/settings/application/about_providers.dart';
import 'package:pixivo/features/settings/application/storage_usage_provider.dart';
import 'package:pixivo/features/settings/domain/app_info.dart';
import 'package:pixivo/features/settings/domain/app_release.dart';
import 'package:pixivo/features/settings/presentation/storage_settings_page.dart';
import 'package:pixivo/l10n/app_strings.dart';

import 'artwork_scenarios.dart';
import 'settings_fakes.dart';
import 'storage_settings_fakes.dart';

final dialogAccountProvider =
    NotifierProvider<DialogAccount, ArtworkAccountScope>(DialogAccount.new);

class DialogAccount extends Notifier<ArtworkAccountScope> {
  @override
  ArtworkAccountScope build() =>
      const ArtworkAccountScope(accountScope: 'dialog-a', accountEpoch: 1);
  void change() => state = const ArtworkAccountScope(
    accountScope: 'dialog-b',
    accountEpoch: 2,
  );
}

class DialogHistory implements HistoryRepository {
  final browsing = [
    HistoryEntry(
      artwork: artworkScenarios().first.artwork,
      visitedAt: DateTime.utc(2026, 12, 1),
    ),
  ];
  final searches = [
    SearchHistoryEntry(
      word: '合成搜索',
      kind: SearchHistoryKind.artworks,
      searchedAt: DateTime.utc(2026, 12, 1),
    ),
  ];
  int clears = 0, snapshotClears = 0;
  bool fail = false;
  Completer<void>? gate;
  @override
  Future<HistoryPreferences> readPreferences() async =>
      const HistoryPreferences();
  @override
  Future<void> writePreferences(HistoryPreferences p) async {}
  @override
  Future<List<HistoryEntry>> readBrowsingHistory() async => List.of(browsing);
  @override
  Future<List<SearchHistoryEntry>> readSearchHistory() async =>
      List.of(searches);
  @override
  Future<void> recordArtwork(
    HistoryEntry entry, {
    bool Function()? shouldWrite,
  }) async {}
  @override
  Future<void> recordSearch(
    SearchHistoryEntry entry, {
    bool Function()? shouldWrite,
  }) async {}
  @override
  Future<void> removeArtwork(String id) async {}
  @override
  Future<void> removeSearch(SearchHistoryEntry entry) async {}
  @override
  Future<void> clearBrowsing() async {
    clears++;
    await gate?.future;
    if (fail) throw StateError('Synthetic history failure');
    browsing.clear();
  }

  @override
  Future<void> clearSearches() async => searches.clear();
  @override
  Future<void> clearSnapshots() async => snapshotClears++;
}

AppRelease dialogRelease({String? notes}) => AppRelease(
  tag: 'v0.3.0',
  version: const ReleaseVersion(0, 3, 0),
  url: Uri.https('github.com', '/banxxx/pixivo/releases/tag/v0.3.0'),
  notes: notes ?? '- 新增漫画双页阅读与 RTL 方向\n- 优化长图加载与内存占用\n- 修复收藏标签同步与动图导出',
  publishedAt: DateTime.utc(2026, 12, 1),
  androidPackageBytes: 19503514,
);

/// Every data path is synthetic. No app main, platform storage or real HTTP.
class SystemDialogFixture {
  final history = DialogHistory(), storage = SyntheticStorageFixture();
  final releases = SyntheticReleases()..value = dialogRelease();
  final links = <Uri>[];
  int cacheCalls = 0;
  int? cacheBytes = 1288490189;
  bool failCache = false, launchResult = true;
  Completer<void>? cacheGate;
  Completer<bool>? launchGate;
  late final container = ProviderContainer(
    overrides: [
      artworkAccountScopeProvider.overrideWith(
        (ref) => ref.watch(dialogAccountProvider),
      ),
      historyRepositoryProvider.overrideWithValue(history),
      downloadManagerProvider.overrideWithValue(storage.manager),
      imageCacheUsageProvider.overrideWith((_) async {
        if (cacheBytes == null) {
          throw StateError('Synthetic unknown measurement');
        }
        return cacheBytes!;
      }),
      clearImageCacheProvider.overrideWithValue(() async {
        cacheCalls++;
        await cacheGate?.future;
        if (failCache) throw StateError('Synthetic cache failure');
        cacheBytes = 0;
      }),
      appBuildInfoProvider.overrideWith(
        (_) async => const AppBuildInfo('0.2.0', '1'),
      ),
      releaseRepositoryProvider.overrideWithValue(releases),
      externalLinkLauncherProvider.overrideWithValue((url) async {
        links.add(url);
        return launchGate?.future ?? launchResult;
      }),
    ],
  );
  Widget app({
    Widget home = const StorageSettingsPage(),
    bool dark = false,
    GlobalKey? boundary,
  }) {
    Widget child = UncontrolledProviderScope(
      container: container,
      child: MaterialApp(
        theme: (dark ? AppTheme.dark : AppTheme.light).copyWith(
          platform: TargetPlatform.android,
        ),
        locale: const Locale('zh', 'CN'),
        localizationsDelegates: const [
          AppLocalizations.delegate,
          ...GlobalMaterialLocalizations.delegates,
        ],
        supportedLocales: const [Locale('zh', 'CN')],
        debugShowCheckedModeBanner: false,
        home: home,
      ),
    );
    if (boundary != null) child = RepaintBoundary(key: boundary, child: child);
    return child;
  }

  void dispose() {
    container.dispose();
  }
}

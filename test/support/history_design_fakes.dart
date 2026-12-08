import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/app/theme/app_theme.dart';
import 'package:pixivo/core/errors/app_failure.dart';
import 'package:pixivo/features/artworks/application/artwork_account_scope.dart';
import 'package:pixivo/features/artworks/application/artwork_providers.dart';
import 'package:pixivo/features/artworks/data/demo_artwork_repository.dart';
import 'package:pixivo/features/artworks/domain/artist.dart';
import 'package:pixivo/features/artworks/domain/artwork.dart';
import 'package:pixivo/features/artworks/domain/artwork_detail.dart';
import 'package:pixivo/features/artworks/domain/image_variants.dart';
import 'package:pixivo/features/auth/application/auth_providers.dart';
import 'package:pixivo/features/content_control/application/content_control_providers.dart';
import 'package:pixivo/features/history/application/history_controller.dart';
import 'package:pixivo/features/history/domain/history_entry.dart';
import 'package:pixivo/features/history/domain/history_repository.dart';
import 'package:pixivo/features/history/presentation/history_page.dart';
import 'package:pixivo/l10n/app_strings.dart';

import 'content_fakes.dart';
import 'image_loading.dart';

final historyNow = DateTime(2026, 12, 7, 18, 30);
HistoryEntry historyEntry(int i, {DateTime? time}) => HistoryEntry(
  artwork: Artwork(
    id: 'history-$i',
    title: '合成作品 $i',
    artist: const Artist(id: 'synthetic-history-artist', name: '合成作者'),
    kind: ArtworkKind.illustration,
    isBookmarked: false,
    pageCount: 3,
    images: ImageVariants(
      large: Uri.parse(
        'asset:///assets/demo/${['night', 'pumpkin', 'window', 'silver', 'lace', 'twins', 'window'][i % 7]}.webp',
      ),
    ),
  ),
  visitedAt:
      time ??
      switch (i) {
        0 => DateTime(2026, 12, 7, 14, 32),
        1 => DateTime(2026, 12, 7, 14, 20),
        2 => DateTime(2026, 12, 7, 11, 5),
        3 => DateTime(2026, 12, 6, 21, 18),
        4 => DateTime(2026, 12, 6, 18, 42),
        5 => DateTime(2026, 12, 4, 12),
        6 => DateTime(2026, 12, 1, 10),
        _ => DateTime(2026, 11, 1, 10),
      },
);

class HistoryDesignRepository implements HistoryRepository {
  HistoryDesignRepository({int count = 7})
    : browsing = List.generate(count, historyEntry);
  final List<HistoryEntry> browsing;
  final removed = <String>[], failed = <String>{};
  int clears = 0;
  bool failRead = false, failClear = false, failReadAfterRemove = false;
  Completer<void>? removeGate, readGate;
  HistoryPreferences preferences = const HistoryPreferences();
  @override
  Future<HistoryPreferences> readPreferences() async => preferences;
  @override
  Future<void> writePreferences(HistoryPreferences value) async =>
      preferences = value;
  @override
  Future<List<HistoryEntry>> readBrowsingHistory() async {
    await readGate?.future;
    if (failRead || (failReadAfterRemove && removed.isNotEmpty)) {
      throw const AppFailure(AppFailureKind.storage);
    }
    return List.of(browsing);
  }

  @override
  Future<void> removeArtwork(String id) async {
    removed.add(id);
    await removeGate?.future;
    if (failed.contains(id)) throw const AppFailure(AppFailureKind.storage);
    browsing.removeWhere((e) => e.artwork.id == id);
  }

  @override
  Future<void> clearBrowsing() async {
    clears++;
    if (failClear) throw const AppFailure(AppFailureKind.storage);
    browsing.clear();
  }

  @override
  Future<void> recordArtwork(
    HistoryEntry e, {
    bool Function()? shouldWrite,
  }) async {
    if (!preferences.browsingEnabled || shouldWrite?.call() == false) return;
    browsing.removeWhere((i) => i.artwork.id == e.artwork.id);
    browsing.insert(0, e);
  }

  @override
  Future<List<SearchHistoryEntry>> readSearchHistory() async => const [];
  @override
  Future<void> recordSearch(
    SearchHistoryEntry e, {
    bool Function()? shouldWrite,
  }) async {}
  @override
  Future<void> removeSearch(SearchHistoryEntry e) async {}
  @override
  Future<void> clearSearches() async {}
  @override
  Future<void> clearSnapshots() async {}
}

class HistoryFixture {
  HistoryFixture({HistoryDesignRepository? history})
    : repository = history ?? HistoryDesignRepository();
  HistoryDesignRepository repository;
  final local = SyntheticContentControls();
  int epoch = 0;
  late ProviderContainer container;
  late GoRouter router;
  bool disposed = false;
  Future<void> mount(
    WidgetTester t, {
    bool dark = false,
    double scale = 1,
    Size size = const Size(390, 844),
    GlobalKey? captureKey,
    bool settle = true,
  }) async {
    t.view.physicalSize = size;
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    container = ProviderContainer(
      overrides: [
        historyRepositoryProvider.overrideWith((ref) => repository),
        historyClockProvider.overrideWithValue(() => historyNow),
        artworkAccountScopeProvider.overrideWith(
          (ref) => ArtworkAccountScope(
            accountScope: 'synthetic-history-$epoch',
            accountEpoch: epoch,
          ),
        ),
        currentUserIdProvider.overrideWithValue('synthetic-history'),
        artworkRepositoryProvider.overrideWithValue(
          DemoArtworkRepository(
            accountScope: 'synthetic-history',
            details: [
              for (final e in repository.browsing)
                ArtworkDetail(artwork: e.artwork, pages: const []),
            ],
          ),
        ),
        contentControlsRepositoryProvider.overrideWithValue(local),
      ],
    );
    router = GoRouter(
      initialLocation: '/history',
      routes: [
        GoRoute(path: '/history', builder: (_, _) => const HistoryPage()),
        GoRoute(
          path: '/profile',
          builder: (_, _) => const Scaffold(body: Text('合成个人入口')),
        ),
        GoRoute(
          path: '/settings/history',
          builder: (_, _) => const Scaffold(body: Text('合成历史设置')),
        ),
        GoRoute(
          path: '/artworks/:id',
          builder: (_, s) =>
              Scaffold(body: Text('合成详情 ${s.pathParameters['id']}')),
        ),
      ],
    );
    await t.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp.router(
          debugShowCheckedModeBanner: false,
          theme: dark ? AppTheme.dark : AppTheme.light,
          routerConfig: router,
          locale: const Locale('zh', 'CN'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: const [
            AppLocalizations.delegate,
            ...GlobalMaterialLocalizations.delegates,
          ],
          builder: (context, child) => RepaintBoundary(
            key: captureKey,
            child: MediaQuery(
              data: MediaQuery.of(context).copyWith(
                padding: const EdgeInsets.only(top: 44, bottom: 34),
                viewPadding: const EdgeInsets.only(top: 44, bottom: 34),
                textScaler: TextScaler.linear(scale),
              ),
              child: child!,
            ),
          ),
        ),
      ),
    );
    if (settle) await settleImageWidgets(t);
  }

  void changeAccount() {
    epoch++;
    container.invalidate(artworkAccountScopeProvider);
  }

  void changeRepository(HistoryDesignRepository value) {
    repository = value;
    container.invalidate(historyRepositoryProvider);
  }

  Future<void> dispose(WidgetTester t) async {
    if (disposed) return;
    disposed = true;
    await t.pumpWidget(const SizedBox.shrink());
    await t.pump();
    router.dispose();
    container.dispose();
  }
}

Finder historyKey(String key) => find.byKey(ValueKey(key));
Future<void> historyTap(WidgetTester t, String key) async {
  final f = historyKey(key);
  if (f.hitTestable().evaluate().isEmpty) await t.ensureVisible(f);
  await t.tap(f);
  await settleImageWidgets(t);
}

Future<HistoryFixture> mountHistory(
  WidgetTester t, {
  HistoryDesignRepository? history,
  bool large = false,
  bool landscape = false,
  bool dark = false,
}) async {
  final f = HistoryFixture(history: history);
  await f.mount(
    t,
    dark: large || dark || landscape,
    scale: large ? 2 : 1,
    size: landscape
        ? const Size(844, 390)
        : large
        ? const Size(320, 640)
        : const Size(390, 844),
  );
  addTearDown(() => f.dispose(t));
  return f;
}

Future<void> selectHistory(WidgetTester t, Iterable<int> ids) async {
  await historyTap(t, 'history-select');
  for (final id in ids) {
    await historyTap(t, 'bookmark-select-history-$id');
  }
}

Future<void> confirmHistory(WidgetTester t) async {
  await historyTap(t, 'history-remove-selected');
  await historyTap(t, 'history-confirm-selected');
}

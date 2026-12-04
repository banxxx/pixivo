import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/app/theme/app_theme.dart';
import 'package:pixivo/core/errors/app_failure.dart';
import 'package:pixivo/core/storage/local_data_store.dart';
import 'package:pixivo/features/artists/application/artist_providers.dart';
import 'package:pixivo/features/artists/data/demo_artist_repository.dart';
import 'package:pixivo/features/artworks/application/artwork_account_scope.dart';
import 'package:pixivo/features/artworks/application/artwork_providers.dart';
import 'package:pixivo/features/artworks/data/demo_artwork_repository.dart';
import 'package:pixivo/features/artworks/domain/artist.dart';
import 'package:pixivo/features/artworks/domain/artwork.dart';
import 'package:pixivo/features/artworks/domain/image_variants.dart';
import 'package:pixivo/features/history/application/history_controller.dart';
import 'package:pixivo/features/history/application/local_storage_providers.dart';
import 'package:pixivo/features/history/domain/history_entry.dart';
import 'package:pixivo/features/history/domain/history_repository.dart';
import 'package:pixivo/features/history/presentation/history_page.dart';
import 'package:pixivo/features/history/presentation/history_settings_page.dart';
import 'package:pixivo/features/search/presentation/search_page.dart';

final _scopeProvider = NotifierProvider<_Scope, ArtworkAccountScope>(
  _Scope.new,
);

void main() {
  testWidgets('history shows an empty message and paused recording state', (
    tester,
  ) async {
    final container = await _mount(tester);
    expect(find.text('还没有浏览记录'), findsOneWidget);
    await container
        .read(historyControllerProvider.notifier)
        .setRecording(browsing: false);
    await tester.pumpAndSettle();
    expect(find.text('浏览记录已关闭'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('history deletes selected entries only after confirmation', (
    tester,
  ) async {
    final repository = _HistoryRepository()
      ..browsing.addAll([_entry('recent'), _entry('older')]);
    await _mount(tester, repository: repository);
    expect(find.text('作品 recent'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('history-select')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('bookmark-select-recent')));
    await tester.pumpAndSettle();
    expect(find.text('已选 1 项'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('history-remove-selected')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('取消'));
    await tester.pumpAndSettle();
    expect(repository.browsing, hasLength(2));
    await tester.tap(find.byKey(const ValueKey('history-remove-selected')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('确认删除'));
    await tester.pumpAndSettle();
    expect(repository.browsing.map((entry) => entry.artwork.id), ['older']);
    expect(find.text('作品 recent'), findsNothing);
    expect(find.text('浏览历史'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('failed history deletion keeps the selected item available', (
    tester,
  ) async {
    final repository = _HistoryRepository()
      ..browsing.add(_entry('retained'))
      ..failWrites = true;
    await _mount(tester, repository: repository);
    await tester.tap(find.byKey(const ValueKey('history-select')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('bookmark-select-retained')));
    await tester.pumpAndSettle();
    expect(find.text('已选 1 项'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('history-remove-selected')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('确认删除'));
    await tester.pumpAndSettle();
    expect(find.text('历史记录操作失败'), findsOneWidget);
    expect(find.text('已选 1 项'), findsOneWidget);
    expect(find.text('作品 retained'), findsOneWidget);
    repository.failWrites = false;
    await tester.tap(find.byKey(const ValueKey('history-remove-selected')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('确认删除'));
    await tester.pumpAndSettle();
    expect(find.text('还没有浏览记录'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('account changes cancel an open delete confirmation', (
    tester,
  ) async {
    final repository = _HistoryRepository()..browsing.add(_entry('retained'));
    final container = await _mount(tester, repository: repository);
    await tester.tap(find.byKey(const ValueKey('history-select')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('bookmark-select-retained')));
    await tester.pumpAndSettle();
    expect(find.text('已选 1 项'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('history-remove-selected')));
    await tester.pumpAndSettle();
    container.read(_scopeProvider.notifier).nextAccount();
    await tester.pumpAndSettle();
    await tester.tap(find.text('确认删除'));
    await tester.pumpAndSettle();
    expect(repository.browsing, hasLength(1));
    expect(find.textContaining('已选'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('settings preserve prior entries while recording is disabled', (
    tester,
  ) async {
    final repository = _HistoryRepository()
      ..browsing.add(_entry('saved'))
      ..searches.add(_search('saved search'));
    final container = await _mount(
      tester,
      repository: repository,
      page: const HistorySettingsPage(),
    );
    await tester.tap(find.byKey(const ValueKey('record-browsing')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('record-searches')));
    await tester.pumpAndSettle();
    final state = container.read(historyControllerProvider);
    expect(state.preferences.browsingEnabled, isFalse);
    expect(state.preferences.searchEnabled, isFalse);
    expect(state.browsing, hasLength(1));
    expect(state.searches, hasLength(1));
    await tester.tap(find.byKey(const ValueKey('clear-browsing')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('取消'));
    await tester.pumpAndSettle();
    expect(repository.browsing, hasLength(1));
    await tester.tap(find.byKey(const ValueKey('clear-browsing')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('确认清除'));
    await tester.pumpAndSettle();
    expect(repository.browsing, isEmpty);
    expect(repository.searches, hasLength(1));
    expect(tester.takeException(), isNull);
  });

  testWidgets('snapshot clearing reports storage failure and retries', (
    tester,
  ) async {
    final repository = _HistoryRepository()..failWrites = true;
    await _mount(
      tester,
      repository: repository,
      page: const HistorySettingsPage(),
    );
    await tester.tap(find.byKey(const ValueKey('clear-snapshots')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('确认清除'));
    await tester.pumpAndSettle();
    expect(find.text('本地数据操作失败'), findsOneWidget);
    expect(find.text('已清除'), findsNothing);
    repository.failWrites = false;
    await tester.ensureVisible(find.byKey(const ValueKey('clear-snapshots')));
    await tester.tap(find.byKey(const ValueKey('clear-snapshots')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('确认清除'));
    await tester.pumpAndSettle();
    expect(repository.snapshotClears, 1);
    expect(find.text('已清除'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'account snapshot cleanup failures can be retried from settings',
    (tester) async {
      final store = _CleanupStore();
      final container = await _mount(
        tester,
        page: const HistorySettingsPage(),
        localStore: store,
      );
      final service = container.read(localStorageServiceProvider);
      service.openSession('synthetic-cleanup-a');
      service.openSession('synthetic-cleanup-b');
      await tester.pumpAndSettle();
      expect(find.text('账号离线数据清理失败'), findsOneWidget);
      store.failCleanup = false;
      await tester.tap(find.text('重试清理'));
      await tester.pumpAndSettle();
      expect(find.text('账号离线数据清理失败'), findsNothing);
      expect(service.issue, isNull);
      expect(store.clearedScopes, hasLength(1));
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('search history stores submissions but not debounced fragments', (
    tester,
  ) async {
    final container = await _mount(tester, page: const SearchPage());
    final input = find.byKey(const ValueKey('search-input'));
    await tester.enterText(input, '星');
    await tester.pump(const Duration(milliseconds: 350));
    await tester.pumpAndSettle();
    expect(container.read(historyControllerProvider).searches, isEmpty);
    await tester.enterText(input, '星空');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pumpAndSettle();
    expect(
      container
          .read(historyControllerProvider)
          .searches
          .map((entry) => entry.word),
      ['星空'],
    );
    await tester.tap(find.byTooltip('清空搜索'));
    await tester.pumpAndSettle();
    expect(find.text('搜索历史'), findsOneWidget);
    expect(find.text('星空'), findsOneWidget);
    await tester.tap(find.byTooltip('删除搜索记录 星空'));
    await tester.pumpAndSettle();
    expect(container.read(historyControllerProvider).searches, isEmpty);
    expect(find.text('搜索喜欢的作品'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('ordinary storage errors offer acknowledgment without cleanup', (
    tester,
  ) async {
    final store = _CleanupStore()..failRead = true;
    final container = await _mount(
      tester,
      page: const HistorySettingsPage(),
      localStore: store,
    );
    final service = container.read(localStorageServiceProvider);
    final session = service.openSession('synthetic-operation-failure');
    await expectLater(session.readPreferences(), throwsA(isA<AppFailure>()));
    await tester.pumpAndSettle();
    expect(find.text('本地数据读写失败'), findsOneWidget);
    expect(find.text('重试清理'), findsNothing);
    await tester.tap(find.text('知道了'));
    await tester.pumpAndSettle();
    expect(find.text('本地数据读写失败'), findsNothing);
    expect(store.clearedScopes, isEmpty);
    expect(tester.takeException(), isNull);
  });

  testWidgets('initial searches are stored and account changes clear input', (
    tester,
  ) async {
    final container = await _mount(
      tester,
      page: const SearchPage(initialWord: '  风景  '),
    );
    expect(
      container.read(historyControllerProvider).searches.single.word,
      '风景',
    );
    container.read(_scopeProvider.notifier).nextAccount();
    await tester.pumpAndSettle();
    final input = tester.widget<TextField>(
      find.byKey(const ValueKey('search-input')),
    );
    expect(input.controller!.text, isEmpty);
    expect(container.read(historyControllerProvider).searches, isEmpty);
    expect(find.text('风景'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('search history reopens an artist query and confirms clearing', (
    tester,
  ) async {
    final repository = _HistoryRepository()
      ..searches.add(_search('合成作者', kind: SearchHistoryKind.artists));
    await _mount(tester, repository: repository, page: const SearchPage());
    final entry = find.byKey(
      const ValueKey(('search-history', SearchHistoryKind.artists, '合成作者')),
    );
    await tester.tap(entry);
    await tester.pumpAndSettle();
    final artists = tester.widget<ChoiceChip>(
      find.byKey(const ValueKey('search-kind-artists')),
    );
    expect(artists.selected, isTrue);
    await tester.tap(find.byTooltip('清空搜索'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('清除全部'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('取消'));
    await tester.pumpAndSettle();
    expect(repository.searches, hasLength(1));
    await tester.tap(find.text('清除全部'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('确认清除'));
    await tester.pumpAndSettle();
    expect(repository.searches, isEmpty);
    expect(find.text('搜索喜欢的作者'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('history settings stay scrollable with large text', (
    tester,
  ) async {
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await _mount(
      tester,
      page: const HistorySettingsPage(),
      size: const Size(320, 640),
    );
    await tester.scrollUntilVisible(
      find.byKey(const ValueKey('clear-snapshots')),
      180,
      scrollable: find.byType(Scrollable),
    );
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey('clear-snapshots')).hitTestable(),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });
}

Future<ProviderContainer> _mount(
  WidgetTester tester, {
  Widget page = const HistoryPage(),
  _HistoryRepository? repository,
  LocalDataStore? localStore,
  Size size = const Size(390, 844),
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  final container = ProviderContainer(
    overrides: [
      artworkAccountScopeProvider.overrideWith(
        (ref) => ref.watch(_scopeProvider),
      ),
      artworkRepositoryProvider.overrideWithValue(
        DemoArtworkRepository(details: const []),
      ),
      artistRepositoryProvider.overrideWithValue(
        DemoArtistRepository(artworks: const []),
      ),
      if (repository != null)
        historyRepositoryProvider.overrideWithValue(repository),
      if (localStore != null)
        localDataStoreProvider.overrideWithValue(localStore),
    ],
  );
  addTearDown(container.dispose);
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

HistoryEntry _entry(String id) => HistoryEntry(
  artwork: Artwork(
    id: id,
    title: '作品 $id',
    artist: const Artist(name: '合成作者'),
    images: const ImageVariants(),
  ),
  visitedAt: DateTime.utc(2026, 12, 4),
);

SearchHistoryEntry _search(
  String word, {
  SearchHistoryKind kind = SearchHistoryKind.artworks,
}) => SearchHistoryEntry(
  word: word,
  kind: kind,
  searchedAt: DateTime.utc(2026, 12, 4),
);

class _Scope extends Notifier<ArtworkAccountScope> {
  @override
  ArtworkAccountScope build() => const ArtworkAccountScope(
    accountScope: 'synthetic-history-a',
    accountEpoch: 1,
  );

  void nextAccount() => state = const ArtworkAccountScope(
    accountScope: 'synthetic-history-b',
    accountEpoch: 2,
  );
}

class _HistoryRepository implements HistoryRepository {
  final browsing = <HistoryEntry>[];
  final searches = <SearchHistoryEntry>[];
  HistoryPreferences preferences = const HistoryPreferences();
  bool failWrites = false;
  int snapshotClears = 0;

  void _checkWrite() {
    if (failWrites) throw const AppFailure(AppFailureKind.storage);
  }

  @override
  Future<List<HistoryEntry>> readBrowsingHistory() async => List.of(browsing);

  @override
  Future<List<SearchHistoryEntry>> readSearchHistory() async =>
      List.of(searches);

  @override
  Future<HistoryPreferences> readPreferences() async => preferences;

  @override
  Future<void> writePreferences(HistoryPreferences value) async {
    _checkWrite();
    preferences = value;
  }

  @override
  Future<void> recordArtwork(HistoryEntry entry) async {
    _checkWrite();
    if (!preferences.browsingEnabled) return;
    browsing.removeWhere((item) => item.artwork.id == entry.artwork.id);
    browsing.insert(0, entry);
  }

  @override
  Future<void> recordSearch(SearchHistoryEntry entry) async {
    _checkWrite();
    if (!preferences.searchEnabled) return;
    searches.removeWhere(
      (item) => item.word == entry.word && item.kind == entry.kind,
    );
    searches.insert(0, entry);
  }

  @override
  Future<void> removeArtwork(String artworkId) async {
    _checkWrite();
    browsing.removeWhere((item) => item.artwork.id == artworkId);
  }

  @override
  Future<void> removeSearch(SearchHistoryEntry entry) async {
    _checkWrite();
    searches.removeWhere(
      (item) => item.word == entry.word && item.kind == entry.kind,
    );
  }

  @override
  Future<void> clearBrowsing() async {
    _checkWrite();
    browsing.clear();
  }

  @override
  Future<void> clearSearches() async {
    _checkWrite();
    searches.clear();
  }

  @override
  Future<void> clearSnapshots() async {
    _checkWrite();
    snapshotClears++;
  }
}

class _CleanupStore extends Fake implements LocalDataStore {
  bool failCleanup = true;
  bool failRead = false;
  final clearedScopes = <String>[];

  @override
  Future<LocalHistoryPreferences> readPreferences(String scope) async {
    if (failRead) throw const AppFailure(AppFailureKind.storage);
    return const LocalHistoryPreferences();
  }

  @override
  Future<void> clearSnapshots(String scope) async {
    if (failCleanup) throw const AppFailure(AppFailureKind.storage);
    clearedScopes.add(scope);
  }

  @override
  Future<void> close() async {}
}

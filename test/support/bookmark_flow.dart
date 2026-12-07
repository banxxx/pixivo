import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pixivo/features/settings/application/app_preferences_provider.dart';
import 'package:pixivo/features/settings/domain/app_preferences.dart';
import 'package:pixivo/features/settings/domain/interaction_preferences.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/app/app.dart';
import 'package:pixivo/app/router.dart';
import 'package:pixivo/core/config/app_data_mode.dart';
import 'package:pixivo/core/errors/app_failure.dart';
import 'package:pixivo/core/network/cancellation_signal.dart';
import 'package:pixivo/core/pagination/page_cursor.dart';
import 'package:pixivo/core/pagination/page_result.dart';
import 'package:pixivo/features/artists/application/artist_providers.dart';
import 'package:pixivo/features/artists/data/demo_artist_repository.dart';
import 'package:pixivo/features/artworks/application/artwork_account_scope.dart';
import 'package:pixivo/features/artworks/application/artwork_providers.dart';
import 'package:pixivo/features/artworks/application/bookmark_controller.dart';
import 'package:pixivo/features/artworks/data/demo_artwork_repository.dart';
import 'package:pixivo/features/artworks/domain/artist.dart';
import 'package:pixivo/features/artworks/domain/artwork.dart';
import 'package:pixivo/features/artworks/domain/artwork_detail.dart';
import 'package:pixivo/features/artworks/domain/artwork_page.dart';
import 'package:pixivo/features/artworks/domain/bookmark_visibility.dart';
import 'package:pixivo/features/artworks/domain/feed_query.dart';
import 'package:pixivo/features/artworks/domain/image_size.dart';
import 'package:pixivo/features/artworks/domain/image_variants.dart';
import 'package:pixivo/features/auth/application/auth_providers.dart';
import 'package:pixivo/features/auth/application/auth_session_manager.dart';
import 'package:pixivo/features/discover/application/discovery_providers.dart';
import 'package:pixivo/features/discover/data/demo_discovery_repository.dart';

import 'auth_fakes.dart';
import 'bookmark_actions.dart';
import 'image_loading.dart';

const _viewerId = 'synthetic-bookmark-viewer';
const _firstId = 'synthetic-bookmark-one';
const _secondId = 'synthetic-bookmark-two';

/// I03 uses an in-memory account and the normal application routes and controls.
void registerBookmarkFlowTests() {
  testWidgets('private bookmarks share state and edit scope and tags', (
    tester,
  ) async {
    final scenario = await _mount(tester);
    await tester.tap(find.byKey(const ValueKey('bookmark-$_firstId')));
    await confirmBookmarkVisibility(tester, private: true);
    await _settle(tester);
    final first = await scenario.repository.getBookmarkDetail(_firstId);
    expect(first.isBookmarked, isTrue);
    expect(first.visibility, BookmarkVisibility.private);
    expect(
      scenario.container.read(bookmarkProvider(_firstId)).bookmarkCount,
      11,
    );

    await tester.tap(find.byKey(const ValueKey('bookmark-$_secondId')));
    await _settle(tester);
    expect(
      find.byKey(const ValueKey('bookmark-sheet-$_secondId')),
      findsNothing,
    );
    expect(
      (await scenario.repository.getBookmarkDetail(_secondId)).visibility,
      BookmarkVisibility.private,
    );

    await tester.tap(find.text('合成收藏一'));
    await _settle(tester);
    final edit = find.byKey(const ValueKey('bookmark-$_firstId'));
    await tester.ensureVisible(edit);
    await _settle(tester);
    await tester.longPress(edit);
    await _settle(tester);
    await tester.tap(find.byKey(const ValueKey('bookmark-visibility-public')));
    await tester.enterText(
      find.byKey(const ValueKey('bookmark-tag-input')),
      '合成星空',
    );
    await tester.tap(find.byKey(const ValueKey('bookmark-add-tag')));
    await tester.tap(find.byKey(const ValueKey('bookmark-save')));
    await _settle(tester);
    final edited = await scenario.repository.getBookmarkDetail(_firstId);
    expect(edited.visibility, BookmarkVisibility.public);
    expect(edited.tags, ['合成星空']);
    expect(
      scenario.container.read(bookmarkProvider(_firstId)).bookmarkCount,
      11,
    );
    await _back(tester);
    expect(find.byTooltip('取消收藏 合成收藏一'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('main-navigation-2')));
    await _settle(tester);
    await tester.tap(find.text('私密收藏'));
    await _settle(tester);
    expect(find.text('合成收藏二'), findsOneWidget);
    expect(find.text('合成收藏一'), findsNothing);
    await tester.tap(find.byKey(const ValueKey('bookmarks-visibility-public')));
    await _settle(tester);
    expect(find.text('合成收藏一'), findsOneWidget);
    expect(find.text('合成收藏二'), findsNothing);

    await tester.tap(find.byKey(const ValueKey('bookmark-tags-filter')));
    await _settle(tester);
    await tester.tap(find.byKey(const ValueKey('bookmark-filter-tag-合成星空')));
    await _settle(tester);
    expect(
      scenario.repository.queries.whereType<BookmarksFeedQuery>().last.tag,
      '合成星空',
    );
    await tester.tap(find.byKey(const ValueKey('bookmark-$_firstId')));
    await _settle(tester);
    expect(find.text('合成收藏一'), findsNothing);
    expect(
      (await scenario.repository.getBookmarkDetail(_firstId)).isBookmarked,
      isFalse,
    );
    await _back(tester);
    await tester.tap(find.byKey(const ValueKey('main-navigation-0')));
    await _settle(tester);
    expect(find.byTooltip('收藏 合成收藏一'), findsOneWidget);
    expect(find.byTooltip('取消收藏 合成收藏二'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('signing out clears the private collection and bookmark state', (
    tester,
  ) async {
    final scenario = await _mount(tester);
    await tester.tap(find.byKey(const ValueKey('bookmark-$_firstId')));
    await confirmBookmarkVisibility(tester, private: true);
    await _settle(tester);
    await tester.tap(find.byKey(const ValueKey('main-navigation-2')));
    await _settle(tester);
    await tester.tap(find.text('私密收藏'));
    await _settle(tester);
    await tester.tap(
      find.byKey(const ValueKey('bookmarks-visibility-private')),
    );
    await _settle(tester);
    expect(find.text('合成收藏一'), findsOneWidget);

    await scenario.container.read(authStateProvider.notifier).signOut();
    await _settle(tester);
    expect(scenario.container.read(currentUserIdProvider), isNull);
    expect(
      scenario.container.read(bookmarkProvider(_firstId)).hasSnapshot,
      isFalse,
    );
    expect(find.text('合成收藏一'), findsNothing);
    expect(find.byKey(const ValueKey('bookmark-$_firstId')), findsNothing);
    scenario.container.read(appRouterProvider).go('/profile');
    await _settle(tester);
    expect(find.text('合成收藏一'), findsNothing);
    expect(find.text('演示用户'), findsNothing);
    expect(find.text('登录 Pixiv'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}

Future<_BookmarkScenario> _mount(WidgetTester tester) async {
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  final session = AuthSessionManager(
    repository: SyntheticAuthRepository(
      authorizationResult: syntheticSessionRecord(accountId: _viewerId),
    ),
    store: MemorySessionStore(),
    now: () => DateTime.utc(2026, 12, 4),
  );
  addTearDown(session.dispose);
  await session.initialize();
  await session.signIn();
  final details = _details();
  final repository = _BookmarkRepository(details, session);
  final container = ProviderContainer(
    overrides: [
      appDataModeProvider.overrideWithValue(AppDataMode.online),
      authSessionManagerProvider.overrideWithValue(session),
      artworkAccountScopeProvider.overrideWith((ref) {
        final account = ref.watch(authStateProvider);
        return ArtworkAccountScope(
          accountScope: account.accountScope,
          accountEpoch: account.accountEpoch,
        );
      }),
      artworkRepositoryProvider.overrideWithValue(repository),
      artistRepositoryProvider.overrideWithValue(
        DemoArtistRepository(
          accountScope: _viewerId,
          artworks: details.map((detail) => detail.artwork).toList(),
          publicBookmarkCount: () => repository.publicBookmarkCount,
        ),
      ),
      discoveryRepositoryProvider.overrideWithValue(
        DemoDiscoveryRepository(
          artworks: details.map((detail) => detail.artwork).toList(),
        ),
      ),
    ],
  );
  addTearDown(container.dispose);
  await container
      .read(appPreferencesProvider.notifier)
      .update(
        const AppPreferences(
          interaction: InteractionPreferences(
            bookmarkRange: DefaultBookmarkRange.lastUsed,
          ),
        ),
      );
  await tester.pumpWidget(
    UncontrolledProviderScope(container: container, child: const PixivoApp()),
  );
  await _settle(tester);
  return _BookmarkScenario(container, repository);
}

Future<void> _back(WidgetTester tester) async {
  await tester.tap(find.byTooltip('返回'));
  await _settle(tester);
}

Future<void> _settle(WidgetTester tester) async {
  await tester.pump();
  await tester.pump();
  await waitForRenderedImages(tester);
  await tester.pumpAndSettle(
    const Duration(milliseconds: 50),
    EnginePhase.sendSemanticsUpdate,
    const Duration(seconds: 5),
  );
}

final class _BookmarkScenario {
  const _BookmarkScenario(this.container, this.repository);

  final ProviderContainer container;
  final _BookmarkRepository repository;
}

final class _BookmarkRepository extends DemoArtworkRepository {
  _BookmarkRepository(List<ArtworkDetail> details, this.session)
    : super(accountScope: _viewerId, details: details);

  final AuthSessionManager session;
  final queries = <FeedQuery>[];

  @override
  Future<PageResult<Artwork>> fetchFeed(
    FeedQuery query, {
    PageCursor? cursor,
    CancellationSignal? cancellation,
  }) {
    if (!session.state.hasSession) {
      throw const AppFailure(AppFailureKind.authenticationRequired);
    }
    queries.add(query);
    return super.fetchFeed(query, cursor: cursor, cancellation: cancellation);
  }
}

List<ArtworkDetail> _details() {
  final images = ImageVariants(
    large: Uri.parse('asset:///assets/demo/night.webp'),
  );
  final size = ImageSize(width: 800, height: 600);
  return [
    for (final (id, title) in [(_firstId, '合成收藏一'), (_secondId, '合成收藏二')])
      ArtworkDetail(
        artwork: Artwork(
          id: id,
          title: title,
          artist: const Artist(id: 'synthetic-artist', name: '合成画师'),
          images: images,
          size: size,
          pageCount: 1,
          kind: ArtworkKind.illustration,
          isBookmarked: false,
          bookmarkCount: 10,
        ),
        pages: [ArtworkPage(index: 0, images: images, size: size)],
      ),
  ];
}

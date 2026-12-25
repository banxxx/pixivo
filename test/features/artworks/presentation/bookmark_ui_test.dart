import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pixivo/features/settings/application/app_preferences_provider.dart';
import 'package:pixivo/features/settings/domain/app_preferences.dart';
import 'package:pixivo/features/settings/domain/interaction_preferences.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/app/theme/app_theme.dart';
import 'package:pixivo/core/errors/app_failure.dart';
import 'package:pixivo/core/network/cancellation_signal.dart';
import 'package:pixivo/core/pagination/page_cursor.dart';
import 'package:pixivo/core/pagination/page_result.dart';
import 'package:pixivo/features/artworks/application/artwork_providers.dart';
import 'package:pixivo/features/artworks/data/demo_artwork_repository.dart';
import 'package:pixivo/features/artworks/domain/artist.dart';
import 'package:pixivo/features/artworks/domain/artwork.dart';
import 'package:pixivo/features/artworks/domain/artwork_detail.dart';
import 'package:pixivo/features/artworks/domain/bookmark_detail.dart';
import 'package:pixivo/features/artworks/domain/bookmark_tag.dart';
import 'package:pixivo/features/artworks/domain/bookmark_tags_query.dart';
import 'package:pixivo/features/artworks/domain/bookmark_visibility.dart';
import 'package:pixivo/features/artworks/domain/feed_query.dart';
import 'package:pixivo/features/artworks/domain/image_variants.dart';
import 'package:pixivo/features/artworks/presentation/bookmark_tag_create_page.dart';
import 'package:pixivo/features/artworks/presentation/bookmark_tags_page.dart';
import 'package:pixivo/features/artworks/presentation/bookmarks_page.dart';
import 'package:pixivo/features/artworks/presentation/widgets/artwork_bookmark_control.dart';
import 'package:pixivo/features/artworks/presentation/widgets/bookmark_edit_sheet.dart';
import 'package:pixivo/features/artworks/presentation/widgets/bookmark_tags_sheet.dart';
import 'package:pixivo/features/auth/application/auth_providers.dart';
import 'package:pixivo/features/settings/application/bookmark_preferences.dart';

void main() {
  testWidgets('account changes discard an open public tag list', (
    tester,
  ) async {
    final repository = _Repository();
    await repository.addBookmark(
      'one',
      visibility: BookmarkVisibility.public,
      tags: ['旧账号标签'],
    );
    final container = await _mount(
      tester,
      repository,
      Scaffold(
        body: BookmarkTagsSheet(
          query: BookmarkTagsQuery(userId: 'synthetic-me'),
        ),
      ),
    );
    expect(find.text('旧账号标签'), findsOneWidget);
    final priorRequests = repository.tagCancellations.length;
    final pending = Completer<PageResult<BookmarkTag>>();
    repository.pendingTags = pending;
    container.updateOverrides([
      artworkRepositoryProvider.overrideWithValue(repository),
      currentUserIdProvider.overrideWithValue('synthetic-next'),
    ]);
    await tester.pumpAndSettle();
    expect(find.text('旧账号标签'), findsNothing);
    expect(find.text('账号已变化，请重新打开收藏标签'), findsOneWidget);
    for (final signal in repository.tagCancellations.skip(priorRequests)) {
      expect(signal?.isCancelled, isTrue);
    }
    pending.complete(PageResult(items: [const BookmarkTag(name: '迟到旧账号标签')]));
    await tester.pumpAndSettle();
    expect(find.text('迟到旧账号标签'), findsNothing);
    expect(find.text('账号已变化，请重新打开收藏标签'), findsOneWidget);
  });

  testWidgets('account changes discard an open bookmark editor', (
    tester,
  ) async {
    final repository = _Repository();
    final container = await _mount(
      tester,
      repository,
      Scaffold(body: ArtworkBookmarkControl(artwork: _work('one'))),
    );
    await tester.tap(find.byKey(const ValueKey('bookmark-one')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('bookmark-tag-input')),
      '旧账号草稿',
    );
    container.updateOverrides([
      artworkRepositoryProvider.overrideWithValue(repository),
      currentUserIdProvider.overrideWithValue('synthetic-next'),
    ]);
    await tester.pumpAndSettle();
    expect(find.text('旧账号草稿'), findsNothing);
    expect(find.byKey(const ValueKey('bookmark-editor-sheet')), findsNothing);
    expect(repository.writes, isEmpty);
  });

  testWidgets(
    'first save chooses visibility and later saves reuse the preference',
    (tester) async {
      final repository = _Repository();
      final container = await _mount(
        tester,
        repository,
        Scaffold(
          body: Column(
            children: [
              ArtworkBookmarkControl(artwork: _work('one')),
              ArtworkBookmarkControl(artwork: _work('two')),
            ],
          ),
        ),
      );
      await tester.tap(find.byKey(const ValueKey('bookmark-one')));
      await tester.pumpAndSettle();
      expect(find.text('自定义收藏'), findsOneWidget);
      expect(repository.writes, isEmpty);
      await tester.tap(
        find.byKey(const ValueKey('bookmark-visibility-private')),
      );
      await tester.pump();
      expect(
        tester
            .widget<FilledButton>(find.byKey(const ValueKey('bookmark-save')))
            .onPressed,
        isNotNull,
      );
      await tester.tap(find.byKey(const ValueKey('bookmark-save')));
      await tester.pumpAndSettle();
      expect(
        (await repository.getBookmarkDetail('one')).visibility,
        BookmarkVisibility.private,
      );
      expect(
        container.read(bookmarkPreferencesProvider).visibility,
        BookmarkVisibility.private,
      );
      await tester.tap(find.byKey(const ValueKey('bookmark-two')));
      await tester.pumpAndSettle();
      expect(find.text('自定义收藏'), findsNothing);
      expect(
        (await repository.getBookmarkDetail('two')).visibility,
        BookmarkVisibility.private,
      );
    },
  );

  testWidgets('editing preserves registered tags and applies the new range', (
    tester,
  ) async {
    final repository = _Repository();
    await repository.addBookmark(
      'one',
      visibility: BookmarkVisibility.private,
      tags: ['原标签'],
    );
    final artwork = (await repository.getDetail('one')).artwork;
    await _mount(
      tester,
      repository,
      Scaffold(body: ArtworkBookmarkControl(artwork: artwork, compact: false)),
    );
    await tester.tap(find.byKey(const ValueKey('bookmark-edit-one')));
    await tester.pumpAndSettle();
    expect(find.text('原标签'), findsOneWidget);
    await tester.enterText(
      find.byKey(const ValueKey('bookmark-tag-input')),
      '新标签',
    );
    await tester.tap(find.byKey(const ValueKey('bookmark-add-tag')));
    await tester.tap(find.byKey(const ValueKey('bookmark-visibility-public')));
    await tester.tap(find.byKey(const ValueKey('bookmark-save')));
    await tester.pumpAndSettle();
    final detail = await repository.getBookmarkDetail('one');
    expect(detail.tags, ['原标签', '新标签']);
    expect(detail.visibility, BookmarkVisibility.public);
  });

  testWidgets(
    'editor keeps unsupported existing labels until explicitly changed',
    (tester) async {
      final repository = _Repository()
        ..forcedDetail = BookmarkDetail(
          isBookmarked: true,
          visibility: BookmarkVisibility.private,
          tags: ['two words'],
        );
      await _mount(
        tester,
        repository,
        Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => showBookmarkEditor(
                context,
                artwork: _work('one'),
                editing: true,
              ),
              child: const Text('编辑'),
            ),
          ),
        ),
      );
      await tester.tap(find.text('编辑'));
      await tester.pumpAndSettle();
      expect(find.text('two words'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('bookmark-save')));
      await tester.pumpAndSettle();
      expect(find.text('现有标签包含空格，请先调整标签再保存'), findsOneWidget);
      expect(repository.writes, isEmpty);
    },
  );

  testWidgets('editor rejects an eleventh tag and retains the draft', (
    tester,
  ) async {
    final repository = _Repository();
    await repository.addBookmark(
      'one',
      visibility: BookmarkVisibility.public,
      tags: List.generate(10, (index) => '标签$index'),
    );
    final artwork = (await repository.getDetail('one')).artwork;
    await _mount(
      tester,
      repository,
      Scaffold(body: ArtworkBookmarkControl(artwork: artwork, compact: false)),
    );
    await tester.tap(find.byKey(const ValueKey('bookmark-edit-one')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('bookmark-tag-input')),
      '第十一个',
    );
    await tester.tap(find.byKey(const ValueKey('bookmark-add-tag')));
    await tester.pumpAndSettle();
    expect(find.text('每件作品最多添加 10 个收藏标签'), findsOneWidget);
    expect(find.byType(InputChip), findsNWidgets(10));
    expect((await repository.getBookmarkDetail('one')).tags, hasLength(10));
  });

  testWidgets(
    'compact cancellation errors show feedback and retain the saved state',
    (tester) async {
      final repository = _Repository();
      await repository.addBookmark(
        'one',
        visibility: BookmarkVisibility.public,
      );
      repository.removeFailureIds.add('one');
      final artwork = (await repository.getDetail('one')).artwork;
      await _mount(
        tester,
        repository,
        Scaffold(body: ArtworkBookmarkControl(artwork: artwork)),
      );
      await tester.tap(find.byKey(const ValueKey('bookmark-one')));
      await tester.pumpAndSettle();
      expect(find.text('收藏未完成，当前状态已恢复'), findsOneWidget);
      expect(
        tester
            .widget<IconButton>(find.byKey(const ValueKey('bookmark-one')))
            .isSelected,
        isTrue,
      );
    },
  );

  testWidgets(
    'holding the card heart opens its editor without a direct write',
    (tester) async {
      final repository = _Repository();
      await _mount(
        tester,
        repository,
        Scaffold(
          body: ArtworkBookmarkControl(artwork: _work('one'), cardStyle: true),
        ),
      );
      await tester.longPress(find.byKey(const ValueKey('bookmark-one')));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('bookmark-editor-sheet')),
        findsOneWidget,
      );
      expect(repository.writes, isEmpty);
      await tester.tap(find.byKey(const ValueKey('bookmark-cancel')));
      await tester.pumpAndSettle();
      expect(repository.writes, isEmpty);
    },
  );

  testWidgets('unknown state confirms before exposing a bookmark write', (
    tester,
  ) async {
    final repository = _Repository();
    await _mount(
      tester,
      repository,
      Scaffold(
        body: ArtworkBookmarkControl(artwork: _work('one', saved: null)),
      ),
    );
    await tester.tap(find.byKey(const ValueKey('bookmark-one')));
    await tester.pumpAndSettle();
    expect(repository.detailReads, 1);
    expect(repository.writes, isEmpty);
    expect(find.byTooltip('收藏 合成one'), findsOneWidget);
  });

  testWidgets('bookmark filters switch server queries and clear selection', (
    tester,
  ) async {
    final repository = _Repository();
    await repository.addBookmark(
      'one',
      visibility: BookmarkVisibility.public,
      tags: ['风景'],
    );
    await repository.addBookmark(
      'two',
      visibility: BookmarkVisibility.private,
      tags: ['夜空'],
    );
    await _mount(tester, repository, const BookmarksPage());
    await tester.tap(find.byKey(const ValueKey('bookmark-tags-filter')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('bookmark-filter-tag-风景')));
    await tester.pumpAndSettle();
    expect(
      repository.queries.last,
      FeedQuery.bookmarks(userId: 'synthetic-me', tag: '风景'),
    );
    await tester.tap(find.byKey(const ValueKey('bookmarks-select')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('bookmark-select-one')));
    await tester.pumpAndSettle();
    expect(find.text('已选 1 项'), findsOneWidget);
    await tester.tap(
      find.byKey(const ValueKey('bookmarks-visibility-private')),
    );
    await tester.pumpAndSettle();
    expect(find.text('已选 1 项'), findsNothing);
    expect(
      repository.queries.last,
      FeedQuery.bookmarks(
        userId: 'synthetic-me',
        visibility: BookmarkVisibility.private,
      ),
    );
    expect(find.text('合成two'), findsOneWidget);
  });

  testWidgets(
    'batch cancellation keeps failed selections and removes successes',
    (tester) async {
      final repository = _Repository();
      await repository.addBookmark(
        'one',
        visibility: BookmarkVisibility.public,
      );
      await repository.addBookmark(
        'two',
        visibility: BookmarkVisibility.public,
      );
      repository.removeFailureIds.add('two');
      await _mount(tester, repository, const BookmarksPage());
      await tester.tap(find.byKey(const ValueKey('bookmarks-select')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('bookmarks-select-all')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('bookmarks-remove-selected')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('确认取消'));
      await tester.pumpAndSettle();
      expect((await repository.getBookmarkDetail('one')).isBookmarked, isFalse);
      expect((await repository.getBookmarkDetail('two')).isBookmarked, isTrue);
      expect(find.text('已选 1 项'), findsOneWidget);
      expect(find.text('合成one'), findsNothing);
      expect(find.text('合成two'), findsOneWidget);
    },
  );

  testWidgets(
    'tag creation requires selected artwork and keeps full-tag failures',
    (tester) async {
      final repository = _Repository();
      await repository.addBookmark(
        'one',
        visibility: BookmarkVisibility.public,
        tags: List.generate(10, (index) => '已有$index'),
      );
      await repository.addBookmark(
        'two',
        visibility: BookmarkVisibility.public,
      );
      await _mount(tester, repository, const BookmarkTagCreatePage());
      await tester.enterText(
        find.byKey(const ValueKey('bookmark-tag-name')),
        '风景',
      );
      await tester.tap(find.byKey(const ValueKey('bookmark-tag-create-save')));
      await tester.pumpAndSettle();
      expect(find.text('至少选择一件已收藏作品'), findsOneWidget);
      await tester.tap(find.text('全选已加载作品'));
      await tester.tap(find.byKey(const ValueKey('bookmark-tag-create-save')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('tag-limit-dialog')), findsOneWidget);
      await tester.tap(find.text('取消').last);
      await tester.pumpAndSettle();
      expect((await repository.getBookmarkDetail('two')).tags, isEmpty);
      expect((await repository.getBookmarkDetail('one')).tags, hasLength(10));
      expect(find.text('合成one · 标签已满 10/10'), findsOneWidget);
      expect(find.textContaining('已选 2 项'), findsOneWidget);
    },
  );

  testWidgets('tag management handles large text with unknown totals', (
    tester,
  ) async {
    final repository = _Repository();
    await repository.addBookmark(
      'one',
      visibility: BookmarkVisibility.public,
      tags: ['很长的合成收藏标签名称'],
    );
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await _mount(tester, repository, const BookmarkTagsPage(), textScale: 1.8);
    expect(find.text('1 个标签'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}

Future<ProviderContainer> _mount(
  WidgetTester tester,
  _Repository repository,
  Widget home, {
  double textScale = 1,
}) async {
  final container = ProviderContainer(
    overrides: [
      artworkRepositoryProvider.overrideWithValue(repository),
      currentUserIdProvider.overrideWithValue('synthetic-me'),
    ],
  );
  addTearDown(container.dispose);
  // Preserve coverage of the migrated I6 last-used preference flow.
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
    UncontrolledProviderScope(
      container: container,
      child: MaterialApp(
        theme: AppTheme.light,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: TextScaler.linear(textScale)),
          child: child!,
        ),
        home: home,
      ),
    ),
  );
  await tester.pumpAndSettle();
  return container;
}

Artwork _work(String id, {bool? saved = false}) => Artwork(
  id: id,
  title: '合成$id',
  artist: const Artist(id: 'synthetic-artist', name: '合成作者'),
  images: const ImageVariants(),
  isBookmarked: saved,
);

class _Repository extends DemoArtworkRepository {
  _Repository()
    : super(
        accountScope: 'synthetic-me',
        details: [
          for (final id in ['one', 'two', 'three'])
            ArtworkDetail(artwork: _work(id), pages: const [], caption: ''),
        ],
      );

  final writes = <String>[];
  final queries = <FeedQuery>[];
  final removeFailureIds = <String>{};
  BookmarkDetail? forcedDetail;
  int detailReads = 0;
  final tagCancellations = <CancellationSignal?>[];
  Completer<PageResult<BookmarkTag>>? pendingTags;

  @override
  Future<PageResult<BookmarkTag>> fetchBookmarkTags(
    BookmarkTagsQuery query, {
    PageCursor? cursor,
    CancellationSignal? cancellation,
  }) {
    tagCancellations.add(cancellation);
    if (pendingTags != null) return pendingTags!.future;
    return super.fetchBookmarkTags(
      query,
      cursor: cursor,
      cancellation: cancellation,
    );
  }

  @override
  Future<BookmarkDetail> getBookmarkDetail(
    String artworkId, {
    CancellationSignal? cancellation,
  }) async {
    detailReads++;
    return forcedDetail ??
        await super.getBookmarkDetail(artworkId, cancellation: cancellation);
  }

  @override
  Future<void> addBookmark(
    String artworkId, {
    required BookmarkVisibility visibility,
    List<String> tags = const [],
    CancellationSignal? cancellation,
  }) async {
    writes.add(artworkId);
    await super.addBookmark(
      artworkId,
      visibility: visibility,
      tags: tags,
      cancellation: cancellation,
    );
  }

  @override
  Future<void> removeBookmark(
    String artworkId, {
    CancellationSignal? cancellation,
  }) async {
    if (removeFailureIds.contains(artworkId)) {
      throw const AppFailure(AppFailureKind.permissionDenied);
    }
    await super.removeBookmark(artworkId, cancellation: cancellation);
  }

  @override
  Future<PageResult<Artwork>> fetchFeed(
    FeedQuery query, {
    PageCursor? cursor,
    CancellationSignal? cancellation,
  }) {
    queries.add(query);
    return super.fetchFeed(query, cursor: cursor, cancellation: cancellation);
  }
}

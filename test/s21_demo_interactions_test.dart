import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/app/providers.dart';
import 'package:pixivo/app/theme/app_theme.dart';
import 'package:pixivo/core/config/app_data_mode.dart';
import 'package:pixivo/core/config/demo_interactions.dart';
import 'package:pixivo/features/artists/presentation/artist_page.dart';
import 'package:pixivo/features/artworks/application/artwork_providers.dart';
import 'package:pixivo/features/artworks/application/global_tag_actions.dart';
import 'package:pixivo/features/artworks/data/demo_global_tag_editor.dart';
import 'package:pixivo/features/artworks/domain/bookmark_detail.dart';
import 'package:pixivo/features/artworks/domain/bookmark_visibility.dart';
import 'package:pixivo/features/artworks/domain/global_tag_editor.dart';
import 'package:pixivo/features/artworks/presentation/artwork_detail_page.dart';
import 'package:pixivo/features/artworks/presentation/bookmark_tags_page.dart';
import 'package:pixivo/features/content_control/application/blocking_scope.dart';
import 'package:pixivo/features/content_control/application/demo_blocks.dart';
import 'package:pixivo/features/content_control/presentation/blocking_add_page.dart';
import 'package:pixivo/features/content_control/presentation/blocking_management_page.dart';
import 'package:pixivo/features/novels/application/novel_providers.dart';
import 'package:pixivo/features/novels/presentation/novel_tags_page.dart';
import 'package:pixivo/l10n/app_strings.dart';

import 'support/closeout_preview.dart';
import 'support/image_loading.dart';

Finder _k(String key) => find.byKey(ValueKey(key));

class _Preview {
  _Preview(this.t, {this.editor});
  final WidgetTester t;
  final GlobalTagEditor? editor;
  final screen = GlobalKey();
  late final container = ProviderContainer(
    overrides: [
      if (editor == null)
        ...demoInteractionOverrides
      else ...[
        enableDemoInteractionsProvider.overrideWithValue(true),
        demoTagEditorProvider(TagCollection.artworks).overrideWithValue(editor),
      ],
      artworkRepositoryOverride,
      artistRepositoryOverride,
      demoCurrentUserIdOverride,
    ],
  );
  Future<void> mount(String initial) async {
    await prepareCloseoutView(t, narrow: false);
    final router = GoRouter(
      initialLocation: initial,
      routes: [
        GoRoute(path: '/tags', builder: (_, _) => const BookmarkTagsPage()),
        GoRoute(path: '/novels', builder: (_, _) => const NovelTagsPage()),
        GoRoute(
          path: '/blocks',
          builder: (_, _) => const BlockingManagementPage(
            initialSection: BlockingSection.block,
          ),
        ),
        GoRoute(
          path: '/settings/content/hidden/add',
          builder: (_, _) =>
              const BlockingAddPage(section: BlockingSection.block),
        ),
        GoRoute(
          path: '/artists/:id',
          builder: (_, s) => ArtistPage(artistId: s.pathParameters['id']!),
        ),
        GoRoute(
          path: '/artworks/:id',
          builder: (_, s) =>
              ArtworkDetailPage(artworkId: s.pathParameters['id']!),
        ),
      ],
    );
    addTearDown(() async {
      await t.pumpWidget(const SizedBox.shrink());
      router.dispose();
      container.dispose();
    });
    await t.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp.router(
          routerConfig: router,
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light,
          locale: const Locale('zh', 'CN'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: const [
            AppLocalizations.delegate,
            ...GlobalMaterialLocalizations.delegates,
          ],
          builder: (_, child) => RepaintBoundary(key: screen, child: child),
        ),
      ),
    );
    await settleImageWidgets(t);
  }

  Future<void> tap(String key) async {
    await t.tap(_k(key));
    await settleImageWidgets(t);
  }

  Future<void> menu(String name, String action) async {
    if (find.byType(SnackBar).evaluate().isNotEmpty) {
      await t.pump(const Duration(seconds: 2));
      await t.pumpAndSettle();
    }
    await t.longPress(_k(name));
    await t.pumpAndSettle();
    await tap(action);
  }

  Future<void> shot(String id, String key) async {
    final rect = t.getRect(_k(key));
    debugPrint(
      'geometry $id $key ${rect.left} ${rect.top} ${rect.width} ${rect.height}',
    );
    await closeoutShot(t, screen, 's21-demo-final-$id');
  }
}

void main() {
  test('online and unconfigured compositions expose no preview operations', () {
    for (final online in [false, true]) {
      final c = ProviderContainer(
        overrides: [
          if (online) appDataModeProvider.overrideWithValue(AppDataMode.online),
          enableDemoInteractionsProvider.overrideWithValue(online),
        ],
      );
      addTearDown(c.dispose);
      expect(c.read(demoBlocksProvider), isNull);
      for (final target in TagCollection.values) {
        expect(c.read(globalTagActionsProvider(target)), isNull);
      }
    }
  });
  test(
    'uncertain tag edits are checked without replay or crossing visibility',
    () async {
      final bookmarks = {
        for (final v in BookmarkVisibility.values)
          v.name: BookmarkDetail(
            isBookmarked: true,
            visibility: v,
            tags: ['原名', '保留'],
          ),
      };
      final editor = DemoGlobalTagEditor(bookmarks, requireReadback: true);
      final edit = (
        visibility: BookmarkVisibility.public,
        source: '原名',
        replacement: '新名',
      );
      expect(
        (await editor.submit(edit, merge: false)).status,
        TagEditStatus.uncertain,
      );
      final saved = bookmarks['public'];
      expect((await editor.verify(edit)).status, TagEditStatus.saved);
      expect(bookmarks['public'], same(saved));
      expect(saved!.tags, ['新名', '保留']);
      expect(bookmarks['private']!.tags, ['原名', '保留']);
    },
  );
  testWidgets(
    'pending edit has its own read-only check in the original range',
    (t) async {
      final bookmarks = {
        'silver': BookmarkDetail(
          isBookmarked: true,
          visibility: BookmarkVisibility.public,
          tags: ['银发'],
        ),
      };
      final f = _Preview(
        t,
        editor: DemoGlobalTagEditor(bookmarks, requireReadback: true),
      );
      await f.mount('/tags');
      await f.menu('tag-manager-row-银发', 'tag-delete');
      await f.tap('global-tag-confirm');
      final updated = bookmarks['silver'];
      expect(updated!.tags, isEmpty);
      await f.tap('global-tag-cancel');
      await f.tap('tag-visibility-private');
      expect(_k('global-tag-check'), findsNothing);
      await f.tap('tag-visibility-public');
      await t.longPress(_k('tag-manager-row-人物'));
      await t.pumpAndSettle();
      expect(t.widget<ListTile>(_k('tag-rename')).enabled, isFalse);
      await f.tap('tag-actions-close');
      await f.tap('global-tag-check');
      await f.tap('global-tag-confirm');
      expect(_k('global-tag-check'), findsNothing);
      expect(bookmarks['silver'], same(updated));
    },
  );
  testWidgets('M18 M19 merge and remove only tags on demo artworks', (t) async {
    final f = _Preview(t);
    await f.mount('/tags');
    await f.menu('tag-manager-row-银发', 'tag-rename');
    expect(t.widget<FilledButton>(_k('global-tag-confirm')).onPressed, isNull);
    await t.enterText(_k('global-tag-name'), '人物');
    t.testTextInput.hide();
    await t.pumpAndSettle();
    await f.shot('M18', 'global-tag-rename');
    await f.tap('global-tag-confirm');
    expect(find.text('确认合并'), findsOneWidget);
    await f.tap('global-tag-confirm');
    expect(_k('tag-manager-row-银发'), findsNothing);
    final repo = f.container.read(artworkRepositoryProvider);
    expect((await repo.getBookmarkDetail('silver')).tags, ['人物']);
    await f.menu('tag-manager-row-人物', 'tag-delete');
    await f.shot('M19', 'global-tag-delete');
    await f.tap('global-tag-confirm');
    final kept = await repo.getBookmarkDetail('silver');
    expect(kept.isBookmarked, isTrue);
    expect(kept.tags, isEmpty);
    expect((await repo.getBookmarkDetail('night')).tags, ['夜景']);
  });
  testWidgets('W2.5 W2.6 W2.7 cancel or resume only the original action', (
    t,
  ) async {
    final f = _Preview(t);
    await f.mount('/novels');
    await f.menu('nt-tag-银月', 'nt-delete');
    await f.shot('W2.7', 'nt-login-preview');
    await f.tap('nt-login-later');
    expect(_k('nt-tag-银月'), findsOneWidget);
    await f.menu('nt-tag-银月', 'nt-rename');
    await f.tap('nt-login-preview');
    await t.enterText(_k('global-tag-name'), '月光');
    t.testTextInput.hide();
    await t.pumpAndSettle();
    await f.shot('W2.5', 'global-tag-rename');
    await f.tap('global-tag-confirm');
    expect(find.text('确认合并'), findsOneWidget);
    await f.tap('global-tag-confirm');
    await f.menu('nt-tag-月光', 'nt-delete');
    await f.shot('W2.6', 'global-tag-delete');
    await f.tap('global-tag-confirm');
    final repo = f.container.read(novelRepositoryProvider);
    expect((await repo.bookmarkDetail('810001')).tags, ['短篇']);
    expect((await repo.bookmarkDetail('810003')).isBookmarked, isTrue);
    expect(_k('nt-tag-月光'), findsNothing);
  });
  testWidgets(
    'L10 L11 add, browse with restricted actions, cancel and unblock',
    (t) async {
      final f = _Preview(t);
      await f.mount('/blocks');
      await f.tap('blocking-add');
      await t.enterText(_k('blocking-search-input'), '冰宫');
      await t.testTextInput.receiveAction(TextInputAction.search);
      await t.pump(const Duration(milliseconds: 310));
      await t.pumpAndSettle();
      await f.tap('blocking-add-artist-demo-artist-asylum');
      await f.shot('block-add', 'block-confirm');
      await f.tap('block-confirm');
      await t.binding.handlePopRoute();
      await t.pumpAndSettle();
      await t.tap(
        find
            .descendant(
              of: _k('blocked-demo-artist-asylum'),
              matching: find.byType(InkWell),
            )
            .first,
      );
      await settleImageWidgets(t);
      await f.shot('L10', 'block-artist-banner');
      expect(
        t
            .widget<OutlinedButton>(_k('artist-follow-demo-artist-asylum'))
            .onPressed,
        isNull,
      );
      await f.tap('artwork-open-silver');
      await f.shot('L11', 'block-work-banner');
      expect(t.widget<TextButton>(_k('bookmark-silver')).onPressed, isNull);
      expect(
        t.widget<TextButton>(_k('artwork-comments-silver')).onPressed,
        isNull,
      );
      await f.tap('block-banner-remove');
      await t.tap(find.text('取消'));
      await t.pumpAndSettle();
      expect(_k('block-work-banner'), findsOneWidget);
      await f.tap('block-banner-remove');
      await f.tap('block-confirm');
      expect(_k('block-work-banner'), findsNothing);
      expect(
        t.widget<TextButton>(_k('artwork-comments-silver')).onPressed,
        isNotNull,
      );
      await f.tap('detail-back');
      expect(_k('block-artist-banner'), findsNothing);
    },
  );
}

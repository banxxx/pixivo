import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/app/router.dart';
import 'package:pixivo/features/content_control/application/blocking_scope.dart';
import 'package:pixivo/features/content_control/application/demo_blocks.dart';
import 'package:pixivo/features/history/application/history_controller.dart';
import 'package:pixivo/features/history/domain/history_entry.dart';
import 'package:pixivo/features/content_control/application/content_control_providers.dart';
import 'package:pixivo/features/content_control/domain/content_controls.dart';
import 'package:pixivo/features/artworks/domain/artwork.dart';
import 'package:pixivo/features/artworks/domain/artwork_tag.dart';
import 'package:pixivo/features/artworks/domain/image_size.dart';
import 'package:pixivo/features/artworks/presentation/widgets/artwork_bookmark_control.dart';
import 'package:pixivo/core/pagination/page_result.dart';
import 'package:pixivo/features/artists/domain/artist_preview.dart';
import 'package:pixivo/features/artworks/domain/artist.dart';
import 'package:pixivo/features/novels/domain/novel.dart';
import 'package:pixivo/features/settings/domain/app_preferences.dart';
import 'package:pixivo/shared/widgets/app_image.dart';

import '../../support/image_loading.dart';
import '../../support/search_fakes.dart';

void main() {
  testWidgets('search boards preserve geometry across themes', (t) async {
    final oldShadows = debugDisableShadows;
    debugDisableShadows = false;
    addTearDown(() => debugDisableShadows = oldShadows);
    await t.runAsync(() async {
      for (final font in {
        'Noto Sans SC': 'assets/fonts/NotoSansSC.ttf',
        'Noto Sans JP': 'assets/fonts/NotoSansJP.ttf',
        'Inter': 'assets/fonts/Inter.ttf',
        'MaterialIcons': 'fonts/MaterialIcons-Regular.otf',
      }.entries) {
        await (FontLoader(
          font.key,
        )..addFont(rootBundle.load(font.value))).load();
      }
    });
    t.view.devicePixelRatio = 1;
    t.view.padding = const FakeViewPadding(top: 44, bottom: 34);
    t.view.viewPadding = const FakeViewPadding(top: 44, bottom: 34);
    addTearDown(t.view.reset);
    addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);

    SearchFixture? fixture;
    final boundary = GlobalKey();
    final output = Directory(
      '../artifacts/ui-implementation/search-review/app',
    );
    await t.runAsync(() => output.create(recursive: true));
    final geometry = <String, Map<String, List<double>>>{};

    Future<void> unmount() async {
      await t.pumpWidget(const SizedBox.shrink());
      await t.pump();
      fixture?.dispose();
      fixture = null;
    }

    addTearDown(unmount);

    Future<void> mount({
      String word = '万圣节',
      bool empty = false,
      bool large = false,
      bool dark = false,
      bool sample = false,
      String? gate,
    }) async {
      await unmount();
      fixture = SearchFixture(
        userId: 'synthetic-search-layout-user',
        sample: sample || gate == 'L8',
      );
      fixture!.preferences.value = AppPreferences(
        appearance: large || dark ? AppAppearance.dark : AppAppearance.light,
      );
      if (gate == 'L12') {
        fixture!.controls.value = LocalContentControls(
          rules: [
            HiddenContentRule(
              kind: HiddenContentKind.artwork,
              value: 'synthetic-search-2',
            ),
          ],
        );
      }
      fixture!.artworks.onSearch = (query, cursor, signal) async =>
          PageResult<Artwork>(
            items: [
              if (gate == 'L8')
                Artwork(
                  id: 'muted-search',
                  title: '屏蔽测试作品',
                  artist: searchDetails[5].artwork.artist,
                  images: searchDetails[5].artwork.images,
                  isMuted: true,
                  kind: ArtworkKind.illustration,
                ),
              if (!empty)
                for (final i in [0, 1, 2, 3])
                  Artwork(
                    id: 'synthetic-search-$i',
                    title: ['万圣夜', '夜行电车', '窗边', '信笺'][i],
                    artist: i == 3
                        ? const Artist(id: 'synthetic-other', name: '合成画师')
                        : searchDetails[i].artwork.artist,
                    images: searchDetails[[2, 0, 1, 3][i]].artwork.images,
                    size: ImageSize(
                      width: 173,
                      height: [170, 180, 190, 150][i],
                    ),
                    kind: ArtworkKind.illustration,
                    aiType: i == 0 ? 2 : 1,
                    pageCount: i == 1 ? 4 : 1,
                    isBookmarked: false,
                    tags: [
                      for (final tag in ['万圣节', '南瓜', '哥特', '角色扮演'])
                        ArtworkTag(name: tag),
                    ],
                  ),
            ],
          );
      fixture!.novels.onFetch = (query, cursor, signal) async => PageResult(
        items: [
          if (!empty)
            for (var i = 0; i < 5; i++)
              Novel(
                id: '${810001 + i}',
                title: ['银月纪事', '晚风中的城市', '归途手记', '纸间月光', '白昼来信'][i],
                author: Artist(
                  id: 'synthetic-layout-author-$i',
                  name: '合成作者 ${i + 1}',
                ),
                cover: Uri.parse(
                  'asset:///assets/demo/${['night', 'pumpkin', 'lace', 'window', 'twins'][i]}.webp',
                ),
                tags: const ['奇幻', '日常'],
                textLength: [32000, 31000, 54000, 20000, 38000][i],
                bookmarkCount: [24000, 19000, 16000, 11000, 9804][i],
                isBookmarked: false,
              ),
        ],
      );
      fixture!.artists.onFetch = (query, cursor, signal) async => PageResult(
        items: [
          for (var i = 0; i < 6; i++)
            ArtistPreview(
              artist: Artist(
                id: 'synthetic-layout-user-$i',
                name: '合成用户 ${i + 1}',
                avatarUrl: Uri.parse(
                  'asset:///assets/demo/${['night', 'pumpkin', 'lace', 'window', 'twins', 'silver'][i]}.webp',
                ),
                isFollowed: i.isOdd,
              ),
              accountName: 'synthetic_user_${i + 1}',
            ),
        ],
      );
      t.view.physicalSize = large ? const Size(320, 568) : const Size(390, 844);
      t.view.resetViewInsets();
      t.platformDispatcher.textScaleFactorTestValue = large ? 2 : 1;
      await t.pumpWidget(fixture!.app(captureKey: boundary));

      await settleImageWidgets(t);
      if (gate == 'L8') {
        final container = fixture!.container;
        expect(
          container
              .read(demoBlocksProvider.notifier)
              .change(
                searchDetails.first.artwork.artist,
                block: true,
                scope: container.read(blockingScopeProvider),
              ),
          isTrue,
        );
      }
      fixture!.container
          .read(appRouterProvider)
          .push('/search?word=${Uri.encodeComponent(word)}');
      await settleImageWidgets(t);
      await t.pumpAndSettle();
    }

    Future<void> tap(String key) async {
      final finder = find.byKey(ValueKey(key));
      await t.ensureVisible(finder);
      await t.pumpAndSettle();
      await t.tap(finder);
      await settleImageWidgets(t);
    }

    Future<void> capture(String name, [List<String> keys = const []]) async {
      await settleImageWidgets(t);
      expect(t.takeException(), isNull, reason: name);
      geometry[name] = {
        for (final key in keys)
          key: (() {
            final rect = t.getRect(find.byKey(ValueKey(key)));
            return [rect.left, rect.top, rect.width, rect.height];
          })(),
      };
      await t.runAsync(() async {
        final image =
            await (boundary.currentContext!.findRenderObject()!
                    as RenderRepaintBoundary)
                .toImage(pixelRatio: 1);
        try {
          final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
          await File('${output.path}/$name.png')
              .writeAsBytes(bytes!.buffer.asUint8List());
          await File(
            '${output.path}/geometry.json',
          ).writeAsString(const JsonEncoder.withIndent('  ').convert(geometry));
        } finally {
          image.dispose();
        }
      });
    }

    Future<void> review(
      String board,
      List<String> keys, {
      bool dark = false,
    }) async {
      await capture(dark ? '$board-dark' : board, [
        'search-field-surface',
        'search-tabs',
        ...keys,
      ]);
    }

    for (final dark in [false, true]) {
      await mount(word: '', dark: dark);
      final history = fixture!.container.read(
        historyControllerProvider.notifier,
      );
      for (final word in ['夜景', '原神', 'SukeP', '双胞胎', '蓝色 少女']) {
        await history.recordSearch(word, kind: SearchHistoryKind.artworks);
      }
      FocusManager.instance.primaryFocus?.unfocus();
      await settleImageWidgets(t);
      Rect chipRect(String word) {
        final chip = find.byKey(
          ValueKey(('search-history', SearchHistoryKind.artworks, word)),
        );
        return t.getRect(
          find.descendant(of: chip, matching: find.byType(DecoratedBox)),
        );
      }

      final lastChip = chipRect('夜景');
      expect(lastChip.top, 191);
      expect(lastChip.left - chipRect('原神').right, closeTo(8, 0.1));
      await review('E1', [
        'search-recent-header',
        'search-trending-header',
        'search-trend-夜景',
        'search-trend-thumb-夜景',
        'search-popular-header',
        'search-popular-cover-synthetic-search-0',
      ], dark: dark);
      await mount(dark: dark);
      final resultKeys = [
        'search-result-meta',
        'search-related-tags',
        'search-related-artists',
        'search-related-artist-synthetic-layout-user-0',
        'artwork-open-synthetic-search-0',
        'artwork-open-synthetic-search-1',
        'artwork-open-synthetic-search-2',
        'artwork-open-synthetic-search-3',
      ];
      await review('E2', resultKeys, dark: dark);
      expect(find.text('相关画师'), findsOneWidget);
      await tap('search-sort');
      await review('F1', [
        'search-sort-menu',
        'search-sort-combined',
        'search-sort-latest',
        'search-sort-oldest',
        'search-sort-popular',
      ], dark: dark);
      await t.tapAt(const Offset(24, 320));
      await t.pumpAndSettle();
      await tap('search-filter');
      await t.enterText(
        find.byKey(const ValueKey('search-min-bookmarks')),
        '100',
      );
      await t.enterText(
        find.byKey(const ValueKey('search-max-bookmarks')),
        '1000',
      );
      FocusManager.instance.primaryFocus?.unfocus();
      await t.pumpAndSettle();
      final body = find.descendant(
        of: find.byKey(const ValueKey('search-filter-body')),
        matching: find.byType(Scrollable),
      );
      if (body.evaluate().isNotEmpty) {
        t.state<ScrollableState>(body.first).position.jumpTo(0);
      }
      final premiumNote = t.getRect(find.text('热门排序与部分筛选需要 Pixiv Premium'));
      expect(premiumNote.left, 33);
      expect(premiumNote.center.dy, closeTo(733, 1));
      expect(
        premiumNote.bottom,
        lessThan(
          t.getRect(find.byKey(const ValueKey('search-filter-apply'))).top,
        ),
      );
      await review('E3', [
        'search-filter-sheet',
        'search-filter-close',
        'search-min-bookmarks',
        'search-max-bookmarks',
        'search-min-bookmarks-surface',
        'search-max-bookmarks-surface',
        'search-filter-apply',
        'search-filter-cancel',
      ], dark: dark);
      await tap('search-filter-cancel');
      await mount(empty: true, dark: dark);
      await tap('search-filter');
      await tap('search-filter-target-SearchTarget.titleAndCaption');
      await tap('search-filter-period-SearchPeriod.week');
      await tap('search-filter-apply');
      await review('F2', [
        'search-result-meta',
        'search-empty-icon',
        'search-empty-title',
        'search-empty-reset',
      ], dark: dark);
      await mount(word: '银月', dark: dark);
      await tap('search-kind-novels');
      final novelKeys = [
        'search-result-meta',
        'search-novel-row-810001',
        'search-novel-cover-810001',
        'search-novel-row-810002',
      ];
      await review('U2.4', novelKeys, dark: dark);
      await tap('search-novel-filter');
      await review('U2.6', [
        'search-novel-target-sheet',
        'nd-filter-apply',
        'nd-filter-cancel',
      ], dark: dark);
      await tap('nd-filter-cancel');
      await mount(word: '银月', dark: dark, sample: true);
      await tap('search-kind-novels');
      await tap('search-sort');
      await tap('search-sort-combined');
      await review('F3', novelKeys, dark: dark);
      await mount(word: '银月', dark: dark, empty: true);
      await tap('search-kind-novels');
      await review('U2.5', [
        'search-empty-icon',
        'search-empty-title',
        'nd-empty-filter',
        'nd-empty-clear',
      ], dark: dark);
      await tap('search-empty-tag-夜景');
      expect(fixture!.novels.queries.last.word, '夜景');
      expect(
        fixture!.novels.queries.last.target,
        NovelSearchTarget.exactMatchForTags,
      );
      await mount(word: '月见里', dark: dark);
      await tap('search-kind-artists');
      await review('F4', [
        'search-result-meta',
        'search-user-synthetic-layout-user-0',
        'search-user-avatar-synthetic-layout-user-0',
        'artist-follow-synthetic-layout-user-0',
        'search-user-synthetic-layout-user-1',
      ], dark: dark);
      for (final status in ['L8', 'L12']) {
        await mount(dark: dark, gate: status);
        final hidden = status == 'L12';
        if (hidden) {
          final controls = fixture!.container.read(contentControlsProvider);
          expect(
            controls.isRestoring,
            isFalse,
            reason: 'local rule restoration',
          );
          expect(
            controls.value.rules.map((rule) => rule.value),
            contains('synthetic-search-2'),
            reason: 'saved local rule',
          );
        }
        final id = hidden ? 'synthetic-search-2' : 'muted-search';
        final card = find.byKey(ValueKey('content-card-$id'));
        final open = find.byKey(ValueKey('artwork-open-$id'));
        expect(card, hidden ? findsOneWidget : findsNothing);
        expect(
          find.text(hidden ? '窗边' : '屏蔽测试作品'),
          findsNothing,
          reason: 'suppressed work title in $status',
        );
        if (hidden) {
          // A local placeholder still opens the guarded detail page.
          expect(find.descendant(of: card, matching: open), findsOneWidget);
          for (final type in [AppImage, ArtworkBookmarkControl]) {
            expect(
              find.descendant(of: card, matching: find.byType(type)),
              findsNothing,
            );
          }
        } else {
          expect(open, findsNothing);
          expect(find.text('万圣夜'), findsOneWidget);
          expect(find.text('黑名单作者'), findsOneWidget);
        }

        expect(find.text('相关画师'), findsOneWidget);
        await review(status, [
          ...resultKeys,
          if (!hidden) 'blocked-author-synthetic-search-0',
          if (hidden) ...[
            'content-card-$id',
            'content-reveal-$id',
            'content-reveal-label-$id',
          ],
        ], dark: dark);
        if (hidden) {
          await tap('content-reveal-$id');
          expect(card, findsNothing);
          expect(find.text('窗边'), findsOneWidget);
          final controls = fixture!.container.read(contentControlsProvider);
          expect(controls.revealed, contains(id));
          expect(controls.value.rules.single.value, id);
        }
      }
    }
    await mount(large: true);
    await tap('search-sort');
    await capture('F1-narrow-dark-large', ['search-sort-menu']);
  });
}

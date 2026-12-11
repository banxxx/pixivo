import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/app/router.dart';
import 'package:pixivo/core/pagination/page_result.dart';
import 'package:pixivo/features/artists/domain/artist_preview.dart';
import 'package:pixivo/features/artworks/domain/artist.dart';
import 'package:pixivo/features/novels/domain/novel.dart';
import 'package:pixivo/features/settings/domain/app_preferences.dart';

import '../../support/image_loading.dart';
import '../../support/search_fakes.dart';

void main() {
  testWidgets('F1-F4 search results representative layouts', (t) async {
    final oldShadows = debugDisableShadows;
    debugDisableShadows = false;
    addTearDown(() => debugDisableShadows = oldShadows);
    await t.runAsync(() async {
      for (final font in {
        'Noto Sans SC': 'assets/fonts/NotoSansSC.ttf',
        'Noto Sans JP': 'assets/fonts/NotoSansJP.ttf',
        'Inter': 'assets/fonts/Inter.ttf',
        'MaterialIcons': 'E:/Flutter/flutter_windows_3.50.1-stable/flutter/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
      }.entries) {
        final bytes = await File(font.value).readAsBytes();
        await (FontLoader(
          font.key,
        )..addFont(Future.value(ByteData.sublistView(bytes)))).load();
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
      '../artifacts/ui-implementation/search-results-layout-app-2026-12-10',
    );
    await t.runAsync(() => output.create(recursive: true));
    final geometry = <String, Object>{};

    Future<void> unmount() async {
      await t.pumpWidget(const SizedBox.shrink());
      await t.pump();
      fixture?.dispose();
      fixture = null;
    }

    addTearDown(unmount);

    Future<void> mount({bool empty = false, bool large = false}) async {
      await unmount();
      fixture = SearchFixture(userId: 'synthetic-search-layout-user');
      fixture!.preferences.value = AppPreferences(
        appearance: large ? AppAppearance.dark : AppAppearance.light,
      );
      if (empty) {
        fixture!.artworks.onSearch = (query, cursor, signal) async =>
            PageResult(items: []);
      }
      fixture!.novels.onFetch = (query, cursor, signal) async => PageResult(
        items: [
          for (var i = 0; i < 5; i++)
            Novel(
              id: '${810001 + i}',
              title: ['夜景故事', '晚风中的城市', '归途手记', '纸间月光', '白昼来信'][i],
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
      fixture!.container.read(appRouterProvider).push('/search?word=夜景');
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

    await mount();
    await tap('search-sort');
    expect(find.byKey(const ValueKey('search-sort-menu')), findsOneWidget);
    await capture('F1', [
      'search-sort-menu',
      'search-sort-latest',
      'search-sort-oldest',
    ]);

    await mount(large: true);
    await tap('search-sort');
    expect(find.byKey(const ValueKey('search-sort-menu')), findsOneWidget);
    await capture('F1-narrow-dark-large', ['search-sort-menu']);

    await mount(empty: true);
    await tap('search-filter');
    await tap('search-filter-target-SearchTarget.titleAndCaption');
    await tap('search-filter-period-SearchPeriod.week');
    await tap('search-filter-apply');
    expect(find.byKey(const ValueKey('search-empty-reset')), findsOneWidget);
    await capture('F2', [
      'search-empty-icon',
      'search-empty-title',
      'search-empty-reset',
    ]);

    await mount();
    await tap('search-kind-novels');
    expect(
      find.byKey(const ValueKey('search-novel-row-810001')),
      findsOneWidget,
    );
    await capture('F3', ['search-novel-row-810001']);

    await mount();
    await tap('search-kind-artists');
    expect(
      find.byKey(const ValueKey('search-user-synthetic-layout-user-0')),
      findsOneWidget,
    );
    await capture('F4', [
      'search-user-synthetic-layout-user-0',
      'artist-follow-synthetic-layout-user-0',
    ]);
  });
}

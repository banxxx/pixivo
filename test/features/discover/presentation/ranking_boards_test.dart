import 'dart:convert';

import 'package:pixivo/core/errors/app_failure.dart';
import 'package:pixivo/features/artworks/domain/artist.dart';
import 'package:pixivo/features/artworks/domain/feed_query.dart';
import 'package:pixivo/features/novels/application/novel_ranking_providers.dart';
import 'package:pixivo/features/novels/domain/novel.dart';

import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/app/router.dart';
import 'package:pixivo/core/pagination/page_result.dart';
import 'package:pixivo/features/artworks/domain/artwork.dart';
import 'package:pixivo/features/artworks/domain/artwork_tag.dart';

import 'package:pixivo/features/settings/domain/app_preferences.dart';

import '../../../support/image_loading.dart';
import '../../../support/main_discovery_fakes.dart';
import '../../../support/rankings_fakes.dart';
import '../../../support/novel_ranking_fakes.dart';
import '../../../support/rate_limit_fakes.dart';

void main() {
  testWidgets('ranking boards preserve geometry and actions across themes', (
    tester,
  ) async {
    final oldShadows = debugDisableShadows;
    debugDisableShadows = false;
    addTearDown(() => debugDisableShadows = oldShadows);
    await tester.runAsync(() async {
      for (final font in {
        'Noto Sans SC': 'assets/fonts/NotoSansSC.ttf',
        'Noto Sans JP': 'assets/fonts/NotoSansJP.ttf',
        'Inter': 'assets/fonts/Inter.ttf',
      }.entries) {
        final bytes = await File(font.value).readAsBytes();
        await (FontLoader(
          font.key,
        )..addFont(Future.value(ByteData.sublistView(bytes)))).load();
      }
    });
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    tester.view.padding = const FakeViewPadding(top: 44, bottom: 34);
    tester.view.viewPadding = const FakeViewPadding(top: 44, bottom: 34);
    addTearDown(tester.view.reset);

    final output = Directory(
      '../artifacts/ui-implementation/rankings-review/app',
    );
    await tester.runAsync(() => output.create(recursive: true));
    final geometry = <String, Map<String, List<double>>>{};
    var boundary = GlobalKey();
    Finder key(String name) => find.byKey(ValueKey(name));
    Future<void> tap(String id) async {
      await tester.ensureVisible(key(id));
      await tester.tap(key(id));
      await settleImageWidgets(tester);
    }

    Future<void> capture(String name, bool dark, List<String> controls) async {
      final id = dark ? '$name-dark' : name;
      final bounds = <String, List<double>>{};
      for (final k in controls) {
        expect(key(k), findsOneWidget, reason: '$id $k');
        final rect = tester.getRect(key(k));
        bounds[k] = [rect.left, rect.top, rect.width, rect.height];
      }
      geometry[id] = bounds;
      final target =
          boundary.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      await tester.runAsync(() async {
        final image = await target.toImage();
        final data = await image.toByteData(format: ui.ImageByteFormat.png);
        image.dispose();
        await File('${output.path}/$id.png')
            .writeAsBytes(data!.buffer.asUint8List());
      });
      expect(tester.takeException(), isNull, reason: id);
    }

    for (final dark in [false, true]) {
      var now = DateTime.utc(2026, 12, 3, 3);
      final art = RankingsFixture(clock: () => now, samplePeriods: true);
      if (dark) {
        art.preferences.value = const AppPreferences(
          appearance: AppAppearance.dark,
        );
      }
      const order = [0, 2, 1, 4, 3, 5];
      const counts = [24000, 19000, 16000, 12000, 9804, 8621];
      const tags = ['夜景', '奇幻', '少女', '日常', '肖像', '双胞胎'];
      art.artworks.onRanking = (query, _, _) async {
        final items = <Artwork>[];
        for (final (i, j) in order.indexed) {
          final sample = mainDiscoveryDetails[j].artwork;
          items.add(
            Artwork(
              id: sample.id,
              title: sample.title,
              artist: sample.artist,
              images: sample.images,
              kind: i == 5 ? ArtworkKind.manga : ArtworkKind.illustration,
              isBookmarked: false,
              bookmarkCount: counts[i],
              aiType: query.mode == RankingMode.dayAi ? 2 : 1,
              pageCount:
                  i == 0 &&
                      (query.mode == RankingMode.week ||
                          query.mode == RankingMode.dayAi)
                  ? 8
                  : 1,
              tags: [ArtworkTag(name: tags[i])],
            ),
          );
        }
        return PageResult(items: items);
      };
      art.go('/home');
      boundary = GlobalKey();
      await tester.pumpWidget(art.app(captureKey: boundary));
      await settleImageWidgets(tester);
      art.container.read(appRouterProvider).push('/rankings');
      await settleImageWidgets(tester);
      for (final (index, name, sheet) in [
        (0, 'C1', 'C2'),
        (1, 'C3', 'C4'),
        (2, 'D1', 'D2'),
        (5, 'D3', ''),
      ]) {
        if (index != 0) await tap('ranking-mode-$index');
        await capture(name, dark, [
          'ranking-date-pill',
          'ranking-row-synthetic-main-0',
          'ranking-first-synthetic-main-0',
          if (index == 1 || index == 5) 'ranking-pages-synthetic-main-0',
        ]);
        if (sheet.isEmpty) continue;
        await tap('ranking-date');
        await capture(sheet, dark, [
          'ranking-date-sheet',
          'ranking-prev-month',
          'ranking-next-month',
          'ranking-date-apply',
          'ranking-date-cancel',
          'ranking-calendar-note',
          if (index == 0) 'ranking-selected-day',
          if (index == 1) 'ranking-week-tile-2026-11-30',
          if (index == 1) 'ranking-this-week',
          if (index == 2) 'ranking-month-2026-12',
        ]);
        if (sheet == 'C4') {
          Border? weekBorder(String monday) {
            final row = tester.widget<Container>(
              key('ranking-week-tile-$monday'),
            );
            final decoration = row.foregroundDecoration as BoxDecoration?;
            return decoration?.border as Border?;
          }

          final selectedBorder = dark
              ? Border.all(color: const Color(0xFF6E91CC))
              : null;
          expect(weekBorder('2026-11-30'), selectedBorder);
          expect(weekBorder('2026-11-23'), isNull);
          await tap('ranking-week-2026-11-23');
          expect(weekBorder('2026-11-30'), isNull);
          expect(weekBorder('2026-11-23'), selectedBorder);
          expect(key('ranking-this-week'), findsOneWidget);
        }
        await tap('ranking-date-close');
      }
      await tap('ranking-mode-0');
      now = DateTime.utc(2026, 12, 2, 3);
      await tap('ranking-filter');
      await capture('D4', dark, [
        'ranking-filter-sheet',
        'ranking-filter-apply',
        'ranking-filter-ai',
      ]);
      await tap('ranking-filter-cancel');
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
      art.dispose();
      const covers = [
        'night',
        'night',
        'pumpkin',
        'lace',
        'window',
        'twins',
        'silver',
      ];
      const titles = ['银月纪事', '月落之城', '夜行手记', '银色序曲', '纸月', '白昼梦', '银月纪事'];
      const authors = ['SikeP', '月见里', '白鲸', 'SikeP', '灯芯', '潮汐', '灰羽'];
      const likes = [24000, 19000, 16000, 14000, 11000, 9804, 8621];
      const lengths = [46000, 31000, 54000, 32000, 20000, 38000, 46000];
      final novels = [
        for (var i = 0; i < covers.length; i++)
          Novel(
            id: '${830001 + i}',
            title: titles[i],
            author: Artist(id: '830100', name: authors[i]),
            tags: const ['奇幻'],
            cover: Uri.parse('asset:///assets/demo/${covers[i]}.webp'),
            textLength: lengths[i],
            bookmarkCount: likes[i],
          ),
      ];
      for (final scene in [
        'U1',
        'U1.4',
        'U1.5',
        'U1.6',
        'Z2.3',
        'Z2.4',
        'Z3.3',
      ]) {
        final remote = LimitedRanking()
          ..rows = (scene == 'U1.4' ? <Novel>[] : novels)
          ..fail = scene == 'U1.5'
          ..failMore = scene == 'U1.6'
          ..hasMore = scene == 'U1.6' || scene.startsWith('Z2');
        if (scene == 'Z3.3') {
          remote.limit = const AppFailure(AppFailureKind.serviceUnavailable);
        }
        final fixture = RankingFixture(remote: remote)..now = now;
        boundary = GlobalKey();
        await fixture.mount(
          tester,
          date: '2026-12-02',
          dark: dark,
          captureKey: boundary,
        );
        if (scene.startsWith('Z2')) remote.limit = syntheticRateLimit;
        if (scene == 'Z2.3') {
          await fixture.container
              .read(novelRankingFeedProvider(fixture.query).notifier)
              .refresh();
          await settleImageWidgets(tester);
        }
        if (scene == 'U1.6' || scene == 'Z2.4') await tap('nr-more');
        if (scene == 'Z2.4') {
          await tester.drag(find.byType(ListView), const Offset(0, -420));
          await settleImageWidgets(tester);
        }
        const list = [
          'nr-date-pill',
          'nr-hero-830001',
          'nr-row-830002',
          'nr-cover-830002',
          'nr-footer',
        ];
        await capture(scene, dark, switch (scene) {
          'U1.4' || 'U1.5' => [
            'nr-date-pill',
            'nr-status-icon',
            'nr-primary',
            'nr-footer',
          ],
          'Z3.3' => ['nr-date-pill', 'nr-service-icon', 'nr-primary'],
          'Z2.3' => [
            ...list,
            'nr-rate-refresh',
            'nr-rate-refresh-icon',
            'nr-rate-refresh-body',
          ],
          'Z2.4' => [
            'nr-date-pill',
            'nr-row-830002',
            'nr-rate-append',
            'nr-rate-append-icon',
            'nr-rate-append-body',
          ],
          _ => list,
        });
        if (scene == 'U1') {
          await tap('nr-date');
          await capture('U1.3', dark, [
            'nr-date-sheet',
            'nr-month-prev',
            'nr-selected-day',
            'nr-date-apply',
            'nr-date-cancel',
          ]);
          await tap('nr-date-cancel');
          for (final (mode, board) in [
            ('week', 'U1.1'),
            ('month', 'U1.2'),
            ('weekRookie', 'U1.7'),
          ]) {
            await tap('nr-mode-$mode');
            await capture(board, dark, list);
            expect(fixture.query.date, '2026-12-02');
          }
        }
        await fixture.dispose(tester);
      }
    }
    expect(geometry, hasLength(38));
    await tester.runAsync(
      () => File('../artifacts/ui-implementation/rankings-review/geometry.json')
          .writeAsString(const JsonEncoder.withIndent('  ').convert(geometry)),
    );
    for (final entry in geometry.entries) {
      final bounds = entry.value;
      final page = entry.key.replaceFirst('-dark', '');
      void checkRect(String id, Rect target) {
        final actual = bounds[id]!;
        final expected = [target.left, target.top, target.width, target.height];
        for (var i = 0; i < expected.length; i++) {
          expect(
            actual[i],
            closeTo(expected[i], .55),
            reason: '${entry.key} $id',
          );
        }
      }

      if (bounds.containsKey('ranking-date-pill')) {
        final pillWidth = switch (page) {
          'C3' => 169.0,
          'D1' => 128.0,
          _ => 147.0,
        };
        checkRect('ranking-date-pill', Rect.fromLTWH(16, 140, pillWidth, 33));
      }
      if (bounds.containsKey('nr-date-pill')) {
        checkRect('nr-date-pill', const Rect.fromLTWH(16, 140, 147, 33));
      }
      if (page == 'C4') {
        checkRect(
          'ranking-week-tile-2026-11-30',
          const Rect.fromLTWH(16, 464, 358, 44),
        );
        checkRect('ranking-this-week', const Rect.fromLTWH(322, 477, 40, 18));
      }
      if (page == 'D2') {
        checkRect(
          'ranking-month-2026-12',
          const Rect.fromLTWH(261.33, 638, 112.67, 48),
        );
      }
      if (page == 'U1.3') {
        checkRect('nr-selected-day', const Rect.fromLTWH(120, 488, 46, 44));
      }
      if (page == 'U1.4' || page == 'U1.5') {
        checkRect('nr-primary', const Rect.fromLTWH(85, 532, 220, 48));
      }
      if (page == 'Z2.3') {
        checkRect('nr-rate-refresh', const Rect.fromLTWH(16, 183, 358, 64));
      }
      if (page == 'Z2.4') {
        checkRect('nr-rate-append', const Rect.fromLTWH(16, 716, 358, 64));
      }
      for (final key in ['ranking-row-synthetic-main-0', 'nr-hero-830001']) {
        if (!bounds.containsKey(key)) continue;
        expect(
          bounds[key]![1],
          closeTo(entry.key.startsWith('Z2.3') ? 255 : 183, .55),
          reason: entry.key,
        );
        expect(
          bounds[key]![3],
          closeTo(key == 'ranking-row-synthetic-main-0' ? 88 : 96, .55),
          reason: entry.key,
        );
      }
      for (final key in [
        'ranking-date-sheet',
        'nr-date-sheet',
        'ranking-filter-sheet',
      ]) {
        if (bounds.containsKey(key)) {
          expect(bounds[key], [0, 340, 390, 504], reason: entry.key);
        }
      }
    }
  });
}

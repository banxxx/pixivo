import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/app/router.dart';
import 'package:pixivo/features/artworks/data/demo_artworks.dart';
import 'package:pixivo/features/content_control/application/content_control_providers.dart';
import 'package:pixivo/features/content_control/domain/content_controls.dart';
import 'package:pixivo/features/manga/application/manga_reading_providers.dart';
import 'package:pixivo/features/manga/domain/manga_reading.dart';

import '../../support/image_loading.dart';
import '../../support/manga_fakes.dart';
import '../../support/manga_flow.dart';

void main() {
  for (final rawPage in ['-1', 'bad', '99']) {
    testWidgets('invalid reader route page=$rawPage is rejected', (
      tester,
    ) async {
      final container = await mountMangaApp(tester);
      container
          .read(appRouterProvider)
          .push('/artworks/demo-chapter-1/read?page=$rawPage');
      await settleImageWidgets(tester);
      expect(find.text('页码无效，请返回后重新选择'), findsOneWidget);
      expect(container.read(mangaReadingProvider).library?.entries, isEmpty);
    });
  }
  testWidgets('wide spread label agrees with restored odd logical page', (
    tester,
  ) async {
    final local = FakeMangaReadingRepository()
      ..library = MangaReadingLibrary(
        preferences: const MangaReadingPreferences(doublePage: true),
        entries: [
          MangaReadingProgress(
            artwork: demoMangaDetails.first.artwork,
            pageIndex: 1,
            pageCount: 4,
            updatedAt: DateTime.utc(2026),
          ),
        ],
      );
    final container = await mountMangaApp(
      tester,
      local: local,
      size: const Size(900, 600),
    );
    container.read(appRouterProvider).push('/artworks/demo-chapter-1/read');
    await settleImageWidgets(tester);
    await revealMangaControls(tester);
    expect(find.text('1–2 / 4'), findsOneWidget);
    await tester.tap(find.byTooltip('下一页'));
    await settleImageWidgets(tester);
    expect(find.text('3–4 / 4'), findsOneWidget);
    expect(local.library.entries.single.pageIndex, 2);
    expect(tester.takeException(), isNull);
  });
  testWidgets('thumbnail jump selects original index after fast paging', (
    tester,
  ) async {
    final container = await mountMangaApp(tester);
    container.read(appRouterProvider).push('/artworks/demo-chapter-1/read');
    await settleImageWidgets(tester);
    await revealMangaControls(tester);
    for (var page = 0; page < 2; page++) {
      await tester.tap(find.byTooltip('下一页'));
      await tester.pump();
    }
    expect(find.text('3 / 4'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('manga-overview')));
    await settleImageWidgets(tester);
    await tester.scrollUntilVisible(
      find.byKey(const ValueKey('manga-index-3')),
      150,
      scrollable: find.descendant(
        of: find.byType(GridView),
        matching: find.byType(Scrollable),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('manga-index-3')));
    await settleImageWidgets(tester);
    expect(find.text('4 / 4'), findsOneWidget);
    await tester.tap(find.byTooltip('上一页'));
    await settleImageWidgets(tester);
    expect(find.text('3 / 4'), findsOneWidget);
    expect(
      container.read(mangaReadingProvider).library!.entries.single.pageIndex,
      2,
    );
    expect(tester.takeException(), isNull);
  });
  testWidgets(
    'finished chapter navigates to its actual next chapter and boundaries',
    (tester) async {
      final container = await mountMangaApp(tester);
      container
          .read(appRouterProvider)
          .push('/artworks/demo-chapter-1/read?page=3');
      await settleImageWidgets(tester);
      await revealMangaControls(tester);
      await tester.tap(find.text('读完本章'));
      await settleImageWidgets(tester);
      expect(find.text('本话已读完'), findsOneWidget);
      expect(find.text('第 2 章 · 阅读示例'), findsOneWidget);
      final next = find.byKey(const ValueKey('manga-continue-next'));
      await tester.ensureVisible(next);
      await tester.pumpAndSettle();
      await tester.tap(next);
      await settleImageWidgets(tester);
      await revealMangaControls(tester);
      expect(find.text('第 2 章 · 阅读示例'), findsOneWidget);
      expect(find.text('1 / 4'), findsOneWidget);
      expect(
        container
            .read(mangaReadingProvider)
            .library!
            .forArtwork('demo-chapter-1')!
            .completed,
        isTrue,
      );
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets('local hide stops the reader image subtree and new progress', (
    tester,
  ) async {
    final local = FakeMangaReadingRepository();
    final container = await mountMangaApp(tester, local: local);
    await container
        .read(contentControlsProvider.notifier)
        .addRule(
          HiddenContentRule(
            kind: HiddenContentKind.artwork,
            value: 'demo-chapter-1',
          ),
        );
    container.read(appRouterProvider).push('/artworks/demo-chapter-1/read');
    await settleImageWidgets(tester);
    expect(find.text('已本地屏蔽'), findsOneWidget);
    expect(local.writes, isEmpty);
    expect(find.text('1 / 4'), findsNothing);
  });
  testWidgets('small screen and large text retain reachable reading controls', (
    tester,
  ) async {
    final container = await mountMangaApp(
      tester,
      size: const Size(320, 568),
      textScale: 2,
    );
    container.read(appRouterProvider).push('/artworks/demo-chapter-1/read');
    await settleImageWidgets(tester);
    await revealMangaControls(tester);
    expect(find.byKey(const ValueKey('manga-page-jump')), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.tap(find.byTooltip('下一页'));
    await settleImageWidgets(tester);
    expect(find.text('2 / 4'), findsOneWidget);
  });
}

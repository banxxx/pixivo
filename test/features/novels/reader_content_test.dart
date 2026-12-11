import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/core/network/cancellation_signal.dart';
import 'package:pixivo/features/artworks/domain/bookmark_detail.dart';
import 'package:pixivo/features/novels/application/novel_providers.dart';
import 'package:pixivo/features/novels/application/novel_reading_providers.dart';
import 'package:pixivo/features/novels/data/novel_text_parser.dart';
import 'package:pixivo/features/novels/domain/novel_reading.dart';
import 'package:pixivo/shared/widgets/app_glyph.dart';

import '../../support/image_loading.dart';
import '../../support/novel_reader_fakes.dart';

class ContentRemote extends ReaderRemote {
  Completer<BookmarkDetail>? bookmarkGate;
  int checks = 0;
  @override
  Future<BookmarkDetail> bookmarkDetail(
    String id, {
    CancellationSignal? cancellation,
  }) {
    checks++;
    return bookmarkGate?.future ??
        super.bookmarkDetail(id, cancellation: cancellation);
  }
}

VoidCallback icon(WidgetTester t, String key) =>
    t.widget<IconButton>(readerKey(key)).onPressed!;
VoidCallback button(WidgetTester t, String key) =>
    t.widget<TextButton>(readerKey(key)).onPressed!;
VoidCallback toggle(WidgetTester t) =>
    t.widget<GestureDetector>(readerKey('reader-toggle-0')).onTap!;
Future<void> cover(WidgetTester t, ReaderFixture f) async {
  unawaited(f.router.push('/novels/810001'));
  await settleImageWidgets(t);
}

void main() {
  testWidgets(
    'immersive end directory remains usable and consumes the body tap',
    (t) async {
      final remote = ReaderRemote()
        ..documentValue = NovelTextParser().parse('810001', '合成末尾正文。');
      final f = await mountReader(t, remote: remote);
      toggle(t)();
      await settleImageWidgets(t);
      expect(readerKey('reader-header'), findsNothing);
      await readerTap(t, 'reader-end-directory');
      expect(readerKey('reader-directory-sheet'), findsOneWidget);
      await readerTap(t, 'reader-sheet-close');
      expect(readerKey('reader-header'), findsNothing);
      expect(f.local.library.entries.single.offset, 0);
      expect(t.takeException(), isNull);
    },
  );
  for (final target in ['heading', 'ruby', 'space']) {
    testWidgets(
      'reader $target tap toggles immersion without writing position',
      (t) async {
        final remote = ReaderRemote()
          ..documentValue = NovelTextParser().parse(
            '810001',
            '[chapter:合成标题]\n[[rb:合成 > ごうせい]]\n正文。\n[newpage]第二段。',
          );
        final f = await mountReader(t, remote: remote);
        final writes = f.local.progressWrites,
            offset = f.local.library.entries.single.offset;
        switch (target) {
          case 'heading':
            await t.tap(readerKey('reader-title'));
          case 'ruby':
            await t.tap(find.textContaining('ごうせい'));
          case 'space':
            await t.tapAt(const Offset(195, 600));
        }
        await settleImageWidgets(t);
        expect(readerKey('reader-header'), findsNothing);
        expect(readerKey('reader-bottom'), findsNothing);
        expect(f.local.progressWrites, writes);
        expect(f.local.library.entries.single.offset, offset);
        await readerTap(t, 'reader-show-controls');
        expect(readerKey('reader-header'), findsOneWidget);
        expect(f.local.library.entries.single.offset, offset);
      },
    );
  }
  testWidgets(
    'captured content toggle and restore callbacks each act once across mode changes',
    (t) async {
      final f = await mountReader(t);
      final hide = toggle(t);
      hide();
      hide();
      await settleImageWidgets(t);
      expect(readerKey('reader-header'), findsNothing);
      final show = t.widget<InkWell>(readerKey('reader-show-controls')).onTap!;
      show();
      show();
      await settleImageWidgets(t);
      hide();
      show();
      await t.pump();
      expect(readerKey('reader-header'), findsOneWidget);
      expect(f.local.library.entries.single.offset, 0);
    },
  );
  testWidgets(
    'system back in immersion reveals controls without leaving or changing completion',
    (t) async {
      final remote = ReaderRemote();
      final local = ReaderLocal()
        ..library = NovelLibrary(
          entries: [
            NovelProgress(
              novel: remote.detailValue!,
              offset: 0,
              fingerprint: remote.documentValue!.fingerprint,
              updatedAt: DateTime.utc(2026),
              completed: true,
            ),
          ],
        );
      final f = await mountReader(t, remote: remote, local: local);
      toggle(t)();
      await settleImageWidgets(t);
      final writes = local.progressWrites;
      await t.binding.handlePopRoute();
      await settleImageWidgets(t);
      expect(readerKey('reader-header'), findsOneWidget);
      expect(readerKey('reader-pages'), findsOneWidget);
      expect(local.progressWrites, writes);
      expect(local.library.entries.single.completed, true);
      expect(
        f.router.routeInformationProvider.value.uri.path,
        '/novels/810001/read',
      );
    },
  );
  testWidgets(
    'covered reader toolbar content and page callbacks cannot open dialogs or save new positions',
    (t) async {
      final remote = ContentRemote();
      final f = await mountReader(t, remote: remote);
      final actions = [
        icon(t, 'reader-settings'),
        icon(t, 'reader-toc'),
        icon(t, 'reader-bookmark'),
        button(t, 'reader-progress'),
        button(t, 'reader-next'),
        toggle(t),
      ];
      final changed = t
          .widget<PageView>(readerKey('reader-pages'))
          .onPageChanged!;
      await cover(t, f);
      final writes = f.local.progressWrites;
      for (final action in actions) {
        action();
      }
      changed(1);
      await t.pump();
      expect(f.local.progressWrites, writes);
      expect(remote.checks, 0);
      expect(find.text('合成小说详情 810001'), findsOneWidget);
      expect(readerKey('novel-bookmark-sheet'), findsNothing);
      expect(readerKey('reader-settings-sheet'), findsNothing);
      f.router.pop();
      await settleImageWidgets(t);
      expect(readerKey('reader-header'), findsOneWidget);
      expect(f.local.library.entries.single.offset, 0);
    },
  );
  for (final change in ['account', 'user', 'remote', 'local']) {
    testWidgets(
      'captured reader controls expire on $change replacement before another frame',
      (t) async {
        final f = await mountReader(t, remote: ContentRemote());
        final actions = [
          icon(t, 'reader-settings'),
          icon(t, 'reader-bookmark'),
          button(t, 'reader-progress'),
          button(t, 'reader-next'),
          toggle(t),
        ];
        f.change(
          account: change == 'account',
          userOnly: change == 'user',
          repository: change == 'remote' ? ContentRemote() : null,
          storage: change == 'local' ? ReaderLocal() : null,
        );
        for (final action in actions) {
          action();
        }
        await settleImageWidgets(t);
        expect(readerKey('reader-header'), findsOneWidget);
        expect(readerKey('reader-settings-sheet'), findsNothing);
        expect(readerKey('reader-progress-sheet'), findsNothing);
        expect(readerKey('novel-bookmark-sheet'), findsNothing);
        expect(f.local.library.entries.single.offset, 0);
        expect(f.remote.writes, 0);
        expect(t.takeException(), isNull);
      },
    );
  }
  for (final change in [
    'covered',
    'immersive',
    'account',
    'user',
    'remote',
    'local',
  ]) {
    testWidgets(
      'pending bookmark check cannot open a stale editor after $change',
      (t) async {
        final gate = Completer<BookmarkDetail>();
        final remote = ContentRemote()..bookmarkGate = gate;
        final f = await mountReader(t, remote: remote);
        icon(t, 'reader-bookmark')();
        await t.pump();
        expect(remote.checks, 1);
        switch (change) {
          case 'covered':
            await cover(t, f);
          case 'immersive':
            toggle(t)();
            await settleImageWidgets(t);
          case 'account':
            f.change(account: true);
          case 'user':
            f.change(userOnly: true);
          case 'remote':
            f.change(repository: ContentRemote());
          case 'local':
            f.change(storage: ReaderLocal());
        }
        gate.complete(BookmarkDetail(isBookmarked: false));
        await settleImageWidgets(t);
        expect(readerKey('novel-bookmark-sheet'), findsNothing);
        expect(remote.writes, 0);
        if (change == 'immersive') {
          expect(readerKey('reader-header'), findsNothing);
        }
        if (change == 'covered') {
          expect(find.text('合成小说详情 810001'), findsOneWidget);
        }
        expect(t.takeException(), isNull);
      },
    );
  }
  testWidgets(
    'duplicate bookmark clicks verify once and open one independent editor',
    (t) async {
      final gate = Completer<BookmarkDetail>();
      final remote = ContentRemote()..bookmarkGate = gate;
      final f = await mountReader(t, remote: remote);
      final action = icon(t, 'reader-bookmark');
      action();
      action();
      await t.pump();
      expect(remote.checks, 1);
      gate.complete(BookmarkDetail(isBookmarked: false));
      await settleImageWidgets(t);
      final verified = f.container.read(
        novelActionProvider((kind: NovelActionKind.bookmark, id: '810001')),
      );
      expect(verified.failure, isNull);
      expect(verified.busy, false);
      expect(verified.value, false);
      expect(readerKey('novel-bookmark-sheet'), findsOneWidget);
      expect(readerKey('novel-bookmark-save'), findsOneWidget);
      action();
      await t.pump();
      expect(remote.checks, 1);
      expect(remote.writes, 0);
    },
  );
  testWidgets(
    'hidden reader toolbar callbacks cannot reopen settings progress or bookmarks',
    (t) async {
      final remote = ContentRemote();
      await mountReader(t, remote: remote);
      final actions = [
        icon(t, 'reader-settings'),
        icon(t, 'reader-toc'),
        icon(t, 'reader-bookmark'),
        button(t, 'reader-progress'),
      ];
      toggle(t)();
      await settleImageWidgets(t);
      for (final action in actions) {
        action();
      }
      await t.pump();
      expect(readerKey('reader-header'), findsNothing);
      expect(readerKey('reader-settings-sheet'), findsNothing);
      expect(readerKey('reader-progress-sheet'), findsNothing);
      expect(remote.checks, 0);
    },
  );
  testWidgets(
    'long content keeps the visible source anchor through immersion theme and rotation',
    (t) async {
      final remote = ReaderRemote()
        ..documentValue = NovelTextParser().parse(
          '810001',
          List.generate(16, (i) => '合成段落第$i行。' * 6).join('\n'),
        );
      final f = await mountReader(t, remote: remote);
      final scroll = find
          .descendant(
            of: readerKey('reader-pages'),
            matching: find.byType(SingleChildScrollView),
          )
          .first;
      await t.drag(scroll, const Offset(0, -400));
      await settleImageWidgets(t);
      final offset = f.local.library.entries.single.offset;
      expect(offset, greaterThan(0));
      void expectVisibleAnchor() {
        final viewport = t.getRect(readerKey('reader-pages'));
        final block = t.getRect(readerKey('reader-source-$offset'));
        expect(block.bottom, greaterThan(viewport.top));
        expect(block.top, lessThan(viewport.top + 32));
      }

      await f.container
          .read(novelReadingProvider.notifier)
          .savePreferences(
            const NovelReadingPreferences(theme: NovelTheme.gray),
          );
      await settleImageWidgets(t);
      expectVisibleAnchor();
      toggle(t)();
      await settleImageWidgets(t);
      expectVisibleAnchor();
      await readerTap(t, 'reader-show-controls');
      expect(f.local.library.entries.single.offset, offset);
      expectVisibleAnchor();
      await readerTap(t, 'reader-settings');
      await readerTap(t, 'reader-theme-night');
      await readerTap(t, 'reader-sheet-close');
      expect(f.local.library.entries.single.offset, offset);
      expectVisibleAnchor();
      t.view.physicalSize = const Size(844, 390);
      await settleImageWidgets(t);
      expect(f.local.library.entries.single.offset, offset);
      expectVisibleAnchor();
      expect(t.takeException(), isNull);
    },
  );
  testWidgets(
    'night content glyph and progress inks remain readable with the global light theme',
    (t) async {
      final local = ReaderLocal()
        ..library = NovelLibrary(
          preferences: const NovelReadingPreferences(theme: NovelTheme.night),
        );
      await mountReader(t, local: local);
      final title = t.widget<Text>(readerKey('reader-title'));
      expect(title.style!.color, const Color(0xffe7e9ed));
      final heart = t.widget<AppGlyphIcon>(
        find.descendant(
          of: readerKey('reader-bookmark'),
          matching: find.byType(AppGlyphIcon),
        ),
      );
      expect(heart.glyph, AppGlyph.heartOutline);
      expect(heart.color, const Color(0xffadb4bf));
      expect(
        t.widget<Text>(readerKey('reader-page-label')).style!.fontFamily,
        'Inter',
      );
      toggle(t)();
      await settleImageWidgets(t);
      expect(
        Theme.of(t.element(readerKey('reader-pages'))).scaffoldBackgroundColor,
        const Color(0xff0b0c0e),
      );
    },
  );
  for (final viewport in [(320.0, 640.0), (640.0, 390.0)]) {
    testWidgets(
      'reader double scale actions and immersion are usable in $viewport',
      (t) async {
        final f = await mountReader(
          t,
          size: Size(viewport.$1, viewport.$2),
          scale: 2,
        );
        expect(t.takeException(), isNull);
        expect(t.getSize(readerKey('reader-page-label')).height, 26);
        expect(t.getSize(readerKey('reader-percent-label')).height, 22);
        await readerTap(t, 'reader-next');
        final offset = f.local.library.entries.single.offset;
        await t.tap(find.text('门后是另一条街。'));
        await settleImageWidgets(t);
        await readerTap(t, 'reader-show-controls');
        expect(f.local.library.entries.single.offset, offset);
        await readerTap(t, 'reader-bottom-settings');
        expect(readerKey('reader-settings-sheet'), findsOneWidget);
        expect(t.takeException(), isNull);
      },
    );
  }
}

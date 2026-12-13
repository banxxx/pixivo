import 'dart:ui' show SemanticsAction;

import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/features/manga/domain/manga_translation.dart';

import 'support/comments_fakes.dart' show settleComments;
import 'support/download_confirmation_harness.dart';
import 'support/favorites_fakes.dart';
import 'support/image_loading.dart';
import 'support/manga_reader_fakes.dart';
import 'support/manga_region_panels_fakes.dart';
import 'support/manga_typography_fakes.dart';
import 'support/novel_comments_fakes.dart';
import 'support/novel_favorites_fakes.dart' as novels;
import 'support/novel_tags_fakes.dart';

void _target(WidgetTester t, Finder finder) {
  expect(finder.hitTestable(), findsOneWidget, reason: finder.toString());
  final size = t.getSize(finder);
  expect(size.height, greaterThanOrEqualTo(48), reason: finder.toString());
  expect(size.width, greaterThanOrEqualTo(48), reason: finder.toString());
  final node = t.getSemantics(finder);
  expect(
    node.getSemanticsData().hasAction(SemanticsAction.tap),
    isTrue,
    reason: finder.toString(),
  );
  expect(
    '${node.label}${node.tooltip}'.trim(),
    isNotEmpty,
    reason: finder.toString(),
  );
}

void main() {
  testWidgets(
    'M8 landscape large text reaches both cleanup actions without a write on cancel',
    (t) async {
      final h = DownloadConfirmationHarness();
      await h.start(t, large: true);
      t.view.physicalSize = const Size(844, 390);
      t.view.padding = const FakeViewPadding(left: 44, right: 44, bottom: 21);
      t.view.viewPadding = t.view.padding;
      await settleImageWidgets(t);
      await h.tap(t, find.text('清理'));
      await h.tap(t, h.key('cleanup-images'));
      await t.ensureVisible(h.key('cleanup-confirm'));
      await settleImageWidgets(t);
      _target(t, h.key('cleanup-confirm'));
      expect(
        t.getRect(h.key('cleanup-confirm')).bottom,
        lessThanOrEqualTo(369),
      );
      await h.tap(t, h.key('cleanup-confirm'));
      await h.tap(t, h.key('download-dialog-cancel'));
      expect(h.files.attempts, isEmpty);
      expect(h.cache.clears, 0);
      await h.tap(t, find.text('清理'));
      await h.tap(t, h.key('cleanup-images'));
      await h.tap(t, h.key('cleanup-confirm'));
      await h.accept(t);
      expect(h.cache.clears, 1);
      expect(h.files.attempts, isEmpty);
    },
  );
  testWidgets(
    'M13 narrow dark two-times selection, back and confirmed removal',
    (t) async {
      final f = await mountFavorites(t, large: true);
      await favoriteSelectAll(t);
      final selected = find.textContaining('已选');
      expect(selected, findsOneWidget);
      final before = t.widget<Text>(selected).data;
      await favoriteTap(t, 'bookmarks-remove-selected');
      await t.ensureVisible(find.text('返回').last);
      await t.tap(find.text('返回').last);
      await settleImageWidgets(t);
      expect(f.repository.removes, isEmpty);
      expect(find.text(before!), findsOneWidget);
      await favoriteTap(t, 'bookmarks-remove-selected');
      final confirm = favoriteKey('favorites-confirm-remove');
      await t.ensureVisible(confirm);
      await settleImageWidgets(t);
      _target(t, confirm);
      expect(t.getRect(confirm).right, lessThanOrEqualTo(320));
      await favoriteTap(t, 'favorites-confirm-remove');
      expect(f.repository.removes, isNotEmpty);
      expect(f.repository.removes.toSet().length, f.repository.removes.length);
      expect(before, contains('${f.repository.removes.length}'));
    },
  );
  testWidgets(
    'W2.1 large tag draft and candidates stay reachable above the keyboard',
    (t) async {
      final f = await mountTags(t, create: true, large: true, dark: true);
      t.view.viewInsets = const FakeViewPadding(bottom: 244);
      await t.enterText(novels.nf('nt-name'), '雨の夜·Rain·雨夜');
      await settleImageWidgets(t);
      final row = novels.nf('nf-row-810001');
      await t.scrollUntilVisible(
        row,
        120,
        scrollable: find
            .descendant(
              of: find.byType(ListView),
              matching: find.byType(Scrollable),
            )
            .first,
        maxScrolls: 8,
      );
      await settleImageWidgets(t);
      expect(row.hitTestable(), findsOneWidget);
      await t.tap(row);
      await settleImageWidgets(t);
      expect(novels.nf('nt-save').hitTestable(), findsOneWidget);
      await novels.favoriteTap(t, 'nt-save');
      expect(novels.nf('nt-confirm'), findsOneWidget);
      expect(f.remote.writes, 0);
    },
  );
  for (final large in [false, true]) {
    testWidgets(
      'X1 composer and expression controls expose labeled tap areas large=$large',
      (t) async {
        final f = NovelCommentsFixture();
        addTearDown(() => f.dispose(t));
        await f.mount(t, large: large, dark: large);
        for (final key in [
          'comment-filter-all',
          'comment-filter-author',
          'comment-filter-stamps',
          'comment-open-composer',
        ]) {
          await t.ensureVisible(nc(key));
          await settleComments(t);
          _target(t, nc(key));
        }
        await ncDraft(t, '中日英测试 · 雨の夜 · Rain at night');
        expect(find.bySemanticsLabel(RegExp('写下你的评论')), findsWidgets);
        _target(t, nc('nc-expression-picker'));
        await ncTap(t, 'nc-expression-picker');
        for (final key in ['nc-emoji-tab', 'nc-stamp-tab']) {
          await t.ensureVisible(nc(key));
          await settleComments(t);
          _target(t, nc(key));
        }
        await ncTap(t, 'nc-stamp-tab');
        await ncTap(t, 'nc-stamp-101');
        expect(f.comments.attempts, 0);
        await ncTap(t, 'nc-return-input');
        final field = t.widget<TextField>(nc('comment-input'));
        expect(field.controller!.text, contains('雨の夜'));
        expect(field.focusNode!.hasFocus, isTrue);
      },
    );
  }
  testWidgets(
    'X1.3 large keyboard reply exposes its label and keeps text across discard cancellation',
    (t) async {
      final f = NovelCommentsFixture();
      addTearDown(() => f.dispose(t));
      await f.mount(t, large: true, dark: true, keyboard: 298);
      await ncTap(t, 'comment-reply-1');
      await t.enterText(nc('comment-input'), '返信 · Reply · 合成回复');
      await settleComments(t);
      expect(find.bySemanticsLabel(RegExp('写下你的回复')), findsWidgets);
      await t.ensureVisible(nc('comment-submit'));
      await settleComments(t);
      _target(t, nc('comment-submit'));
      expect(t.getRect(nc('comment-submit')).bottom, lessThanOrEqualTo(546));
      await t.ensureVisible(find.text('取消').last);
      await t.tap(find.text('取消').last);
      await settleComments(t);
      await ncTap(t, 'nc-keep-editing');
      expect(
        t.widget<TextField>(nc('comment-input')).controller!.text,
        contains('合成回复'),
      );
      expect(f.comments.attempts, 0);
    },
  );
  for (final target in [
    MangaLanguage.simplifiedChinese,
    MangaLanguage.english,
  ]) {
    testWidgets(
      'S3.31–35 large Japanese source and long ${target.name} stay selectable through the last line',
      (t) async {
        final english = target == MangaLanguage.english;
        final region = syntheticMangaRegions(
          english: english,
          outside: true,
        ).last;
        final original = region.original * 8;
        final translated = '${region.translated} ' * 8;
        final engine = SyntheticMangaRegionEngine(outside: true)
          ..response = (request, page) => MangaTranslationResult(
            page: page,
            target: request.targetLanguage,
            noText: false,
            regions: [
              ...syntheticMangaRegions(english: english),
              MangaTranslationRegion(
                id: 'r4',
                original: original,
                translated: translated,
                x: region.x,
                y: region.y,
                width: region.width,
                height: region.height,
                kind: MangaRegionKind.narration,
                sourceLanguage: MangaLanguage.japanese,
              ),
            ],
          );
        await mountRegionPanel(
          t,
          engine: engine,
          target: target,
          size: const Size(320, 640),
          scale: 2,
        );
        await t.drag(
          mangaKey('manga-text-region-scroll'),
          const Offset(0, -1000),
        );
        await mangaPump(t);
        await mangaTap(t, 'manga-text-row-r4');
        void checkHeader() {
          final title = t.renderObject<RenderParagraph>(
            find.descendant(
              of: mangaKey('manga-sheet-title'),
              matching: find.byType(RichText),
            ),
          );
          expect(title.didExceedMaxLines, isFalse);
          _target(t, mangaKey('manga-region-previous'));
          expect(
            t.getRect(mangaKey('manga-sheet-body')).height,
            greaterThan(100),
          );
        }

        checkHeader();
        t.view.physicalSize = const Size(844, 390);
        await mangaPump(t);
        checkHeader();
        t.view.physicalSize = const Size(320, 640);
        await mangaPump(t);
        final source = mangaKey('manga-region-source-text'),
            text = mangaKey('manga-region-translation-text');
        expect(t.widget<SelectableText>(source).data, original);
        expect(t.widget<SelectableText>(text).data?.trim(), translated.trim());
        expect(
          t.widget<SelectableText>(text).style!.fontFamily,
          english ? 'Inter' : 'Noto Sans SC',
        );
        expect(translated, contains(english ? 'smell of rain' : '雨的气息'));
        await Scrollable.ensureVisible(t.element(text), alignment: 1);
        await mangaPump(t);
        final rect = t.getRect(text);
        expect(rect.bottom, lessThanOrEqualTo(640 - 34 + .01));
        expect(rect.bottom, greaterThan(150));
        await Scrollable.ensureVisible(
          t.element(mangaKey('manga-text-return')),
          alignment: 1,
        );
        await mangaPump(t);
        expect(
          t.getRect(mangaKey('manga-text-return')).bottom,
          lessThanOrEqualTo(606.01),
        );
        expect(mangaKey('manga-text-return').hitTestable(), findsOneWidget);
        await t.tap(mangaKey('manga-text-return'));
        await mangaPump(t);
        expect(mangaKey('manga-text-compare'), findsNothing);
        expect(t.takeException(), isNull);
      },
    );
  }
}

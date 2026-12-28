import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart' show RenderRepaintBoundary;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/app/theme/app_theme.dart';
import 'package:pixivo/features/artists/presentation/artist_avatar.dart';
import 'package:pixivo/features/comments/application/comment_providers.dart';
import 'package:pixivo/features/comments/data/demo_artwork_comments.dart';
import 'package:pixivo/features/comments/domain/comment.dart';
import 'package:pixivo/shared/widgets/app_glyph.dart';
import 'package:pixivo/shared/widgets/app_switch.dart';

import '../../support/comments_fakes.dart';
import '../../support/image_loading.dart';

void main() {
  testWidgets('H4-H9 comment layouts in light and dark themes', (tester) async {
    final oldShadows = debugDisableShadows;
    debugDisableShadows = false;
    addTearDown(() => debugDisableShadows = oldShadows);
    final view = tester.view;
    const density = int.fromEnvironment('PIXIVO_COMMENTS_DPR', defaultValue: 1);
    expect(density, inInclusiveRange(1, 3));
    view.devicePixelRatio = density.toDouble();
    view.physicalSize = const Size(390, 844) * view.devicePixelRatio;
    const tallInset = bool.fromEnvironment('PIXIVO_H4_TALL_INSET');
    final padding = FakeViewPadding(
      top: (tallInset ? 52.0 : 44.0) * density,
      bottom: (tallInset ? 24.0 : 34.0) * density,
    );
    view.viewPadding = padding;
    view.padding = padding;
    addTearDown(view.reset);

    const outputPath = String.fromEnvironment(
      'PIXIVO_COMMENTS_RENDER_OUTPUT',
      defaultValue: '../artifacts/ui-implementation/comments-review/app',
    );
    final output = Directory(outputPath);
    await tester.runAsync(() async {
      await output.create(recursive: true);
      final fonts =
          jsonDecode(await rootBundle.loadString('FontManifest.json')) as List;
      for (final font in fonts.cast<Map<String, dynamic>>()) {
        final assets = (font['fonts'] as List).cast<Map<String, dynamic>>();
        final asset = assets.first['asset'] as String;
        if (asset.startsWith('assets/fonts/') ||
            asset == 'fonts/MaterialIcons-Regular.otf') {
          await (FontLoader(
            font['family'] as String,
          )..addFont(rootBundle.load(asset))).load();
        }
      }
    });

    void keyboard(bool visible) {
      view.viewInsets = FakeViewPadding(bottom: visible ? 298.0 * density : 0);
      view.padding = FakeViewPadding(
        top: padding.top,
        bottom: visible ? 0 : padding.bottom,
      );
    }

    Finder keyed(String key) => find.byKey(ValueKey(key));
    for (final dark in [false, true]) {
      final theme = dark ? 'dark' : 'light';
      final fixture = CommentsFixture(
        interactiveArtwork: true,
        query: const CommentQuery(DemoArtworkComments.workId),
      );
      final boundary = GlobalKey();
      keyboard(false);
      await fixture.mount(tester, dark: dark, captureKey: boundary);

      Future<void> capture(String board, List<String> keys) async {
        await settleComments(tester);
        await waitForRenderedImages(tester);
        expect(tester.takeException(), isNull, reason: board);
        final rects = {for (final key in keys) key: tester.getRect(keyed(key))};
        final geometry = {
          for (final entry in rects.entries)
            entry.key: [
              entry.value.left,
              entry.value.top,
              entry.value.width,
              entry.value.height,
            ],
        };
        final render =
            boundary.currentContext!.findRenderObject()!
                as RenderRepaintBoundary;
        await tester.runAsync(() async {
          final frame = await render.toImage(pixelRatio: view.devicePixelRatio);
          try {
            final bytes = (await frame.toByteData(
              format: ui.ImageByteFormat.png,
            ))!;
            final path = '${output.path}/$board-$theme';
            await File('$path.png').writeAsBytes(
              bytes.buffer.asUint8List(
                bytes.offsetInBytes,
                bytes.lengthInBytes,
              ),
            );
            await File('$path.json').writeAsString(jsonEncode(geometry));
          } finally {
            frame.dispose();
          }
        });
      }

      Future<void> closeSheet() async {
        keyboard(false);
        await tester.tapAt(const Offset(20, 100));
        await tester.pumpAndSettle();
      }

      const composer = [
        'comment-composer-sheet',
        'comment-input-box',
        'comment-submit',
      ];
      const reply = [...composer, 'comment-reply-target'];
      Future<void> focusReply() async {
        final ime = tester.testTextInput;
        final firstEvent = ime.log.length;
        await tester.tap(keyed('comment-input'));
        await settleComments(tester);
        final field = tester.widget<TextField>(keyed('comment-input'));
        expect(field.focusNode!.hasFocus, isTrue);
        final events = ime.log
            .skip(firstEvent)
            .map((event) => event.method)
            .toList();
        expect(ime.hasAnyClients, isTrue, reason: events.join(', '));
        expect(ime.isVisible, isTrue, reason: events.join(', '));
        keyboard(true);
        await capture('H9', [
          ...reply,
          'comment-input',
          'comment-stamp-picker',
        ]);
      }

      try {
        expect(
          tester.getTopLeft(keyed('comments-topbar')).dy,
          tallInset ? 52 : 44,
        );
        expect(
          tester.getTopLeft(keyed('comment-work')).dy,
          tallInset ? 100 : 96,
        );
        expect(tester.getTopLeft(keyed('comment-filters')).dy, 151);
        expect(tester.getCenter(keyed('comments-count')).dy, 70);
        final title = tester.widget<Text>(
          find.descendant(
            of: keyed('comments-topbar'),
            matching: find.text('评论'),
          ),
        );
        expect(
          title.style?.color,
          dark ? AppColors.commentDarkText : AppColors.ink,
        );
        const emphasis = FontWeight(425);
        expect(title.style?.fontWeight, emphasis);
        expect(tester.getTopLeft(keyed('comment-work-thumb')).dy, 96);
        final workTitle = tester.widget<Text>(keyed('comment-work-title'));
        expect(
          workTitle.style?.color,
          dark ? AppColors.commentDarkText : AppColors.ink,
        );
        expect(workTitle.style?.fontWeight, emphasis);
        final subtitle = keyed('comment-work-subtitle');
        expect(tester.getTopLeft(subtitle), const Offset(70, 122.5));
        expect(
          tester.widget<Text>(subtitle).style?.fontWeight,
          FontWeight.w400,
        );
        await capture('H4', [
          'comments-topbar',
          'comments-count',
          'comment-work',
          'comment-work-thumb',
          'comment-work-title',
          'comment-work-subtitle',
          'comment-filters',
          'comment-1',
          'comment-author-1',
          'comment-body-1',
          'comment-preview-1',
          'comment-reply-1',
          'nc-translate-1',
          'comment-time-1',
          'comment-preview-author-31',
          'comment-more-1',
          'comment-2',
          'comment-3',
          'comment-body-3',
          'comment-reply-3',
          'comment-preview-3',
          'comment-4',
          'comment-input-bar',
        ]);
        expect(
          tester.widget<Text>(keyed('comment-time-1')).data,
          contains('小时前'),
        );
        expect(tester.getSize(keyed('comment-body-1')).width, 304);
        expect(tester.getSize(keyed('comment-body-3')).width, 304);
        expect(
          tester.getRect(keyed('comment-1')),
          const Rect.fromLTWH(0, 199, 390, 176),
        );
        expect(
          tester.getRect(keyed('comment-body-1')),
          const Rect.fromLTWH(66, 232, 304, 36),
        );
        expect(
          tester.getRect(keyed('comment-preview-author-31')).left,
          closeTo(134, 0.5),
        );
        expect(find.text('6,603'), findsOneWidget);
        expect(find.byType(RawImage), findsAtLeastNWidgets(8));
        expect(
          tester
              .widgetList<RawImage>(find.byType(RawImage))
              .every((image) => image.image != null),
          isTrue,
        );
        final authorAvatar = find
            .descendant(
              of: keyed('comment-1'),
              matching: find.byType(ArtistAvatar),
            )
            .first;
        final previewAvatar = find.descendant(
          of: keyed('comment-preview-3'),
          matching: find.byType(ArtistAvatar),
        );
        ui.Image decodedAvatar(Finder avatar) => tester
            .widget<RawImage>(
              find.descendant(of: avatar, matching: find.byType(RawImage)),
            )
            .image!;
        expect(tester.getSize(previewAvatar), const Size.square(20));
        expect(
          decodedAvatar(previewAvatar).isCloneOf(decodedAvatar(authorAvatar)),
          isTrue,
        );
        final systemStyle = tester
            .widget<AnnotatedRegion<SystemUiOverlayStyle>>(
              find
                  .ancestor(
                    of: keyed('comments-topbar'),
                    matching: find.byType(
                      AnnotatedRegion<SystemUiOverlayStyle>,
                    ),
                  )
                  .first,
            )
            .value;
        expect(
          systemStyle.statusBarIconBrightness,
          dark ? Brightness.light : Brightness.dark,
        );
        final authorName = tester.widget<Text>(
          find
              .descendant(of: keyed('comment-1'), matching: find.text('SikeP'))
              .first,
        );
        expect(authorName.style?.fontFamily, 'Noto Sans SC');
        if (density == 3) {
          for (final id in ['1', '2', '3', '4']) {
            final body = tester.widget<SelectableText>(
              keyed('comment-body-$id'),
            );
            expect(body.style?.fontWeight, emphasis);
          }
        }
        final nameColor = dark ? AppColors.commentDarkText : AppColors.ink;
        expect(authorName.style?.color, nameColor);
        expect(authorName.style?.fontWeight, emphasis);
        final authorBadge = tester.widget<Text>(
          find
              .descendant(of: keyed('comment-1'), matching: find.text('作者'))
              .first,
        );
        expect(authorBadge.style?.fontWeight, FontWeight.w400);
        final badge = tester.getRect(keyed('comment-author-1'));
        expect(tester.getSize(keyed('comment-author-1')), const Size(29, 15));
        expect(badge.left, closeTo(104, 0.1));
        expect(badge.center.dy, 219.5);
        final moreIcon = find.descendant(
          of: keyed('comment-more-1'),
          matching: find.byType(AppGlyphIcon),
        );
        expect(tester.getCenter(moreIcon), Offset(363, badge.center.dy));
        for (final id in ['11', '31']) {
          final body = tester.widget<Text>(keyed('comment-preview-body-$id'));
          expect(body.style?.fontWeight, FontWeight.w400);
        }
        final replyAuthor = tester.widget<Text>(
          find
              .descendant(
                of: keyed('comment-preview-1'),
                matching: find.text('月见里'),
              )
              .first,
        );
        expect(replyAuthor.style?.color, nameColor);
        expect(replyAuthor.style?.fontWeight, emphasis);
        expect(tester.getSize(keyed('comment-2')).height, 120);
        expect(tester.getSize(keyed('comment-3')).height, 167);
        expect(tester.getSize(keyed('comment-4')).height, 120);
        expect(tester.getRect(keyed('comment-reply-3')).top, 555);
        for (final (id, top) in [('1', 316.0), ('3', 603.0)]) {
          expect(
            tester.getRect(keyed('comment-preview-$id')),
            Rect.fromLTWH(66, top, 304, 47),
          );
          expect(
            tester.getRect(keyed('comment-replies-$id')),
            Rect.fromLTWH(66, top, 304, 48),
          );
        }
        expect(
          tester.getSize(keyed('comment-reply-1')).height,
          greaterThanOrEqualTo(48),
        );
        expect(tester.getSize(keyed('comment-more-1')), const Size(48, 48));
        final lineEnd =
            tester.getTopRight(keyed('comment-body-1')) + const Offset(-10, 8);
        expect(
          tester.hitTestOnBinding(lineEnd).path.map((entry) => entry.target),
          contains(
            tester
                .state<EditableTextState>(
                  find.descendant(
                    of: keyed('comment-body-1'),
                    matching: find.byType(EditableText),
                  ),
                )
                .renderEditable,
          ),
        );
        expect(find.text('SikeP · 2 天前'), findsOneWidget);
        expect(find.text('作者回复'), findsOneWidget);
        for (final id in ['1', '2', '3', '4']) {
          final time = tester.widget<Text>(keyed('comment-time-$id'));
          expect(time.style?.fontWeight, FontWeight.w400);
        }
        expect(tester.getRect(keyed('comment-time-1')).right, 350);
        expect(tester.getRect(keyed('comment-time-1')).left, 315);
        expect(
          tester.getSize(keyed('comment-replies-1')).height,
          greaterThanOrEqualTo(48),
        );
        expect(
          tester.getRect(keyed('nc-translate-1')),
          const Rect.fromLTWH(118, 268, 48, 48),
        );
        expect(tester.getRect(keyed('comment-input-bar')).top, 746);
        final openComposer = keyed('comment-open-composer');
        final smile = find.descendant(
          of: openComposer,
          matching: find.byType(AppGlyphIcon),
        );
        expect(tester.widget<AppGlyphIcon>(smile).glyph, AppGlyph.commentSmile);
        expect(tester.getCenter(smile).dx, closeTo(169, 0.1));
        expect(tester.getCenter(smile).dy, tester.getCenter(openComposer).dy);
        expect(tester.getSize(openComposer).height, greaterThanOrEqualTo(48));
        for (final translated in [true, false]) {
          await tester.tap(keyed('nc-translate-1'));
          await settleComments(tester);
          for (final id in ['1', '11']) {
            final pair = DemoArtworkComments.samples[id]!;
            expect(find.text(translated ? pair.$2 : pair.$1), findsOneWidget);
            expect(find.text(translated ? pair.$1 : pair.$2), findsNothing);
          }
        }
        const h9 = bool.fromEnvironment('PIXIVO_COMMENTS_H9_ONLY');
        if (h9 || const bool.fromEnvironment('PIXIVO_COMMENTS_H8_ONLY')) {
          final background = tester.getRect(keyed('comment-1'));
          await tester.tap(keyed('comment-reply-1'));
          await capture('H8', [
            ...reply,
            'comment-input',
            'comment-stamp-picker',
          ]);
          expect(tester.getRect(keyed('comment-1')), background);
          expect(find.text('回复 @SikeP'), findsOneWidget);
          expect(find.text('发送回复'), findsOneWidget);
          expect(
            tester.getRect(keyed('comment-composer-sheet')),
            const Rect.fromLTWH(0, 540, 390, 304),
          );
          final chip = keyed('comment-reply-target');
          expect(tester.getSize(chip).height, 48);
          expect(tester.getSize(chip).width, closeTo(113, 1));
          expect(tester.getCenter(chip).dy, 640);
          final icons = find.descendant(
            of: chip,
            matching: find.byType(AppGlyphIcon),
          );
          expect(
            tester.widget<AppGlyphIcon>(icons.first).glyph,
            AppGlyph.commentReply,
          );
          expect(tester.widget<AppGlyphIcon>(icons.last).glyph, AppGlyph.close);
          expect(
            tester.getRect(icons.first),
            const Rect.fromLTWH(25, 634.5, 11, 11),
          );
          expect(tester.getTopLeft(find.text('回复 @SikeP')).dx, 41);
          expect(
            tester.getRect(keyed('comment-input-box')),
            const Rect.fromLTWH(16, 664, 358, 86),
          );
          expect(
            tester.getRect(keyed('comment-submit')),
            const Rect.fromLTWH(118, 762, 256, 48),
          );
          expect(
            tester.widget<FilledButton>(keyed('comment-submit')).onPressed,
            isNotNull,
          );
          BoxBorder? border() =>
              (tester
                          .widget<Container>(keyed('comment-input-box'))
                          .foregroundDecoration
                      as BoxDecoration)
                  .border;
          expect(border(), isNull);
          expect(
            tester.getCenter(
              find.descendant(
                of: keyed('comment-stamp-picker'),
                matching: find.byType(AppGlyphIcon),
              ),
            ),
            const Offset(352, 728),
          );
          expect(
            tester
                .widget<TextField>(keyed('comment-input'))
                .focusNode!
                .hasFocus,
            isFalse,
          );
          if (h9) {
            final input = keyed('comment-input');
            await focusReply();
            expect(tester.getRect(keyed('comment-1')), background);
            expect(find.text('回复 @SikeP'), findsOneWidget);
            expect(find.text('写下你的回复…'), findsOneWidget);
            expect(find.text('发送回复'), findsOneWidget);
            expect(tester.widget<TextField>(input).focusNode!.hasFocus, isTrue);
            expect(tester.widget<TextField>(input).controller!.text, isEmpty);
            expect(border(), isNotNull);
            expect(
              tester.getRect(keyed('comment-composer-sheet')),
              const Rect.fromLTWH(0, 262, 390, 284),
            );
            expect(tester.getCenter(chip).dy, 362);
            expect(tester.getSize(chip).height, 48);
            expect(
              tester.getRect(keyed('comment-input-box')),
              const Rect.fromLTWH(16, 386, 358, 86),
            );
            expect(
              tester.getRect(keyed('comment-submit')),
              const Rect.fromLTWH(118, 484, 256, 48),
            );
            expect(
              tester.getCenter(
                find.descendant(
                  of: keyed('comment-stamp-picker'),
                  matching: find.byType(AppGlyphIcon),
                ),
              ),
              const Offset(352, 450),
            );
            keyboard(false);
            await settleComments(tester);
            expect(
              tester.getRect(keyed('comment-composer-sheet')),
              const Rect.fromLTWH(0, 540, 390, 304),
            );
            expect(find.text('回复 @SikeP'), findsOneWidget);
          }
          await tester.tap(find.text('取消'));
          await tester.pumpAndSettle();
          expect(keyed('comment-composer-sheet'), findsNothing);
          continue;
        }
        if (const bool.fromEnvironment('PIXIVO_COMMENTS_H7_ONLY')) {
          final background = tester.getRect(keyed('comment-1'));
          await tester.tap(keyed('comment-more-1'));
          await capture('H7', [
            'comment-more-sheet',
            'comment-menu-copy',
            'comment-menu-report',
            'comment-menu-hide',
            'comment-menu-cancel',
          ]);
          expect(tester.getRect(keyed('comment-1')), background);
          expect(
            tester.getRect(keyed('comment-more-sheet')),
            const Rect.fromLTWH(0, 568, 390, 276),
          );
          for (final (action, title, glyph, y) in [
            ('copy', '复制评论', AppGlyph.copy, 590.0),
            ('report', '举报评论', AppGlyph.flag, 646.0),
            ('hide', '屏蔽 @SikeP', AppGlyph.userX, 702.0),
          ]) {
            final row = keyed('comment-menu-$action');
            final label = find.descendant(of: row, matching: find.text(title));
            final icon = find.descendant(
              of: row,
              matching: find.byType(AppGlyphIcon),
            );
            expect(tester.getRect(row), Rect.fromLTWH(0, y, 390, 56));
            expect(tester.getTopLeft(label).dx, 66);
            expect(tester.getCenter(label).dy, y + 28);
            expect(tester.getRect(icon), Rect.fromLTWH(28, y + 20, 16, 16));
            expect(tester.widget<AppGlyphIcon>(icon).glyph, glyph);
            expect(tester.widget<InkWell>(row).onTap, isNotNull);
          }
          expect(
            tester.getRect(keyed('comment-menu-cancel')),
            const Rect.fromLTWH(16, 762, 358, 48),
          );
          await tester.tap(keyed('comment-menu-cancel'));
          await tester.pumpAndSettle();
          expect(keyed('comment-more-sheet'), findsNothing);
          continue;
        }
        if (const bool.fromEnvironment('PIXIVO_COMMENTS_H6_ONLY')) {
          await tester.tap(keyed('comment-open-composer'));
          await settleComments(tester);
          keyboard(true);
          await capture('H6', [
            ...composer,
            'comment-input',
            'comment-stamp-picker',
          ]);
          expect(
            tester.getRect(keyed('comment-composer-sheet')),
            const Rect.fromLTWH(0, 300, 390, 246),
          );
          expect(
            tester.getRect(keyed('comment-input-box')),
            const Rect.fromLTWH(16, 386, 358, 86),
          );
          expect(
            tester.getRect(keyed('comment-submit')),
            const Rect.fromLTWH(118, 484, 256, 48),
          );
          expect(
            tester.getSize(keyed('comment-stamp-picker')),
            const Size.square(48),
          );
          final smileIcon = find.descendant(
            of: keyed('comment-stamp-picker'),
            matching: find.byType(AppGlyphIcon),
          );
          expect(
            tester.widget<AppGlyphIcon>(smileIcon).glyph,
            AppGlyph.commentSmile,
          );
          expect(tester.getCenter(smileIcon), const Offset(352, 450));
          expect(find.text('0 个字符'), findsNothing);
          expect(keyed('demo-expire'), findsNothing);
          expect(
            tester
                .widget<TextField>(keyed('comment-input'))
                .focusNode!
                .hasFocus,
            isTrue,
          );
          await tester.enterText(keyed('comment-input'), '南瓜的暖光很漂亮！');
          await settleComments(tester);
          expect(keyed('demo-expire'), findsOneWidget);
          expect(find.text('9 个字符'), findsOneWidget);
          await capture('H6-draft', composer);
          continue;
        }
        if (!const bool.fromEnvironment('PIXIVO_COMMENTS_H4_ONLY')) {
          final background = tester.getRect(keyed('comment-1'));
          await tester.tap(find.byTooltip('评论显示'));
          await capture('H5', [
            'comment-display-sheet',
            'comment-only-replies',
            'comment-expand-replies',
            'comment-auto-translate',
          ]);
          expect(tester.getRect(keyed('comment-1')), background);
          expect(find.text('仅影响本机显示'), findsOneWidget);
          expect(
            tester.getRect(keyed('comment-display-sheet')),
            const Rect.fromLTWH(0, 496, 390, 348),
          );
          for (final (id, top) in [
            ('comment-only-replies', 574.0),
            ('comment-expand-replies', 634.0),
            ('comment-auto-translate', 694.0),
          ]) {
            expect(tester.getRect(keyed(id)), Rect.fromLTWH(16, top, 358, 52));
            final toggle = find.descendant(
              of: keyed(id),
              matching: find.byType(AppSwitch),
            );
            expect(tester.getSize(toggle), const Size.square(48));
            expect(
              tester.widget<AppSwitch>(toggle).value,
              id != 'comment-only-replies',
            );
            expect(tester.widget<AppSwitch>(toggle).onChanged, isNotNull);
            final track = find
                .descendant(
                  of: toggle,
                  matching: find.byType(AnimatedContainer),
                )
                .last;
            expect(tester.getRect(track), Rect.fromLTWH(330, top + 13, 44, 26));
          }
          await closeSheet();
          expect(tester.getRect(keyed('comment-1')), background);
          if (const bool.fromEnvironment('PIXIVO_COMMENTS_H5_ONLY')) {
            continue;
          }
          await tester.tap(keyed('comment-more-1'));
          await capture('H7', ['comment-more-sheet', 'comment-menu-copy']);
          await closeSheet();
          await tester.tap(keyed('comment-reply-1'));
          await capture('H8', reply);
          await focusReply();
          await closeSheet();
          await tester.tap(keyed('comment-open-composer'));
          keyboard(true);
          await capture('H6', composer);
        } else {
          // Exercise all three filters with the same artwork and bundled
          // replies as the screenshots. The artist replied to comment 3.
          for (final filter in ['author', 'stamps', 'all']) {
            final target = keyed('comment-filter-$filter');
            expect(tester.getSize(target).height, greaterThanOrEqualTo(48));
            await tester.tap(target);
            await settleComments(tester);
            for (final id in ['1', '2', '3', '4']) {
              final visible =
                  filter == 'all' ||
                  (filter == 'author' && (id == '1' || id == '3'));
              expect(
                keyed('comment-$id'),
                visible ? findsOneWidget : findsNothing,
                reason: '$theme filter $filter, comment $id',
              );
            }
            expect(tester.getRect(keyed('comment-input-bar')).top, 746);
            expect(tester.takeException(), isNull);
          }
          final rootState = fixture.container.read(
            commentsProvider(fixture.query),
          );
          expect(
            rootState.nextCursor,
            isNotNull,
            reason: 'The offline artwork sample must expose its continuation.',
          );
          expect(rootState.canLoadMore, isTrue);
          final listScrollable = find
              .descendant(
                of: keyed('comments-list'),
                matching: find.byType(Scrollable),
              )
              .first;
          await tester.scrollUntilVisible(
            keyed('comment-load-more'),
            200,
            scrollable: listScrollable,
          );
          await tester.pumpAndSettle();
          final loadMoreButton = tester.widget<TextButton>(
            keyed('comment-load-more'),
          );
          expect((loadMoreButton.child as Text).data, '查看全部 6,603 条评论');
          expect(
            tester.getSize(keyed('comment-load-more')),
            const Size(390, 40),
          );
          expect(
            tester.getRect(keyed('comment-load-more-label')).center.dx,
            closeTo(195, 0.5),
          );
          final loadMoreLabelSize = tester.getSize(
            keyed('comment-load-more-label'),
          );
          expect(loadMoreLabelSize.width, closeTo(110, 0.7));
          expect(loadMoreLabelSize.height, 16);
          await capture('H4-load-more', [
            'comments-topbar',
            'comment-work',
            'comment-filters',
            'comments-list',
            'comment-load-more',
            'comment-load-more-label',
            'comment-input-bar',
          ]);
          await tester.tap(keyed('comment-load-more'));
          await settleComments(tester);
          final continuedState = fixture.container.read(
            commentsProvider(fixture.query),
          );
          expect(
            continuedState.items.map((comment) => comment.id),
            containsAll(['5', '6', '7', '8']),
          );
          expect(continuedState.nextCursor, isNull);
          await tester.drag(listScrollable, const Offset(0, 500));
          await tester.pumpAndSettle();
          expect(keyed('comment-replies-1'), findsOneWidget);
          await tester.tap(keyed('comment-replies-1'));
          await settleComments(tester);
          expect(
            fixture
                .router
                .routerDelegate
                .currentConfiguration
                .last
                .matchedLocation,
            '/artworks/pumpkin/comments/1/replies',
          );
          expect(keyed('comment-11'), findsOneWidget);
          expect(
            find.text(DemoArtworkComments.samples['11']!.$1),
            findsOneWidget,
          );
        }
      } finally {
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump();
        fixture.close();
      }
    }
  });
}

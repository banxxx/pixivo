import 'dart:async';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/app/router.dart';
import 'package:pixivo/core/errors/app_failure.dart';
import 'package:pixivo/features/artworks/application/artwork_actions_provider.dart';
import 'package:pixivo/features/artworks/application/artwork_providers.dart';
import 'package:pixivo/features/artworks/application/bookmark_controller.dart';
import 'package:pixivo/features/artworks/domain/bookmark_visibility.dart';
import 'package:pixivo/features/artworks/domain/artwork_share_image_actions.dart';
import 'package:pixivo/features/artworks/presentation/widgets/bookmark_edit_sheet.dart';
import 'package:pixivo/features/artworks/presentation/widgets/artwork_snapshot_notice.dart';
import 'package:pixivo/features/artists/application/artist_follow_controller.dart';
import 'package:pixivo/features/downloads/domain/download_models.dart';
import 'package:pixivo/features/settings/application/app_preferences_provider.dart';
import 'package:pixivo/features/settings/application/interaction_preferences_provider.dart';
import 'package:pixivo/features/settings/application/viewing_preferences.dart';
import 'package:pixivo/features/settings/application/bookmark_preferences.dart';
import 'package:pixivo/features/settings/domain/interaction_preferences.dart';
import 'package:pixivo/shared/widgets/app_switch.dart';

import '../../../support/detail_fakes.dart';
import '../../../support/viewer_fakes.dart';

void main() {
  late DetailFixture f;
  Future<void> mount(
    WidgetTester t, {
    String? route,
    bool immersive = false,
    bool unknownCounts = false,
    bool snapshot = false,
    GlobalKey? captureKey,
  }) async {
    f = DetailFixture(
      detail: detailWork(counts: !unknownCounts, snapshot: snapshot),
    );
    t.view.devicePixelRatio = 1;
    t.view.physicalSize = const Size(390, 844);
    t.view.padding = const FakeViewPadding(top: 44, bottom: 34);
    t.view.viewPadding = const FakeViewPadding(top: 44, bottom: 34);
    addTearDown(t.view.reset);
    addTearDown(() async {
      await t.pumpWidget(const SizedBox.shrink());
      await f.close(t);
    });
    await f.mount(
      t,
      route: route,
      immersive: immersive,
      captureKey: captureKey,
    );
  }

  Future<void> editor(WidgetTester t) async {
    final context = t.element(detailKey('detail-main-image'));
    unawaited(
      showBookmarkEditor(
        context,
        artwork: f.work.artwork,
        editing: false,
        initialVisibility: BookmarkVisibility.public,
      ),
    );
    await settleViewer(t);
  }

  Future<void> share(WidgetTester t) async {
    await detailTap(t, 'share-artwork-100000001');
    expect(detailKey('artwork-share-sheet'), findsOneWidget);
  }

  testWidgets(
    'detail preserves original ratio and independent status-bar penetration',
    (t) async {
      await mount(t);
      final first = t.getRect(detailKey('detail-main-image'));
      expect(first.top, 88);
      expect(t.getSize(detailKey('detail-topbar')).height, 44);
      expect(
        t.getSize(detailKey('detail-back')).shortestSide,
        greaterThanOrEqualTo(48),
      );
      expect(first.width, 390);
      expect(first.height, closeTo(390 * 1376 / 768, .01));
      await f.container
          .read(immersiveArtworkProvider.notifier)
          .setEnabled(true);
      await settleViewer(t);
      expect(t.getRect(detailKey('detail-main-image')).top, 0);
      expect(t.getRect(detailKey('detail-main-image')).height, first.height);
      expect(t.getRect(detailKey('detail-topbar')).top, 44);
    },
  );
  testWidgets('caption tags stats and follow retain actual metadata', (
    t,
  ) async {
    await mount(t);
    await t.ensureVisible(detailKey('detail-statistics'));
    await settleViewer(t);
    expect(find.text(f.work.caption), findsOneWidget);
    expect(find.text('6,603'), findsOneWidget);
    expect(find.text('108,184'), findsOneWidget);
    expect(detailKey('artist-follow-100000010'), findsOneWidget);
    expect(find.text('12,480'), findsNothing);
    expect(t.widget<TextButton>(detailKey('detail-like')).onPressed, isNull);
    await detailTap(t, 'artist-follow-100000010');
    await t.tap(find.text('公开关注'));
    await settleViewer(t);
    expect(
      f.container.read(artistFollowProvider('100000010')).isFollowed,
      isTrue,
    );
    await detailTap(t, 'artwork-comments-100000001');
    expect(
      f.container
          .read(appRouterProvider)
          .routerDelegate
          .currentConfiguration
          .last
          .matchedLocation,
      '/artworks/100000001/comments',
    );
  });
  testWidgets('unknown statistics remain unknown', (t) async {
    await mount(t, unknownCounts: true);
    await t.ensureVisible(detailKey('detail-statistics'));
    await settleViewer(t);
    expect(find.text('—'), findsNWidgets(4));
    expect(find.text('6,603'), findsNothing);
  });
  testWidgets(
    'snapshot notice remains visible and refresh replaces it with live detail',
    (t) async {
      await mount(t, snapshot: true);
      final notice = find.byType(ArtworkSnapshotNotice);
      await Scrollable.ensureVisible(t.element(notice), alignment: .5);
      await settleViewer(t);
      expect(notice.hitTestable(), findsOneWidget);
      f.repository.snapshotSavedAt = null;
      await t.tap(find.descendant(of: notice, matching: find.text('刷新')));
      await settleViewer(t);
      expect(notice, findsNothing);
      expect(detailKey('detail-main-image'), findsOneWidget);
    },
  );
  testWidgets(
    'quick bookmark uses confirmed visibility and dismissible notice',
    (t) async {
      await mount(t);
      await detailTap(t, 'bookmark-100000001');
      expect(f.repository.writes, 1);
      expect(find.text('已公开收藏'), findsOneWidget);
      expect(
        f.container.read(bookmarkProvider('100000001')).bookmarkCount,
        6604,
      );
      expect(t.widget<SnackBar>(find.byType(SnackBar)).showCloseIcon, isFalse);
      expect(
        f.container.read(bookmarkFeedbackProvider.notifier).lastVisibility,
        BookmarkVisibility.public,
      );
    },
  );
  testWidgets(
    'custom bookmark collects tags and private scope before one write',
    (t) async {
      await mount(t);
      await editor(t);
      await detailTap(t, 'bookmark-visibility-private');
      await t.enterText(detailKey('bookmark-tag-input'), '合成标签');
      await detailTap(t, 'bookmark-add-tag');
      expect(f.repository.writes, 0);
      await detailTap(t, 'bookmark-save');
      final state = f.container.read(bookmarkProvider('100000001'));
      expect(state.visibility, BookmarkVisibility.private);
      expect(state.tags, ['合成标签']);
      expect(f.repository.writes, 1);
      expect(detailKey('bookmark-editor-sheet'), findsNothing);
    },
  );
  testWidgets('invalid tag and cancellation never submit', (t) async {
    await mount(t);
    await editor(t);
    await t.enterText(detailKey('bookmark-tag-input'), 'two words');
    await detailTap(t, 'bookmark-add-tag');
    expect(f.repository.writes, 0);
    expect(find.text('two words'), findsOneWidget);
    await t.tap(find.text('取消'));
    await settleViewer(t);
    expect(f.repository.writes, 0);
  });
  testWidgets(
    'permission failure retains editable draft and retries explicitly',
    (t) async {
      await mount(t);
      f.repository.failure = AppFailureKind.permissionDenied;
      await editor(t);
      await t.enterText(detailKey('bookmark-tag-input'), '草稿');
      await detailTap(t, 'bookmark-save');
      expect(detailKey('bookmark-tag-草稿'), findsOneWidget);
      expect(detailKey('bookmark-editor-error'), findsOneWidget);
      f.repository.failure = null;
      await detailTap(t, 'bookmark-save');
      expect(f.repository.writes, 2);
      expect(detailKey('bookmark-editor-sheet'), findsNothing);
    },
  );
  testWidgets('account switch dismisses editor before a late write returns', (
    t,
  ) async {
    await mount(t);
    await editor(t);
    f.repository.pendingWrite = Completer<void>();
    await t.tap(detailKey('bookmark-save'));
    await t.pump();
    f.container.read(viewerScopeProvider.notifier).change();
    await t.pump();
    await t.pump();
    f.repository.pendingWrite!.complete();
    await settleViewer(t);
    expect(detailKey('bookmark-editor-sheet'), findsNothing);
    expect(find.text('已公开收藏'), findsNothing);
  });
  testWidgets('share sheet copies and opens only selected public artwork', (
    t,
  ) async {
    await mount(t);
    await share(t);
    expect(f.media.shares, isEmpty);
    await detailTap(t, 'artwork-share-copy');
    expect(f.links.copied, ['100000001']);
    expect(find.text('已复制作品链接'), findsOneWidget);
    expect(detailKey('artwork-share-sheet'), findsNothing);
    await share(t);
    await detailTap(t, 'artwork-share-browser');
    expect(f.links.opened, ['100000001']);
    expect(
      t.widget<TextButton>(detailKey('artwork-share-poster')).onPressed,
      isNotNull,
    );
    expect(
      t.widget<TextButton>(detailKey('artwork-share-qr')).onPressed,
      isNotNull,
    );
  });
  testWidgets('poster and QR previews generate shareable artwork images', (
    t,
  ) async {
    final screen = GlobalKey();
    await mount(t, captureKey: screen);
    await share(t);

    await detailTap(t, 'artwork-share-poster');
    expect(detailKey('artwork-share-image-poster'), findsOneWidget);
    expect(find.text(f.work.artwork.title), findsWidgets);
    await detailTap(t, 'artwork-share-image-send');
    await _waitForImageShares(t, f, 1);
    expect(f.imageShares.requests.single.id, f.work.artwork.id);
    expect(f.imageShares.requests.single.bytes.length, greaterThan(100));
    expect(
      f.imageShares.requests.single.origin!.width,
      greaterThanOrEqualTo(48),
    );
    await _writeArtifact(
      t,
      '../artifacts/ui-implementation/artwork-share-generation-poster-20261210.png',
      f.imageShares.requests.single.bytes,
    );

    await t.tap(find.byTooltip('关闭').hitTestable().last);
    await settleViewer(t);
    await detailTap(t, 'artwork-share-qr');
    expect(detailKey('artwork-share-image-qr'), findsOneWidget);
    expect(
      find.text('https://www.pixiv.net/artworks/100000001'),
      findsOneWidget,
    );
    await _writeArtifact(
      t,
      '../artifacts/ui-implementation/artwork-share-generation-ui-20261210.png',
      await _captureScreen(t, screen),
    );

    await detailTap(t, 'artwork-share-image-send');
    await _waitForImageShares(t, f, 2);
    expect(f.imageShares.requests.last.id, f.work.artwork.id);
    expect(f.imageShares.requests.last.bytes.length, greaterThan(100));
    await _writeArtifact(
      t,
      '../artifacts/ui-implementation/artwork-share-generation-qr-20261210.png',
      f.imageShares.requests.last.bytes,
    );
  });
  testWidgets('late image share results are ignored after an account change', (
    t,
  ) async {
    await mount(t);
    await share(t);
    await detailTap(t, 'artwork-share-qr');
    f.imageShares.pending = Completer<ArtworkImageShareResult>();
    await t.tap(detailKey('artwork-share-image-send'));
    await t.pump();
    await _waitForImageShares(t, f, 1, settle: false);
    expect(
      t.widget<FilledButton>(detailKey('artwork-share-image-send')).onPressed,
      isNull,
    );

    f.container.read(viewerScopeProvider.notifier).change();
    await settleViewer(t);
    f.imageShares.pending!.complete(ArtworkImageShareResult.unavailable);
    await settleViewer(t);
    expect(detailKey('artwork-share-sheet'), findsNothing);
    expect(detailKey('artwork-share-image-qr'), findsNothing);
    expect(find.byType(SnackBar), findsNothing);
  });
  testWidgets(
    'system share has a valid anchor and prevents duplicate pending actions',
    (t) async {
      await mount(t);
      await share(t);
      f.media.pending = Completer<DownloadShareOutcome>();
      await t.tap(detailKey('artwork-share-system'));
      await t.pump();
      await t.tap(detailKey('artwork-share-system'));
      await t.pump();
      expect(f.media.shares.length, 1);
      expect(f.media.shares.single.$2!.width, greaterThanOrEqualTo(48));
      f.media.pending!.complete(DownloadShareOutcome.dismissed);
      await settleViewer(t);
      expect(find.text('操作未完成，请重试'), findsNothing);
    },
  );
  testWidgets(
    'share failure can retry and report requires inline confirmation',
    (t) async {
      await mount(t);
      f.links.fails = true;
      await share(t);
      await detailTap(t, 'artwork-share-copy');
      expect(find.text('操作未完成，请重试'), findsOneWidget);
      f.links.fails = false;
      await detailTap(t, 'artwork-share-copy');
      expect(find.text('已复制作品链接'), findsOneWidget);
      await share(t);
      await detailTap(t, 'artwork-share-report');
      expect(f.reports.opened, isEmpty);
      expect(find.byType(AlertDialog), findsNothing);
      await detailTap(t, 'artwork-report-confirm');
      expect(f.reports.opened, ['100000001']);
      expect(find.text('举报成功'), findsNothing);
    },
  );
  testWidgets(
    'replaced action adapter closes sheet and discards late copy feedback',
    (t) async {
      await mount(t);
      await share(t);
      f.links.pendingCopy = Completer<void>();
      await t.tap(detailKey('artwork-share-copy'));
      await t.pump();
      f.activeLinks = DetailLinks();
      f.container.invalidate(artworkLinkActionsProvider);
      await t.pump();
      await t.pump();
      f.links.pendingCopy!.complete();
      await settleViewer(t);
      expect(detailKey('artwork-share-sheet'), findsNothing);
      expect(find.text('已复制作品链接'), findsNothing);
    },
  );
  testWidgets(
    'bookmark behavior reuses app preferences and retries failed selection',
    (t) async {
      await mount(t, route: '/settings/bookmark-behavior');
      f.preferences.fails = true;
      await detailTap(t, 'bookmark-behavior-private');
      expect(
        f.container.read(interactionPreferencesProvider).bookmarkRange,
        DefaultBookmarkRange.public,
      );
      expect(detailKey('bookmark-behavior-save-error'), findsOneWidget);
      f.preferences.fails = false;
      await t.ensureVisible(detailKey('bookmark-behavior-save-error'));
      await t.tap(find.text('重试'));
      await settleViewer(t);
      expect(
        f.container.read(interactionPreferencesProvider).bookmarkRange,
        DefaultBookmarkRange.private,
      );
      final toggle = find.descendant(
        of: detailKey('bookmark-behavior-direct'),
        matching: find.byType(AppSwitch),
      );
      await t.tap(toggle);
      await settleViewer(t);
      expect(
        f.container.read(interactionPreferencesProvider).directBookmark,
        isFalse,
      );
    },
  );
  testWidgets('last-used without a saved scope opens the editor', (t) async {
    await mount(t);
    await f.container
        .read(appPreferencesProvider.notifier)
        .update(
          f.preferences.value.copyWith(
            interaction: const InteractionPreferences(
              bookmarkRange: DefaultBookmarkRange.lastUsed,
            ),
          ),
        );
    await settleViewer(t);
    await detailTap(t, 'bookmark-100000001');
    expect(detailKey('bookmark-editor-sheet'), findsOneWidget);
    expect(find.text('请选择公开或私密收藏'), findsOneWidget);
    expect(
      t.widget<FilledButton>(detailKey('bookmark-save')).onPressed,
      isNull,
    );
    await detailTap(t, 'bookmark-visibility-private');
    expect(
      t.widget<FilledButton>(detailKey('bookmark-save')).onPressed,
      isNotNull,
    );
    expect(f.repository.writes, 0);
  });
  testWidgets('repository replacement removes open bookmark draft', (t) async {
    await mount(t);
    await editor(t);
    f.activeRepository = DetailRepository(f.work);
    f.container.invalidate(artworkRepositoryProvider);
    await settleViewer(t);
    expect(detailKey('bookmark-editor-sheet'), findsNothing);
    expect(f.activeRepository.writes, 0);
  });
  testWidgets('narrow large keyboard keeps bookmark input and save reachable', (
    t,
  ) async {
    await mount(t);
    t.view.physicalSize = const Size(320, 640);
    t.view.viewInsets = const FakeViewPadding(bottom: 240);
    t.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
    await settleViewer(t);
    await editor(t);
    await t.enterText(detailKey('bookmark-tag-input'), '小屏');
    await detailTap(t, 'bookmark-save');
    expect(f.repository.writes, 1);
    expect(t.takeException(), isNull);
  });
  testWidgets(
    'uncertain bookmark verifies without resubmitting and remembers confirmed scope',
    (t) async {
      await mount(t);
      await editor(t);
      await detailTap(t, 'bookmark-visibility-private');
      await t.enterText(detailKey('bookmark-tag-input'), '核对');
      f.repository.commitThenTimeout = true;
      f.repository.failReadBookmark = true;
      await detailTap(t, 'bookmark-save');
      expect(
        f.container.read(bookmarkProvider('100000001')).needsConfirmation,
        isTrue,
      );
      expect(
        t.widget<TextField>(detailKey('bookmark-tag-input')).enabled,
        isFalse,
      );
      expect(f.repository.writes, 1);
      f.repository.failReadBookmark = false;
      await detailTap(t, 'bookmark-save');
      expect(f.repository.writes, 1);
      expect(detailKey('bookmark-editor-sheet'), findsNothing);
      expect(
        f.container.read(bookmarkPreferencesProvider).visibility,
        BookmarkVisibility.private,
      );
      expect(find.text('已私密收藏'), findsNothing);
    },
  );
  testWidgets('private direct save and disabled notice use shared preference', (
    t,
  ) async {
    await mount(t);
    await f.container
        .read(appPreferencesProvider.notifier)
        .update(
          f.preferences.value.copyWith(
            interaction: const InteractionPreferences(
              bookmarkRange: DefaultBookmarkRange.private,
              bookmarkNotice: false,
            ),
          ),
        );
    await detailTap(t, 'bookmark-100000001');
    expect(
      f.container.read(bookmarkProvider('100000001')).visibility,
      BookmarkVisibility.private,
    );
    expect(find.byType(SnackBar), findsNothing);
    expect(f.repository.writes, 1);
  });
}

Future<void> _waitForImageShares(
  WidgetTester t,
  DetailFixture fixture,
  int count, {
  bool settle = true,
}) async {
  final reached = await t.runAsync(() async {
    for (var i = 0; i < 50; i++) {
      if (fixture.imageShares.requests.length >= count) return true;
      await Future<void>.delayed(const Duration(milliseconds: 10));
    }
    return false;
  });
  expect(reached, isTrue);
  if (settle) await settleViewer(t);
}

Future<Uint8List> _captureScreen(WidgetTester t, GlobalKey key) async {
  final boundary =
      key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  final bytes = await t.runAsync(() async {
    final image = await boundary.toImage(pixelRatio: 1);
    try {
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      return data?.buffer.asUint8List();
    } finally {
      image.dispose();
    }
  });
  return bytes!;
}

Future<void> _writeArtifact(
  WidgetTester t,
  String path,
  Uint8List bytes,
) async {
  final written = await t.runAsync(() async {
    var target = File(path);
    final extension = path.lastIndexOf('.');
    final stem = path.substring(0, extension);
    final suffix = path.substring(extension);
    var index = 2;
    while (await target.exists()) {
      target = File('$stem-$index$suffix');
      index++;
    }
    await target.writeAsBytes(bytes, flush: true);
    return target.path;
  });
  expect(written, isNotNull);
}

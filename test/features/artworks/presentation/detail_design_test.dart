import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/app/router.dart';
import 'package:pixivo/core/errors/app_failure.dart';
import 'package:pixivo/features/artworks/application/artwork_actions_provider.dart';
import 'package:pixivo/features/artworks/application/artwork_providers.dart';
import 'package:pixivo/features/artworks/application/bookmark_controller.dart';
import 'package:pixivo/features/artworks/domain/bookmark_visibility.dart';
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
    await f.mount(t, route: route, immersive: immersive);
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
      expect(first.top, 92);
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
      expect(t.widget<SnackBar>(find.byType(SnackBar)).showCloseIcon, isTrue);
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
    await detailTap(t, 'artwork-share-browser');
    expect(f.links.opened, ['100000001']);
    expect(
      t.widget<TextButton>(detailKey('artwork-share-poster')).onPressed,
      isNull,
    );
    expect(
      t.widget<TextButton>(detailKey('artwork-share-qr')).onPressed,
      isNull,
    );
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

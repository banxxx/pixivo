import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/features/artworks/domain/bookmark_detail.dart';
import 'package:pixivo/features/artworks/domain/bookmark_visibility.dart';
import 'package:pixivo/features/artworks/presentation/widgets/bookmark_editor_controls.dart';
import 'package:pixivo/features/artworks/application/artwork_account_scope.dart';
import 'package:pixivo/features/auth/application/auth_providers.dart';
import 'package:pixivo/features/novels/application/novel_providers.dart';
import 'package:pixivo/features/novels/presentation/novel_bookmark_sheet.dart';

import '../../support/novel_detail_fakes.dart';
import '../../support/service_recovery_fakes.dart';
import '../../support/image_loading.dart';

void main() {
  const actionKey = (kind: NovelActionKind.bookmark, id: '810001');
  for (final lostResponse in [false, true]) {
    test(
      'Z3 submitted bookmark with lost response $lostResponse stays locked on stale immediate readback',
      () async {
        final repo = ServiceDetailRemote()
          ..loseResponse = lostResponse
          ..readback = BookmarkDetail(isBookmarked: false);
        final container = ProviderContainer(
          overrides: [
            novelRepositoryProvider.overrideWithValue(repo),
            currentUserIdProvider.overrideWithValue('synthetic'),
            artworkAccountScopeProvider.overrideWithValue(
              const ArtworkAccountScope(
                accountScope: 'synthetic',
                accountEpoch: 1,
              ),
            ),
          ],
        );
        addTearDown(container.dispose);
        final controller = container.read(
          novelActionProvider(actionKey).notifier,
        );
        expect(
          await controller.set(
            true,
            visibility: BookmarkVisibility.private,
            tags: ['合成'],
          ),
          false,
        );
        expect(container.read(novelActionProvider(actionKey)).uncertain, true);
        expect(await controller.verify(), false);
        expect(await controller.set(true), false);
        expect(repo.writes, 1);
        repo.readback = null;
        expect(await controller.verify(), true);
        expect(
          container.read(novelActionProvider(actionKey)).pendingBookmark,
          isNull,
        );
      },
    );
  }

  testWidgets(
    'Z3 uncertain removal preserves prior private tags and closes on read-only confirmation',
    (t) async {
      final repo = ServiceDetailRemote();
      final f = await mountDetail(t, remote: repo);
      final controller = f.container.read(
        novelActionProvider(actionKey).notifier,
      );
      await controller.set(
        true,
        visibility: BookmarkVisibility.private,
        tags: ['合成旧标签'],
      );
      repo.confirmAfterWrite = true;
      expect(await controller.set(false), false);
      final state = f.container.read(novelActionProvider(actionKey));
      expect(state.pendingBookmark!.tags, ['合成旧标签']);
      await detailTap(t, 'novel-top-bookmark');
      expect(find.text('合成旧标签'), findsOneWidget);
      repo.failConfirm = false;
      await detailTap(t, 'novel-bookmark-verify');
      expect(find.byType(NovelBookmarkSheet), findsNothing);
      expect(repo.writes, 2);
      expect(f.preferences.writes, 0);
      expect(f.container.read(novelActionProvider(actionKey)).value, false);
    },
  );
  Future<DetailFixture> unknown(WidgetTester t, {bool large = false}) async {
    final repo = ServiceDetailRemote()..confirmAfterWrite = true;
    final f = await mountDetail(
      t,
      remote: repo,
      size: large ? const Size(320, 640) : const Size(390, 844),
      scale: large ? 2 : 1,
    );
    await detailTap(t, 'novel-top-bookmark');
    await t.tap(find.text('私密'));
    await t.enterText(detailKey('novel-bookmark-tags'), '合成甲 合成乙');
    await detailTap(t, 'novel-bookmark-save');
    expect(f.container.read(novelActionProvider(actionKey)).uncertain, true);
    return f;
  }

  testWidgets(
    'Z3 unknown bookmark retains original private draft across close and reopen without a read or write',
    (t) async {
      final f = await unknown(t);
      final repo = f.remote as ServiceDetailRemote;
      expect(detailKey('novel-bookmark-save'), findsNothing);
      expect(detailKey('novel-bookmark-retry'), findsNothing);
      expect(
        t.widget<TextField>(detailKey('novel-bookmark-tags')).enabled,
        false,
      );
      final reads = repo.bookmarkReads;
      await detailTap(t, 'novel-bookmark-later');
      await detailTap(t, 'novel-top-bookmark');
      expect(repo.bookmarkReads, reads);
      expect(repo.writes, 1);
      expect(find.text('合成甲'), findsOneWidget);
      expect(
        t
            .widget<BookmarkVisibilitySelector>(
              find.byType(BookmarkVisibilitySelector),
            )
            .selected,
        BookmarkVisibility.private,
      );
      expect(f.container.read(novelActionProvider(actionKey)).uncertain, true);
    },
  );

  for (final mismatch in ['missing', 'visibility', 'tags']) {
    testWidgets(
      'Z3 $mismatch readback keeps unknown bookmark locked without another POST',
      (t) async {
        final f = await unknown(t);
        final repo = f.remote as ServiceDetailRemote;
        repo.readback = BookmarkDetail(
          isBookmarked: mismatch != 'missing',
          visibility: mismatch == 'visibility'
              ? BookmarkVisibility.public
              : BookmarkVisibility.private,
          tags: mismatch == 'tags' ? ['合成甲'] : ['合成甲', '合成乙'],
        );
        await detailTap(t, 'novel-bookmark-verify');
        final state = f.container.read(novelActionProvider(actionKey));
        expect(state.uncertain, true);
        expect(state.pendingBookmark!.tags, ['合成甲', '合成乙']);
        expect(
          await f.container
              .read(novelActionProvider(actionKey).notifier)
              .set(true),
          false,
        );
        expect(repo.writes, 1);
        expect(detailKey('novel-bookmark-save'), findsNothing);
        repo.readback = null;
        repo.failConfirm = false;
        await detailTap(t, 'novel-bookmark-verify');
        expect(find.byType(NovelBookmarkSheet), findsNothing);
        expect(
          f.container.read(novelActionProvider(actionKey)).uncertain,
          false,
        );
        expect(repo.writes, 1);
      },
    );
  }
  testWidgets(
    'Z3 failed read-only check can retry with duplicate clicks suppressed',
    (t) async {
      final f = await unknown(t);
      final repo = f.remote as ServiceDetailRemote;
      await detailTap(t, 'novel-bookmark-verify');
      expect(detailKey('novel-bookmark-verify'), findsOneWidget);
      final gate = Completer<BookmarkDetail>();
      repo.bookmarkGate = gate;
      final reads = repo.bookmarkReads;
      final button = t.widget<FilledButton>(detailKey('novel-bookmark-verify'));
      button.onPressed!();
      button.onPressed!();
      await t.pump();
      expect(repo.bookmarkReads, reads + 1);
      gate.complete(
        BookmarkDetail(
          isBookmarked: true,
          visibility: BookmarkVisibility.private,
          tags: ['合成乙', '合成甲'],
        ),
      );
      await settleImageWidgets(t);
      expect(find.byType(NovelBookmarkSheet), findsNothing);
      expect(repo.writes, 1);
    },
  );
  for (final change in ['account', 'repository']) {
    testWidgets(
      'Z3 $change change discards late verification and frozen draft',
      (t) async {
        final f = await unknown(t);
        final repo = f.remote as ServiceDetailRemote;
        final gate = Completer<BookmarkDetail>();
        repo.bookmarkGate = gate;
        await t.tap(detailKey('novel-bookmark-verify'));
        await t.pump();
        f.change(change);
        await t.pump();
        gate.complete(
          BookmarkDetail(
            isBookmarked: true,
            visibility: BookmarkVisibility.private,
            tags: ['合成甲', '合成乙'],
          ),
        );
        await settleImageWidgets(t);
        expect(find.byType(NovelBookmarkSheet), findsNothing);
        expect(
          f.container.read(novelActionProvider(actionKey)).pendingBookmark,
          isNull,
        );
        expect(f.preferences.writes, 0);
        expect(repo.writes, 1);
      },
    );
  }
  testWidgets('Z3 large unknown sheet keeps verify and later reachable', (
    t,
  ) async {
    await unknown(t, large: true);
    await t.ensureVisible(detailKey('novel-bookmark-verify'));
    expect(detailKey('novel-bookmark-verify').hitTestable(), findsOneWidget);
    await detailTap(t, 'novel-bookmark-later');
    expect(find.byType(NovelBookmarkSheet), findsNothing);
    expect(t.takeException(), isNull);
  });
}

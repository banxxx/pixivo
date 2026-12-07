import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/core/pagination/page_result.dart';
import 'package:pixivo/features/artists/application/artist_providers.dart';
import 'package:pixivo/features/artists/domain/artist_preview.dart';
import 'package:pixivo/features/artists/domain/artist_query.dart';
import 'package:pixivo/features/content_control/application/blocking_scope.dart';
import 'package:pixivo/features/content_control/application/content_control_providers.dart';
import 'package:pixivo/features/content_control/application/official_mute_provider.dart';
import 'package:pixivo/features/content_control/domain/content_controls.dart';
import 'package:pixivo/features/content_control/domain/official_mute.dart';
import 'package:pixivo/features/settings/application/app_preferences_provider.dart';
import 'package:pixivo/features/settings/domain/app_preferences.dart';

import '../../support/blocking_fakes.dart';
import '../../support/content_fakes.dart';
import '../../support/viewer_fakes.dart';

void main() {
  Finder k(String key) => find.byKey(ValueKey(key));
  Future<BlockingFixture> mount(
    WidgetTester t, {
    BlockingFixture? fixture,
    String route = '/settings/content/hidden?section=mute',
    Size size = const Size(390, 844),
    double scale = 1,
    bool dark = false,
    double keyboard = 0,
  }) async {
    t.view.physicalSize = size;
    t.view.devicePixelRatio = 1;
    t.view.viewInsets = FakeViewPadding(bottom: keyboard);
    t.platformDispatcher.textScaleFactorTestValue = scale;
    addTearDown(t.view.reset);
    addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
    final f = fixture ?? BlockingFixture();
    if (dark) {
      f.container.read(appPreferencesProvider);
      await t.pump();
      await f.container
          .read(appPreferencesProvider.notifier)
          .update(const AppPreferences(appearance: AppAppearance.dark));
    }
    addTearDown(() async {
      await t.pumpWidget(const SizedBox.shrink());
      await t.pump();
      f.dispose();
    });
    await f.mount(t, route: route);
    return f;
  }

  Future<void> target(WidgetTester t, String label) async {
    await blockingTap(t, 'blocking-target-menu');
    await t.tap(find.text(label).last);
    await settleViewer(t);
  }

  const addLocal = '/settings/content/hidden/add?section=local',
      addMute = '/settings/content/hidden/add?section=mute';
  testWidgets(
    'management filters actual mute name account and tag without remote search',
    (t) async {
      final f = BlockingFixture()..seed();
      f.mute.entries.add(
        const OfficialMuteEntry(
          kind: OfficialMuteKind.tag,
          value: '月 夜',
          label: '月 夜',
        ),
      );
      await mount(t, fixture: f);
      await blockingSearch(t, 'muted_2');
      expect(k('blocking-mute-row-artist-940003'), findsOneWidget);
      expect(k('blocking-mute-row-artist-940001'), findsNothing);
      expect(f.artists.calls, isEmpty);
      expect(find.text('官方屏蔽 · 5 项'), findsOneWidget);
      await blockingSearch(t, '月 夜');
      expect(k('blocking-mute-row-tag-月 夜'), findsOneWidget);
    },
  );
  testWidgets('block tab has no invented people counts or enabled add', (
    t,
  ) async {
    final f = await mount(t, route: '/settings/content/hidden?section=block');
    expect(find.text('官方黑名单尚未接入'), findsWidgets);
    expect(t.widget<TextButton>(k('blocking-add')).onPressed, isNull);
    expect(f.mute.writes, 0);
    expect(f.local.writes, 0);
  });
  testWidgets(
    'local search remove undo preserve actual rule and failure retains it',
    (t) async {
      final f = BlockingFixture()..seed();
      await mount(
        t,
        fixture: f,
        route: '/settings/content/hidden?section=local',
      );
      await blockingSearch(t, '940004');
      expect(k('blocking-local-row-artist-940004'), findsOneWidget);
      f.local.failWrite = true;
      await t.tap(find.text('解除'));
      await settleViewer(t);
      expect(f.local.value.rules, hasLength(5));
      f.local.failWrite = false;
      await t.tap(find.text('解除'));
      await settleViewer(t);
      expect(f.local.value.rules, hasLength(4));
      await t.tap(find.text('撤销'));
      await settleViewer(t);
      expect(f.local.value.rules, hasLength(5));
    },
  );
  testWidgets('unreadable local rules disable add until retry', (t) async {
    final f = BlockingFixture();
    f.local.failRead = true;
    await mount(t, fixture: f, route: '/settings/content/hidden?section=local');
    expect(t.widget<TextButton>(k('blocking-add')).onPressed, isNull);
    f.local.failRead = false;
    await t.tap(find.text('重新读取'));
    await settleViewer(t);
    expect(t.widget<TextButton>(k('blocking-add')).onPressed, isNotNull);
  });
  testWidgets('mute load failure retries without writes', (t) async {
    final f = BlockingFixture();
    f.mute.failRead = true;
    await mount(t, fixture: f);
    expect(k('blocking-mute-retry'), findsOneWidget);
    f.mute.failRead = false;
    await blockingTap(t, 'blocking-mute-retry');
    expect(f.mute.writes, 0);
    expect(t.widget<TextButton>(k('blocking-add')).onPressed, isNotNull);
  });
  testWidgets('help explains current capabilities and closes from action', (
    t,
  ) async {
    await mount(t);
    await blockingTap(t, 'blocking-help');
    expect(k('blocking-differences-dialog'), findsOneWidget);
    expect(find.textContaining('本版本暂不提供添加或解除'), findsOneWidget);
    await blockingTap(t, 'blocking-help-done');
    expect(k('blocking-differences-dialog'), findsNothing);
  });
  testWidgets(
    'artist search is debounced cancelled on clear and pagination keeps errors',
    (t) async {
      final f = BlockingFixture();
      f.artists.hasMore = true;
      await mount(t, fixture: f, route: addLocal);
      expect(f.artists.calls, isEmpty);
      await t.enterText(k('blocking-search-input'), '月');
      await t.pump(const Duration(milliseconds: 100));
      expect(f.artists.calls, isEmpty);
      await blockingTap(t, 'blocking-clear');
      await t.pump(const Duration(milliseconds: 350));
      expect(f.artists.calls, isEmpty);
      await blockingSearch(t, '月');
      expect(f.artists.calls.last.$1, isA<SearchArtistsQuery>());
      f.artists.failAppend = true;
      await blockingTap(t, 'blocking-search-more');
      expect(k('blocking-result-940001'), findsOneWidget);
      expect(find.textContaining('后续结果加载失败'), findsOneWidget);
      f.artists.failAppend = false;
      await blockingTap(t, 'blocking-search-more');
      expect(k('blocking-result-940006'), findsOneWidget);
      expect(find.text('已加载 6 位用户'), findsOneWidget);
    },
  );
  testWidgets('initial search failure retries and empty result stays empty', (
    t,
  ) async {
    final f = BlockingFixture();
    f.artists.failList = true;
    await mount(t, fixture: f, route: addLocal);
    await blockingSearch(t, '月');
    expect(k('blocking-search-retry'), findsOneWidget);
    f.artists.failList = false;
    f.artists.empty = true;
    await blockingTap(t, 'blocking-search-retry');
    expect(find.text('已加载 0 位用户'), findsOneWidget);
    expect(f.local.writes, 0);
  });
  testWidgets(
    'local search saves author name remains open and suppresses duplicates',
    (t) async {
      final f = await mount(t, route: addLocal);
      await blockingSearch(t, '月');
      await blockingTap(t, 'blocking-add-artist-940001');
      expect(f.local.value.rules.single.kind, HiddenContentKind.artist);
      expect(f.local.value.rules.single.label, '合成月见作者 1');
      expect(k('blocking-add-header'), findsOneWidget);
      expect(find.text('已添加'), findsOneWidget);
      await blockingTap(t, 'blocking-add-artist-940001');
      expect(f.local.writes, 1);
    },
  );
  testWidgets('local save failure keeps input and result available for retry', (
    t,
  ) async {
    final f = await mount(t, route: addLocal);
    await blockingSearch(t, '月');
    f.local.failWrite = true;
    await blockingTap(t, 'blocking-add-artist-940001');
    expect(f.local.value.rules, isEmpty);
    expect(
      t.widget<TextField>(k('blocking-search-input')).controller!.text,
      '月',
    );
    f.local.failWrite = false;
    await blockingTap(t, 'blocking-add-artist-940001');
    expect(f.local.value.rules, hasLength(1));
  });
  testWidgets('local exact tags and numeric artwork IDs remain supported', (
    t,
  ) async {
    final f = await mount(t, route: addLocal);
    await target(t, '精确标签');
    await blockingSearch(t, ' 月 夜 ');
    await blockingTap(t, 'blocking-add-value');
    expect(f.local.value.rules.single.value, '月 夜');
    expect(f.local.value.rules.single.kind, HiddenContentKind.tag);
    await target(t, '作品 ID');
    await blockingSearch(t, '../1');
    expect(t.widget<FilledButton>(k('blocking-add-value')).onPressed, isNull);
    await blockingSearch(t, '940123');
    await blockingTap(t, 'blocking-add-value');
    expect(f.local.value.rules.last.kind, HiddenContentKind.artwork);
  });
  testWidgets(
    'official add requires confirmation and reconciles response once',
    (t) async {
      final f = await mount(t, route: addMute);
      await blockingSearch(t, '月');
      await blockingTap(t, 'blocking-add-artist-940001');
      expect(f.mute.writes, 0);
      await t.tap(find.text('取消'));
      await settleViewer(t);
      expect(f.mute.writes, 0);
      f.mute.loseWriteResponse = true;
      await blockingTap(t, 'blocking-add-artist-940001');
      await blockingTap(t, 'blocking-confirm-mute');
      expect(f.mute.writes, 1);
      expect(f.mute.entries.single.value, '940001');
      expect(find.text('已添加'), findsOneWidget);
    },
  );
  testWidgets('unknown mute write locks all adds and retry only rereads', (
    t,
  ) async {
    final f = await mount(t, route: addMute);
    await blockingSearch(t, '月');
    await blockingTap(t, 'blocking-add-artist-940001');
    f.mute.failRead = true;
    await blockingTap(t, 'blocking-confirm-mute');
    expect(f.container.read(officialMuteProvider).needsVerification, isTrue);
    expect(f.mute.writes, 1);
    await blockingTap(t, 'blocking-add-artist-940002');
    expect(f.mute.writes, 1);
    f.mute.failRead = false;
    await blockingTap(t, 'blocking-mute-retry');
    expect(f.container.read(officialMuteProvider).needsVerification, isFalse);
    expect(f.mute.writes, 1);
  });
  testWidgets(
    'official exact tag and author ID preserve input and confirmation',
    (t) async {
      final f = await mount(t, route: addMute);
      await target(t, '精确标签');
      await blockingSearch(t, ' 月 夜 ');
      await blockingTap(t, 'blocking-add-value');
      expect(f.mute.writes, 0);
      await blockingTap(t, 'blocking-confirm-mute');
      expect(f.mute.entries.single.kind, OfficialMuteKind.tag);
      expect(f.mute.entries.single.value, '月 夜');
      await target(t, '作者 ID');
      await blockingSearch(t, '0');
      expect(t.widget<FilledButton>(k('blocking-add-value')).onPressed, isNull);
      await blockingSearch(t, '940123');
      await blockingTap(t, 'blocking-add-value');
      await blockingTap(t, 'blocking-confirm-mute');
      expect(f.mute.writes, 2);
      expect(f.mute.entries.last.kind, OfficialMuteKind.artist);
      expect(f.mute.entries.last.value, '940123');
      expect(f.artists.calls, isEmpty);
    },
  );
  for (final offline in [false, true]) {
    testWidgets(
      'guest or unavailable official repository cannot add offline=$offline',
      (t) async {
        final f = BlockingFixture();
        if (offline) {
          f.activeMute = null;
        } else {
          f.userId = null;
        }
        await mount(t, fixture: f, route: addMute);
        await target(t, '作者 ID');
        await blockingSearch(t, '940123');
        expect(
          t.widget<FilledButton>(k('blocking-add-value')).onPressed,
          isNull,
        );
        expect(f.mute.writes, 0);
        expect(f.mute.reads, 0);
      },
    );
  }
  testWidgets(
    'server quota is shared with tags and fallback keeps author query',
    (t) async {
      final f = BlockingFixture();
      f.mute.limit = 1;
      f.mute.entries.add(
        const OfficialMuteEntry(
          kind: OfficialMuteKind.tag,
          value: '合成',
          label: '合成',
        ),
      );
      await mount(t, fixture: f, route: addMute);
      await blockingSearch(t, '月');
      expect(k('blocking-limit'), findsOneWidget);
      await blockingTap(t, 'blocking-add-artist-940001');
      expect(f.mute.writes, 0);
      await blockingTap(t, 'blocking-add-local-fallback');
      expect(find.text('添加本地屏蔽'), findsOneWidget);
      expect(
        t.widget<TextField>(k('blocking-search-input')).controller!.text,
        '月',
      );
      await blockingTap(t, 'blocking-add-artist-940001');
      expect(f.local.value.rules, hasLength(1));
      expect(f.mute.writes, 0);
    },
  );
  testWidgets('official remove requires confirmation and failure keeps row', (
    t,
  ) async {
    final f = BlockingFixture()..seed();
    await mount(t, fixture: f);
    await blockingSearch(t, '940001');
    await t.tap(find.text('解除'));
    await settleViewer(t);
    f.mute.rejectWrite = true;
    await blockingTap(t, 'blocking-confirm-mute');
    expect(f.mute.entries, hasLength(4));
    expect(k('blocking-mute-row-artist-940001'), findsOneWidget);
  });
  testWidgets(
    'Premium cancellation failure retry and duplicate suppression are real',
    (t) async {
      final f = BlockingFixture();
      f.mute.limit = 0;
      await mount(t, fixture: f, route: addMute);
      await blockingTap(t, 'blocking-premium');
      await t.tap(find.text('取消'));
      await settleViewer(t);
      expect(f.links.calls, 0);
      await blockingTap(t, 'blocking-premium');
      f.links.opened = false;
      await blockingTap(t, 'blocking-premium-open');
      expect(f.links.calls, 1);
      expect(find.text('无法打开说明页，请重试。'), findsOneWidget);
      f.links.pending = Completer<bool>();
      await t.tap(k('blocking-premium-open'));
      await t.pump();
      await t.tap(k('blocking-premium-open'));
      await t.pump();
      expect(f.links.calls, 2);
      f.links.pending!.complete(true);
      await settleViewer(t);
      expect(k('blocking-premium-open'), findsNothing);
    },
  );
  testWidgets(
    'dependency replacement closes help and clears management search',
    (t) async {
      final f = await mount(t);
      await blockingSearch(t, '旧草稿');
      await blockingTap(t, 'blocking-help');
      f.activeLocal = SyntheticContentControls();
      f.container.invalidate(contentControlsRepositoryProvider);
      await settleViewer(t);
      expect(k('blocking-differences-dialog'), findsNothing);
      expect(
        t.widget<TextField>(k('blocking-search-input')).controller!.text,
        isEmpty,
      );
    },
  );
  testWidgets('late Premium response cannot act after adapter replacement', (
    t,
  ) async {
    final f = BlockingFixture();
    f.mute.limit = 0;
    await mount(t, fixture: f);
    await blockingTap(t, 'blocking-add');
    await blockingTap(t, 'blocking-premium');
    f.links.pending = Completer<bool>();
    await t.tap(k('blocking-premium-open'));
    await t.pump();
    f.activeLinks = BlockingTestLinks();
    f.container.invalidate(blockingLinksProvider);
    await t.pump();
    await t.pump();
    f.links.pending!.complete(false);
    await settleViewer(t);
    expect(k('blocking-premium-open'), findsNothing);
    expect(k('blocking-add-header'), findsNothing);
    expect(f.activeLinks.calls, 0);
    expect(find.text('无法打开说明页，请重试。'), findsNothing);
    expect(t.takeException(), isNull);
  });
  testWidgets('scope change also discards an open target menu', (t) async {
    final f = await mount(t);
    await blockingTap(t, 'blocking-add');
    await blockingTap(t, 'blocking-target-menu');
    f.activeLocal = SyntheticContentControls();
    f.container.invalidate(contentControlsRepositoryProvider);
    await settleViewer(t);
    expect(find.text('精确标签'), findsNothing);
    expect(k('blocking-add-header'), findsNothing);
    expect(t.takeException(), isNull);
  });
  testWidgets('direct add route returns to management after scope change', (
    t,
  ) async {
    final f = await mount(t, route: addLocal);
    f.container.read(viewerScopeProvider.notifier).change();
    await settleViewer(t);
    expect(k('blocking-add-header'), findsNothing);
    expect(k('blocking-header'), findsOneWidget);
    expect(t.takeException(), isNull);
  });
  testWidgets(
    'account change removes stacked add and confirmation without write',
    (t) async {
      final f = await mount(t);
      await blockingTap(t, 'blocking-add');
      await blockingSearch(t, '月');
      await blockingTap(t, 'blocking-add-artist-940001');
      f.container.read(viewerScopeProvider.notifier).change();
      await settleViewer(t);
      expect(k('blocking-confirm-mute'), findsNothing);
      expect(k('blocking-add-header'), findsNothing);
      expect(f.mute.writes, 0);
    },
  );
  testWidgets('repository change discards search and late results', (t) async {
    final f = await mount(t);
    await blockingTap(t, 'blocking-add');
    f.artists.pending = Completer<PageResult<ArtistPreview>>();
    await t.enterText(k('blocking-search-input'), '月');
    await t.pump(const Duration(milliseconds: 350));
    f.activeArtists = BlockingArtists();
    f.container.invalidate(artistRepositoryProvider);
    await t.pump();
    await t.pump();
    f.artists.pending!.complete(PageResult(items: const []));
    await settleViewer(t);
    expect(k('blocking-add-header'), findsNothing);
    expect(f.activeArtists.calls, isEmpty);
  });
  testWidgets(
    'late local save cannot display success or write the replacement scope',
    (t) async {
      final f = await mount(t);
      await blockingTap(t, 'blocking-tab-local');
      await blockingTap(t, 'blocking-add');
      await blockingSearch(t, '月');
      final gate = Completer<void>();
      f.local.beforeWrite = () => gate.future;
      await t.tap(k('blocking-add-artist-940001'));
      await t.pump();
      expect(f.local.writes, 1);
      await t.tap(k('blocking-add-artist-940001'));
      await t.pump();
      expect(f.local.writes, 1);
      f.activeLocal = SyntheticContentControls();
      f.container.invalidate(contentControlsRepositoryProvider);
      await t.pump();
      gate.complete();
      await settleViewer(t);
      expect(f.activeLocal.writes, 0);
      expect(k('blocking-add-header'), findsNothing);
    },
  );
  for (final landscape in [false, true]) {
    for (final section in ['mute', 'block', 'local']) {
      testWidgets('management $section responsive landscape=$landscape', (
        t,
      ) async {
        final f = BlockingFixture()..seed();
        await mount(
          t,
          fixture: f,
          route: '/settings/content/hidden?section=$section',
          size: landscape ? const Size(844, 390) : const Size(320, 640),
          scale: 2,
          dark: true,
        );
        expect(t.takeException(), isNull);
        final selectedRect = t.getRect(k('blocking-tab-$section'));
        expect(selectedRect.left, greaterThanOrEqualTo(0));
        expect(selectedRect.right, lessThanOrEqualTo(landscape ? 844 : 320));
        await blockingTap(t, 'blocking-help');
        await blockingTap(t, 'blocking-help-done');
        expect(t.takeException(), isNull);
      });
    }
    testWidgets('add page double type keyboard landscape=$landscape', (
      t,
    ) async {
      final f = BlockingFixture();
      f.mute.limit = 0;
      await mount(
        t,
        fixture: f,
        route: addMute,
        size: landscape ? const Size(844, 390) : const Size(320, 640),
        scale: 2,
        dark: true,
        keyboard: landscape ? 120 : 240,
      );
      await blockingSearch(t, '月');
      await blockingTap(t, 'blocking-add-local-fallback');
      await blockingTap(t, 'blocking-add-artist-940001');
      expect(f.local.value.rules, hasLength(1));
      expect(t.takeException(), isNull);
    });
  }
}

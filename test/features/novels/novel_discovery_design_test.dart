import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/core/pagination/page_result.dart';
import 'package:pixivo/features/content_control/application/content_control_providers.dart';
import 'package:pixivo/features/content_control/domain/content_controls.dart';
import 'package:pixivo/features/novels/application/novel_providers.dart';
import 'package:pixivo/features/novels/domain/novel.dart';

import '../../support/novel_discovery_fakes.dart';
import '../../support/image_loading.dart';

const rec = NovelQuery();
const searchLocation = '/search?type=novel&word=银月';
void main() {
  testWidgets('U2 changing user closes the old sort popup', (t) async {
    final f = await mountDiscovery(t, location: searchLocation);
    await ndTap(t, 'search-sort');
    f.change('user');
    await settleImageWidgets(t);
    expect(nd('search-sort-menu'), findsNothing);
    expect(t.widget<TextField>(nd('search-input')).controller!.text, '');
  });
  testWidgets(
    'U2 recommendations and weekly ranking use independent requests',
    (t) async {
      final f = await mountDiscovery(t);
      expect(f.remote.queries(NovelFeedKind.recommended), [rec]);
      final q = f.remote.queries(NovelFeedKind.ranking).single;
      expect(q.ranking, NovelRanking.week);
      expect(q.date, isNull);
      expect(nd('nd-card-840001'), findsOneWidget);
      expect(nd('nr-row-840011'), findsOneWidget);
      expect(f.artworks.calls, 0);
      expect(find.textContaining('章'), findsNothing);
    },
  );
  testWidgets(
    'U2 recommendation failure keeps weekly and retries only recommendation',
    (t) async {
      final f = await mountDiscovery(
        t,
        fixture: DiscoveryFixture(
          remote: DiscoveryRemote()..failed.add(NovelFeedKind.recommended),
        ),
      );
      expect(nd('nr-row-840011'), findsOneWidget);
      expect(nd('nd-recommend-error'), findsOneWidget);
      f.remote.failed.clear();
      await ndTap(t, 'nd-recommend-error-retry');
      expect(nd('nd-card-840001'), findsOneWidget);
      expect(f.remote.queries(NovelFeedKind.ranking), hasLength(1));
      expect(f.remote.queries(NovelFeedKind.recommended), hasLength(2));
    },
  );
  testWidgets(
    'U2 weekly failure keeps recommendations and retries only weekly',
    (t) async {
      final f = await mountDiscovery(
        t,
        fixture: DiscoveryFixture(
          remote: DiscoveryRemote()..failed.add(NovelFeedKind.ranking),
        ),
      );
      expect(nd('nd-card-840001'), findsOneWidget);
      f.remote.failed.clear();
      await ndTap(t, 'nd-week-error-retry');
      expect(nd('nr-row-840011'), findsOneWidget);
      expect(f.remote.queries(NovelFeedKind.recommended), hasLength(1));
    },
  );
  testWidgets('U2 refreshing shows bounded skeleton without resetting weekly', (
    t,
  ) async {
    final f = await mountDiscovery(t);
    final gate = Completer<PageResult<Novel>>();
    f.remote.gates[NovelFeedKind.recommended] = gate;
    final before = t.getRect(nd('nr-row-840011'));
    await t.tap(nd('nd-refresh'));
    await settleImageWidgets(t);
    expect(t.getRect(nd('nr-row-840011')), before);
    expect(nd('nd-loading'), findsOneWidget);
    expect(nd('nd-card-840001'), findsNothing);
    expect(nd('nr-row-840011'), findsOneWidget);
    expect(t.widget<IconButton>(nd('nd-refresh')).onPressed, isNull);
    expect(f.remote.queries(NovelFeedKind.ranking), hasLength(1));
    gate.complete(PageResult(items: [discoveryNovel(7)]));
    await settleImageWidgets(t);
    expect(nd('nd-card-840007'), findsOneWidget);
  });
  testWidgets('U2 refresh failure restores previous recommendation cards', (
    t,
  ) async {
    final f = await mountDiscovery(t);
    f.remote.failed.add(NovelFeedKind.recommended);
    await ndTap(t, 'nd-refresh');
    expect(nd('nd-card-840001'), findsOneWidget);
    expect(f.container.read(novelFeedProvider(rec)).refreshError, isNotNull);
  });
  testWidgets(
    'U2 more keeps existing query and retries same cursor without duplicates',
    (t) async {
      final f = await mountDiscovery(
        t,
        fixture: DiscoveryFixture(remote: DiscoveryRemote()..hasMore = true),
      );
      await ndTap(t, 'nd-recommend-heading-action');
      expect(f.remote.queries(NovelFeedKind.recommended), hasLength(1));
      expect(nd('search-novel-row-840001'), findsOneWidget);
      f.remote.failMore = true;
      await ndTap(t, 'nf-more');
      expect(f.container.read(novelFeedProvider(rec)).items, hasLength(5));
      expect(f.remote.calls.last.cursor, same(f.remote.cursor));
      f.remote.failMore = false;
      await ndTap(t, 'nf-more');
      expect(f.container.read(novelFeedProvider(rec)).items, hasLength(6));
      expect(f.remote.calls.last.cursor, same(f.remote.cursor));
    },
  );
  testWidgets(
    'U2 empty recommendation page with cursor waits for manual load',
    (t) async {
      final f = await mountDiscovery(
        t,
        location: '/novels/recommended',
        fixture: DiscoveryFixture(
          remote: DiscoveryRemote()
            ..recommended = []
            ..hasMore = true,
        ),
      );
      expect(f.remote.calls, hasLength(1));
      expect(nd('nf-more'), findsOneWidget);
      await t.pump(const Duration(seconds: 2));
      expect(f.remote.calls, hasLength(1));
      await ndTap(t, 'nf-more');
      expect(f.container.read(novelFeedProvider(rec)).items, hasLength(2));
    },
  );
  testWidgets(
    'U2 concurrent append shares request and repeated cursor stops pagination',
    (t) async {
      final f = await mountDiscovery(
        t,
        location: '/novels/recommended',
        fixture: DiscoveryFixture(remote: DiscoveryRemote()..hasMore = true),
      );
      final gate = Completer<PageResult<Novel>>();
      f.remote.moreGate = gate;
      final c = f.container.read(novelFeedProvider(rec).notifier);
      final a = c.loadMore(), b = c.loadMore();
      expect(identical(a, b), isTrue);
      gate.complete(
        PageResult(items: [discoveryNovel(6)], nextCursor: f.remote.cursor),
      );
      await a;
      await settleImageWidgets(t);
      expect(f.remote.calls, hasLength(2));
      expect(
        f.container.read(novelFeedProvider(rec)).cursorLoopDetected,
        isTrue,
      );
      expect(nd('nf-more'), findsNothing);
      await t.ensureVisible(nd('nf-restart'));
      expect(nd('nf-restart'), findsOneWidget);
    },
  );
  for (final kind in [NovelFeedKind.recommended, NovelFeedKind.search]) {
    testWidgets('U2 ${kind.name} timeout cancels and discards late response', (
      t,
    ) async {
      final r = DiscoveryRemote(), g = Completer<PageResult<Novel>>();
      r.gates[kind] = g;
      final f = await mountDiscovery(
        t,
        fixture: DiscoveryFixture(remote: r),
        location: kind == NovelFeedKind.search ? searchLocation : '/novels',
      );
      final call = r.calls.singleWhere((c) => c.query.kind == kind);
      await t.pump(const Duration(seconds: 21));
      await t.pump();
      expect(call.signal!.isCancelled, isTrue);
      expect(
        f.container.read(novelFeedProvider(call.query)).initialError,
        isNotNull,
      );
      g.complete(PageResult(items: [discoveryNovel(99)]));
      await settleImageWidgets(t);
      expect(find.text('合成小说 99'), findsNothing);
    });
  }
  testWidgets('U2 append timeout retains the existing recommendation cursor', (
    t,
  ) async {
    final f = await mountDiscovery(
      t,
      location: '/novels/recommended',
      fixture: DiscoveryFixture(remote: DiscoveryRemote()..hasMore = true),
    );
    final g = Completer<PageResult<Novel>>();
    f.remote.moreGate = g;
    final c = f.container.read(novelFeedProvider(rec).notifier);
    unawaited(c.loadMore());
    await t.pump(const Duration(seconds: 21));
    await t.pump();
    final state = f.container.read(novelFeedProvider(rec));
    expect(state.items, hasLength(5));
    expect(state.nextCursor, same(f.remote.cursor));
    expect(state.loadMoreError, isNotNull);
    expect(f.remote.calls.last.signal!.isCancelled, isTrue);
    g.complete(PageResult(items: [discoveryNovel(99)]));
    await settleImageWidgets(t);
    expect(f.container.read(novelFeedProvider(rec)).items, hasLength(5));
  });
  testWidgets('U2 search opens novel resource without an artwork query', (
    t,
  ) async {
    final f = await mountDiscovery(t, location: searchLocation);
    expect(f.remote.queries(NovelFeedKind.search).single.word, '银月');
    expect(f.artworks.calls, 0);
    expect(nd('search-novel-row-840021'), findsOneWidget);
  });
  testWidgets(
    'U2.6 sheet aligns controls to one inset and uses the bottom safe area',
    (t) async {
      await mountDiscovery(t, location: searchLocation);
      t.view.padding = t.view.viewPadding = const FakeViewPadding(
        top: 44,
        bottom: 34,
      );
      await settleImageWidgets(t);
      await ndTap(t, 'search-novel-filter');
      final sheet = t.getRect(nd('search-novel-target-sheet'));
      final first = t.getRect(nd('search-novel-target-partialMatchForTags'));
      final cancel = t.getRect(nd('nd-filter-cancel'));
      final apply = t.getRect(nd('nd-filter-apply'));
      expect(sheet, const Rect.fromLTWH(0, 450, 390, 394));
      expect(cancel.left, sheet.left + 16);
      expect(first.left, cancel.left);
      expect(first.height, greaterThanOrEqualTo(48));
      expect(apply.right, sheet.right - 16);
      expect(apply.bottom, sheet.bottom - 34);
      expect(nd('nd-filter-apply').hitTestable(), findsOneWidget);
      await ndTap(t, 'nd-filter-close');
    },
  );

  testWidgets('U2 filter draft applies match and order together once', (
    t,
  ) async {
    final f = await mountDiscovery(t, location: searchLocation);
    await ndTap(t, 'search-novel-filter');
    await ndTap(t, 'search-novel-target-exactMatchForTags');
    await ndTap(t, 'nd-filter-oldest-true');
    expect(f.remote.queries(NovelFeedKind.search), hasLength(1));
    await ndTap(t, 'nd-filter-apply');
    final q = f.remote.queries(NovelFeedKind.search).last;
    expect(q.word, '银月');
    expect(q.target, NovelSearchTarget.exactMatchForTags);
    expect(q.oldestFirst, isTrue);
    expect(f.remote.queries(NovelFeedKind.search), hasLength(2));
  });
  testWidgets('U2 filter cancellation and reset draft do not issue a query', (
    t,
  ) async {
    final f = await mountDiscovery(t, location: searchLocation);
    await ndTap(t, 'search-novel-filter');
    await ndTap(t, 'search-novel-target-text');
    await ndTap(t, 'nd-filter-oldest-true');
    await ndTap(t, 'nd-filter-reset');
    await ndTap(t, 'nd-filter-cancel');
    expect(f.remote.queries(NovelFeedKind.search), hasLength(1));
    await ndTap(t, 'search-novel-filter');
    await ndTap(t, 'nd-filter-close');
    expect(f.remote.queries(NovelFeedKind.search), hasLength(1));
  });
  testWidgets(
    'U2 applying reset returns to partial match and newest for same word',
    (t) async {
      final f = await mountDiscovery(t, location: searchLocation);
      await ndTap(t, 'search-novel-filter');
      await ndTap(t, 'search-novel-target-keyword');
      await ndTap(t, 'nd-filter-oldest-true');
      await ndTap(t, 'nd-filter-apply');
      await ndTap(t, 'search-novel-filter');
      await ndTap(t, 'nd-filter-reset');
      expect(f.remote.queries(NovelFeedKind.search), hasLength(2));
      await ndTap(t, 'nd-filter-apply');
      final q = f.remote.queries(NovelFeedKind.search).last;
      expect(q.word, '银月');
      expect(q.target, NovelSearchTarget.partialMatchForTags);
      expect(q.oldestFirst, isFalse);
    },
  );
  testWidgets('U2 applying filter commits pending text with one new query', (
    t,
  ) async {
    final f = await mountDiscovery(t, location: searchLocation);
    await t.enterText(nd('search-input'), '新月');
    await t.tap(nd('search-novel-filter'));
    await settleImageWidgets(t);
    await ndTap(t, 'search-novel-target-text');
    await ndTap(t, 'nd-filter-apply');
    final q = f.remote.queries(NovelFeedKind.search).last;
    expect(q.word, '新月');
    expect(q.target, NovelSearchTarget.text);
    expect(f.remote.queries(NovelFeedKind.search), hasLength(2));
  });
  testWidgets('U2 empty result keeps word offers filter and explicit clear', (
    t,
  ) async {
    final f = await mountDiscovery(
      t,
      location: searchLocation,
      fixture: DiscoveryFixture(remote: DiscoveryRemote()..results = []),
    );
    expect(find.text('没有找到相关小说'), findsOneWidget);
    expect(find.text('尝试减少关键词，或调整匹配方式与排序。'), findsOneWidget);
    expect(t.widget<TextField>(nd('search-input')).controller!.text, '银月');
    expect(find.text('试试这些标签'), findsNothing);
    await ndTap(t, 'nd-empty-filter');
    await ndTap(t, 'nd-filter-cancel');
    expect(f.remote.queries(NovelFeedKind.search), hasLength(1));
    await ndTap(t, 'nd-empty-clear');
    expect(t.widget<TextField>(nd('search-input')).controller!.text, '');
    expect(nd('search-empty'), findsNothing);
  });
  for (final kind in ['account', 'user', 'repository']) {
    testWidgets('U2 $kind change closes obsolete filter draft', (t) async {
      final f = await mountDiscovery(t, location: searchLocation);
      await ndTap(t, 'search-novel-filter');
      await ndTap(t, 'nd-filter-oldest-true');
      f.change(kind);
      await settleImageWidgets(t);
      expect(nd('search-novel-target-sheet'), findsNothing);
      expect(
        f.remote.queries(NovelFeedKind.search).every((q) => !q.oldestFirst),
        isTrue,
      );
      if (kind != 'repository') {
        expect(t.widget<TextField>(nd('search-input')).controller!.text, '');
      }
    });
    testWidgets('U2 $kind change cancels old recommendation and ignores it', (
      t,
    ) async {
      final r = DiscoveryRemote(), g = Completer<PageResult<Novel>>();
      r.gates[NovelFeedKind.recommended] = g;
      final f = await mountDiscovery(t, fixture: DiscoveryFixture(remote: r));
      final first = r.calls.firstWhere(
        (c) => c.query.kind == NovelFeedKind.recommended,
      );
      r.gates.clear();
      f.change(kind);
      await settleImageWidgets(t);
      expect(first.signal!.isCancelled, isTrue);
      g.complete(PageResult(items: [discoveryNovel(99)]));
      await settleImageWidgets(t);
      expect(find.text('合成小说 99'), findsNothing);
      expect(nd('nd-card-840001'), findsOneWidget);
    });
  }
  testWidgets(
    'U2 hidden content never loads images or exposes titles and tags',
    (t) async {
      final r = DiscoveryRemote()
        ..recommended = [discoveryNovel(1, visible: false)]
        ..weekly = [];
      final f = await mountDiscovery(t, fixture: DiscoveryFixture(remote: r));
      expect(nd('nd-recommend-empty'), findsOneWidget);
      expect(find.text('合成小说 1'), findsNothing);
      expect(find.text('奇幻'), findsNothing);
      expect(f.images.loaded, isEmpty);
    },
  );
  testWidgets('U2 dynamic local gate removes cards without leaking metadata', (
    t,
  ) async {
    final f = await mountDiscovery(t);
    await f.container
        .read(contentControlsProvider.notifier)
        .addRule(HiddenContentRule(kind: HiddenContentKind.tag, value: '奇幻'));
    await settleImageWidgets(t);
    expect(find.textContaining('合成小说'), findsNothing);
    expect(nd('nd-recommend-empty'), findsOneWidget);
  });
  testWidgets('U2 card opens detail and tag opens exact novel results only', (
    t,
  ) async {
    final f = await mountDiscovery(t);
    await ndTap(t, 'nd-open-840001');
    expect(find.text('novel:840001'), findsOneWidget);
    f.router.pop();
    await settleImageWidgets(t);
    await ndTap(t, 'nd-tag-840001');
    final q = f.remote.queries(NovelFeedKind.search).single;
    expect(q.word, '奇幻');
    expect(q.target, NovelSearchTarget.exactMatchForTags);
    expect(f.artworks.calls, 0);
    expect(find.text('小说作品'), findsOneWidget);
  });
  testWidgets('U2 direct novel tag route avoids an unrelated artwork request', (
    t,
  ) async {
    final f = await mountDiscovery(t, location: '/tags?name=奇幻&type=novel');
    expect(f.artworks.calls, 0);
    expect(
      f.remote.queries(NovelFeedKind.search).single.target,
      NovelSearchTarget.exactMatchForTags,
    );
    await ndTap(t, 'tag-kind-artworks');
    expect(f.artworks.calls, 1);
  });
  for (final (key, text) in [
    ('nd-bookmarks', 'synthetic bookmarks'),
    ('nd-shelf', 'synthetic shelf'),
  ]) {
    testWidgets('U2 $key keeps its existing destination', (t) async {
      await mountDiscovery(t);
      await ndTap(t, key);
      expect(find.text(text), findsOneWidget);
    });
  }
  testWidgets(
    'U2 weekly link opens weekly ranking and search opens novel tab',
    (t) async {
      final f = await mountDiscovery(t);
      await ndTap(t, 'nd-week-heading-action');
      expect(
        f.remote
            .queries(NovelFeedKind.ranking)
            .every((q) => q.ranking == NovelRanking.week),
        isTrue,
      );
      f.router.pop();
      await settleImageWidgets(t);
      await ndTap(t, 'novel-search');
      await t.enterText(nd('search-input'), '银月');
      await t.testTextInput.receiveAction(TextInputAction.search);
      await settleImageWidgets(t);
      expect(f.remote.queries(NovelFeedKind.search).last.word, '银月');
      expect(f.artworks.calls, 0);
    },
  );
  testWidgets('U2 unknown metadata does not invent chapters tags or counts', (
    t,
  ) async {
    await mountDiscovery(
      t,
      fixture: DiscoveryFixture(
        remote: DiscoveryRemote()
          ..recommended = [discoveryNovel(1, metadata: false)]
          ..weekly = [discoveryNovel(11, metadata: false)],
      ),
    );
    expect(find.textContaining('章'), findsNothing);
    expect(find.text('0'), findsNothing);
    expect(nd('nd-tag-840001'), findsNothing);
  });
  testWidgets('U2 large dark home and filters keep controls reachable', (
    t,
  ) async {
    final f = await mountDiscovery(t, large: true, dark: true);
    expect(t.takeException(), isNull);
    await ndTap(t, 'nd-recommend-heading-action');
    expect(t.takeException(), isNull);
    f.router.go(searchLocation);
    await settleImageWidgets(t);
    await ndTap(t, 'search-novel-filter');
    await ndTap(t, 'search-novel-target-keyword');
    await ndTap(t, 'nd-filter-oldest-true');
    await ndTap(t, 'nd-filter-apply');
    expect(t.takeException(), isNull);
    expect(
      f.remote.queries(NovelFeedKind.search).last.target,
      NovelSearchTarget.keyword,
    );
  });
  testWidgets('U2 disposal cancels outstanding read', (t) async {
    final r = DiscoveryRemote(), g = Completer<PageResult<Novel>>();
    r.gates[NovelFeedKind.search] = g;
    final f = await mountDiscovery(
      t,
      location: searchLocation,
      fixture: DiscoveryFixture(remote: r),
    );
    final signal = r.calls.single.signal!;
    await f.dispose(t);
    expect(signal.isCancelled, isTrue);
  });
}

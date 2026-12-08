import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/core/errors/app_failure.dart';
import 'package:pixivo/features/artworks/domain/artwork_detail.dart';
import 'package:pixivo/features/content_control/application/content_control_providers.dart';
import 'package:pixivo/features/content_control/domain/content_controls.dart';
import 'package:pixivo/features/manga/application/manga_providers.dart';
import 'package:pixivo/features/manga/domain/manga_repository.dart';

import '../../support/manga_series_fakes.dart';
import '../../support/image_loading.dart';

void main() {
  testWidgets('T2 retry preserves explicit first-page reading intent', (
    t,
  ) async {
    final f = SeriesFixture(
      artworks: SeriesArtworkRemote()..failure = AppFailureKind.network,
    )..reading(remember: false);
    await f.mount(t);
    addTearDown(() => f.dispose(t));
    await seriesTap(t, 'series-read');
    expect(seriesKey('series-chapter-retry'), findsOneWidget);
    f.artworks.failure = null;
    await seriesTap(t, 'series-chapter-retry');
    expect(find.text('read:860001:page=0'), findsOneWidget);
    expect(f.local.library.entries.single.pageIndex, 11);
    expect(f.local.writes, isEmpty);
  });

  Future<void> watch(WidgetTester t) => seriesTap(t, 'manga-watch-$seriesId');
  Future<void> menuRefresh(WidgetTester t) async {
    await seriesTap(t, 'series-more');
    await seriesTap(t, 'series-menu-refresh');
  }

  testWidgets('T2 tabs retain series and synopsis uses actual caption', (
    t,
  ) async {
    final f = await mountSeries(t);
    expect(find.text('月光手札'), findsOneWidget);
    final count = f.remote.reads;
    await seriesTap(t, 'series-tab-1');
    expect(find.text(seriesCaption), findsOneWidget);
    expect(find.text('连载中'), findsNothing);
    expect(f.local.writes, isEmpty);
    await seriesTap(t, 'series-synopsis-author');
    expect(find.text('artist:860100'), findsOneWidget);
    expect(f.remote.reads, count);
  });
  testWidgets('T2 directory reverses loaded rows and loads remaining cursor', (
    t,
  ) async {
    final f = await mountSeries(t);
    await seriesTap(t, 'series-directory');
    expect(seriesKey('series-hero'), findsNothing);
    await seriesTap(t, 'series-sort');
    expect(
      t.getTopLeft(seriesKey('manga-chapter-860003')).dy,
      lessThan(t.getTopLeft(seriesKey('manga-chapter-860006')).dy),
    );
    await f.container.read(mangaSeriesProvider(seriesId).notifier).loadMore();
    await settleImageWidgets(t);
    expect(f.container.read(mangaSeriesProvider(seriesId)).chapters.length, 6);
    expect(find.text('排序仅作用于已加载章节'), findsOneWidget);
    await t.tap(find.byTooltip('返回'));
    await settleImageWidgets(t);
    expect(seriesKey('series-hero'), findsOneWidget);
  });
  testWidgets('T2 append failure retains rows and retries original cursor', (
    t,
  ) async {
    final f = await mountSeries(t);
    await seriesTap(t, 'series-directory');
    f.remote.failMore = true;
    await f.container.read(mangaSeriesProvider(seriesId).notifier).loadMore();
    await settleImageWidgets(t);
    expect(seriesKey('manga-chapter-860006'), findsOneWidget);
    expect(
      f.container.read(mangaSeriesProvider(seriesId)).failureFromAppend,
      true,
    );
    f.remote.failMore = false;
    await seriesTap(t, 'series-retry');
    expect(f.remote.cursors.last, isA<SeriesCursor>());
    expect(f.container.read(mangaSeriesProvider(seriesId)).chapters.length, 6);
  });
  testWidgets(
    'T2 failed refresh retries first page despite an existing next cursor',
    (t) async {
      final f = await mountSeries(t);
      await seriesTap(t, 'series-directory');
      f.remote.failRead = true;
      await f.container.read(mangaSeriesProvider(seriesId).notifier).refresh();
      await settleImageWidgets(t);
      expect(
        f.container.read(mangaSeriesProvider(seriesId)).failureFromAppend,
        false,
      );
      f.remote.failRead = false;
      await seriesTap(t, 'series-retry');
      expect(f.remote.cursors.last, isNull);
      expect(
        f.container.read(mangaSeriesProvider(seriesId)).chapters.length,
        4,
      );
    },
  );
  testWidgets('T2 cursor loop stops further load-more requests', (t) async {
    final f = await mountSeries(t, remote: SeriesRemote()..loop = true);
    await seriesTap(t, 'series-directory');
    await f.container.read(mangaSeriesProvider(seriesId).notifier).loadMore();
    await settleImageWidgets(t);
    final reads = f.remote.reads;
    await f.container.read(mangaSeriesProvider(seriesId).notifier).loadMore();
    expect(f.remote.reads, reads);
    expect(f.container.read(mangaSeriesProvider(seriesId)).cursorLoop, true);
  });
  testWidgets('T2 update list sorts only dated loaded chapters', (t) async {
    final remote = SeriesRemote();
    remote.chapters[0] = MangaChapter(
      id: '860006',
      title: '缺日期',
      artwork: seriesArtwork(6, date: false, title: '缺日期'),
    );
    final f = await mountSeries(t, remote: remote);
    await seriesTap(t, 'series-tab-2');
    expect(find.text('缺日期'), findsNothing);
    expect(seriesKey('manga-chapter-860005'), findsOneWidget);
    expect(find.text('已加载章节的发布时间'), findsOneWidget);
    expect(f.local.writes, isEmpty);
  });
  testWidgets('T2 missing series counts and dates stay unknown', (t) async {
    final remote = SeriesRemote()
      ..count = null
      ..caption = ''
      ..firstId = null;
    remote.chapters = [
      for (var i = 6; i >= 3; i--)
        MangaChapter(
          id: '86000$i',
          title: '未知日期$i',
          artwork: seriesArtwork(i, date: false),
        ),
    ];
    await mountSeries(t, remote: remote);
    expect(find.text('连载中'), findsNothing);
    expect(find.text('—'), findsNWidgets(3));
    expect(t.widget<FilledButton>(seriesKey('series-read')).onPressed, isNull);
    await seriesTap(t, 'series-tab-2');
    expect(find.text('已加载章节暂无发布时间'), findsOneWidget);
    await seriesTap(t, 'series-tab-1');
    expect(find.text('暂无系列简介'), findsOneWidget);
  });
  testWidgets('T2 read preflight preserves current record without writing', (
    t,
  ) async {
    final f = SeriesFixture()..reading();
    await f.mount(t);
    addTearDown(() => f.dispose(t));
    await seriesTap(t, 'series-read');
    expect(find.text('read:860006:page=resume'), findsOneWidget);
    expect(f.artworks.requested, ['860006']);
    expect(f.local.writes, isEmpty);
    expect(f.local.library.entries.single.pageIndex, 11);
  });
  testWidgets(
    'T2 absent reading record starts actual first chapter at page zero',
    (t) async {
      final f = await mountSeries(t);
      await seriesTap(t, 'series-read');
      expect(find.text('read:860001:page=0'), findsOneWidget);
      expect(f.local.writes, isEmpty);
    },
  );
  testWidgets(
    'T2 disabled remember position starts first but preserves stored progress',
    (t) async {
      final f = SeriesFixture()..reading(remember: false);
      await f.mount(t);
      addTearDown(() => f.dispose(t));
      await seriesTap(t, 'series-read');
      expect(find.text('read:860001:page=0'), findsOneWidget);
      expect(f.local.library.entries.single.pageIndex, 11);
    },
  );
  testWidgets('T2 read count includes completed local chapters only', (
    t,
  ) async {
    final f = SeriesFixture()..reading(completed: true);
    await f.mount(t);
    addTearDown(() => f.dispose(t));
    expect(find.text('1'), findsOneWidget);
    expect(find.text('已读'), findsOneWidget);
  });
  testWidgets(
    'T2 unavailable chapter keeps its slot and returns to directory',
    (t) async {
      final remote = SeriesRemote();
      remote.chapters[1] = const MangaChapter(id: '860005', title: '不可见原题');
      final f = await mountSeries(t, remote: remote);
      expect(find.text('不可见原题'), findsNothing);
      await seriesTap(t, 'manga-chapter-860005');
      expect(find.text('这一话暂时无法打开'), findsOneWidget);
      expect(seriesKey('series-chapter-retry'), findsNothing);
      expect(f.artworks.requested, isEmpty);
      await seriesTap(t, 'series-return-directory');
      expect(seriesKey('manga-chapter-860005'), findsOneWidget);
    },
  );
  testWidgets('T2 transient chapter preflight failure permits explicit retry', (
    t,
  ) async {
    final artworks = SeriesArtworkRemote()..failure = AppFailureKind.network;
    final f = await mountSeries(t, artworks: artworks);
    await seriesTap(t, 'manga-chapter-860006');
    expect(find.text('这一话暂时无法打开'), findsOneWidget);
    artworks.failure = null;
    await seriesTap(t, 'series-chapter-retry');
    expect(find.text('read:860006:page=resume'), findsOneWidget);
    expect(f.local.writes, isEmpty);
  });
  for (final kind in [
    AppFailureKind.permissionDenied,
    AppFailureKind.notFound,
  ]) {
    testWidgets('T2 chapter ${kind.name} does not offer retry', (t) async {
      await mountSeries(t, artworks: SeriesArtworkRemote()..failure = kind);
      await seriesTap(t, 'manga-chapter-860006');
      expect(seriesKey('series-chapter-retry'), findsNothing);
      expect(seriesKey('series-return-directory'), findsOneWidget);
    });
  }
  testWidgets(
    'T2 preflight timeout keeps navigation local and ignores late result',
    (t) async {
      final artworks = SeriesArtworkRemote()..gate = Completer<ArtworkDetail>();
      final f = await mountSeries(t, artworks: artworks);
      await t.tap(seriesKey('manga-chapter-860006'));
      await t.pump();
      await t.pump(const Duration(seconds: 21));
      await settleImageWidgets(t);
      expect(seriesKey('series-return-directory'), findsOneWidget);
      artworks.gate!.complete(ArtworkDetail(artwork: seriesArtwork(6)));
      await settleImageWidgets(t);
      expect(
        f.router.routerDelegate.currentConfiguration.last.matchedLocation,
        '/manga/series/860200',
      );
    },
  );
  testWidgets('T2 local content rule prevents cover and chapter navigation', (
    t,
  ) async {
    final f = await mountSeries(t);
    await f.container
        .read(contentControlsProvider.notifier)
        .addRule(
          HiddenContentRule(kind: HiddenContentKind.artwork, value: '860006'),
        );
    await settleImageWidgets(t);
    expect(find.text('第 6 话 · 合成章节'), findsNothing);
    await seriesTap(t, 'manga-chapter-860006');
    expect(f.artworks.requested, isEmpty);
    expect(seriesKey('series-return-directory'), findsOneWidget);
  });
  testWidgets(
    'T2 content gate changed during preflight blocks late navigation',
    (t) async {
      final artworks = SeriesArtworkRemote()..gate = Completer<ArtworkDetail>();
      final f = await mountSeries(t, artworks: artworks);
      await t.tap(seriesKey('manga-chapter-860006'));
      await t.pump();
      await f.container
          .read(contentControlsProvider.notifier)
          .addRule(
            HiddenContentRule(kind: HiddenContentKind.artwork, value: '860006'),
          );
      artworks.gate!.complete(ArtworkDetail(artwork: seriesArtwork(6)));
      await settleImageWidgets(t);
      expect(find.text('read:860006:page=resume'), findsNothing);
      expect(f.local.writes, isEmpty);
    },
  );
  for (final kind in ['account', 'user', 'repository', 'artworks', 'local']) {
    testWidgets('T2 $kind replacement discards pending chapter navigation', (
      t,
    ) async {
      final artworks = SeriesArtworkRemote()..gate = Completer<ArtworkDetail>();
      final f = await mountSeries(t, artworks: artworks);
      await t.tap(seriesKey('manga-chapter-860006'));
      await t.pump();
      f.change(kind);
      await t.pump();
      artworks.gate!.complete(ArtworkDetail(artwork: seriesArtwork(6)));
      await settleImageWidgets(t);
      expect(find.text('read:860006:page=resume'), findsNothing);
      expect(f.local.writes, isEmpty);
    });
  }
  testWidgets(
    'T2 follow success refreshes shared shelf without touching progress',
    (t) async {
      final f = await mountSeries(t);
      final sub = f.container.listen(mangaWatchlistProvider, (_, _) {});
      addTearDown(sub.close);
      await settleImageWidgets(t);
      await watch(t);
      expect(f.remote.writes, 1);
      expect(find.text('已追更'), findsOneWidget);
      expect(
        f.container.read(mangaWatchlistProvider).items.single.id,
        seriesId,
      );
      expect(f.local.writes, isEmpty);
      expect(find.text('已加入追更书架，可从“我的”继续阅读。'), findsOneWidget);
    },
  );
  testWidgets(
    'T2 cancel confirmation preserves following and reading position',
    (t) async {
      final f = SeriesFixture(remote: SeriesRemote()..watching = true)
        ..reading();
      await f.mount(t);
      addTearDown(() => f.dispose(t));
      await watch(t);
      await seriesTap(t, 'series-cancel');
      expect(f.remote.writes, 0);
      expect(f.remote.watching, true);
      expect(f.local.library.entries.single.pageIndex, 11);
    },
  );
  testWidgets('T2 confirmed unfollow removes shelf relation only', (t) async {
    final f = SeriesFixture(remote: SeriesRemote()..watching = true)..reading();
    await f.mount(t);
    addTearDown(() => f.dispose(t));
    await watch(t);
    await seriesTap(t, 'series-confirm');
    expect(f.remote.watching, false);
    expect(f.remote.writes, 1);
    expect(f.local.library.entries.single.pageIndex, 11);
    expect(f.local.writes, isEmpty);
  });
  for (final kind in ['account', 'user', 'repository']) {
    testWidgets('T2 $kind replacement closes old unfollow confirmation', (
      t,
    ) async {
      final remote = SeriesRemote()..watching = true;
      final f = await mountSeries(t, remote: remote);
      await watch(t);
      f.change(kind);
      await settleImageWidgets(t);
      expect(seriesKey('series-confirm-dialog'), findsNothing);
      expect(remote.writes, 0);
    });
  }
  testWidgets('T2 artist gate closes confirmation without a write', (t) async {
    final f = await mountSeries(t, remote: SeriesRemote()..watching = true);
    await watch(t);
    await f.container
        .read(contentControlsProvider.notifier)
        .addRule(
          HiddenContentRule(kind: HiddenContentKind.artist, value: '860100'),
        );
    await settleImageWidgets(t);
    expect(seriesKey('series-confirm-dialog'), findsNothing);
    expect(find.text('月光手札'), findsNothing);
    expect(f.remote.writes, 0);
  });
  testWidgets('T2 unknown watch result only verifies without another POST', (
    t,
  ) async {
    final remote = SeriesRemote()..failVerification = true;
    await mountSeries(t, remote: remote);
    await watch(t);
    expect(remote.writes, 1);
    expect(seriesKey('series-watch-feedback'), findsOneWidget);
    await watch(t);
    expect(remote.writes, 1);
    remote.failVerification = false;
    await watch(t);
    expect(remote.writes, 1);
    expect(find.text('已追更'), findsOneWidget);
    expect(find.text('已加入追更书架，可从“我的”继续阅读。'), findsNothing);
  });
  testWidgets(
    'T2 failed follow allows explicit retry and only confirmed success feedback',
    (t) async {
      final remote = SeriesRemote()..failWrite = true;
      await mountSeries(t, remote: remote);
      await watch(t);
      expect(remote.watching, false);
      expect(seriesKey('series-watch-feedback'), findsOneWidget);
      expect(find.text('已加入追更书架，可从“我的”继续阅读。'), findsNothing);
      remote.failWrite = false;
      await watch(t);
      expect(remote.writes, 2);
      expect(remote.watching, true);
    },
  );
  testWidgets(
    'T2 guest cancel and login retain exact series return path without writes',
    (t) async {
      final f = await mountSeries(t, user: null);
      await watch(t);
      await seriesTap(t, 'series-cancel');
      expect(seriesKey('series-hero'), findsOneWidget);
      await watch(t);
      await seriesTap(t, 'series-confirm');
      expect(find.text('login:/manga/series/860200'), findsOneWidget);
      expect(f.remote.writes, 0);
    },
  );
  testWidgets('T2 refresh reconciles externally changed watching state', (
    t,
  ) async {
    final f = await mountSeries(t);
    f.remote.watching = true;
    await menuRefresh(t);
    expect(find.text('已追更'), findsOneWidget);
    expect(f.remote.writes, 0);
  });
  testWidgets(
    'T2 revoked series permission clears retained metadata and chapters',
    (t) async {
      final f = await mountSeries(t);
      f.remote.initialFailure = AppFailureKind.permissionDenied;
      await menuRefresh(t);
      expect(find.text('月光手札'), findsNothing);
      expect(seriesKey('series-hero'), findsNothing);
      expect(seriesKey('manga-chapter-860006'), findsNothing);
    },
  );
  testWidgets('T2 local reading restore failure prevents accidental restart', (
    t,
  ) async {
    final local = SeriesLocal()..failRead = true;
    await mountSeries(t, local: local);
    expect(t.widget<FilledButton>(seriesKey('series-read')).onPressed, isNull);
    local.failRead = false;
    await seriesTap(t, 'series-reading-retry');
    expect(
      t.widget<FilledButton>(seriesKey('series-read')).onPressed,
      isNotNull,
    );
  });
  testWidgets(
    'T2 unconfigured series sharing reports unavailable without external call',
    (t) async {
      final f = await mountSeries(t);
      await seriesTap(t, 'series-share');
      expect(find.text('暂时无法分享此系列'), findsOneWidget);
      expect(f.artworks.requested, isEmpty);
      expect(f.remote.writes, 0);
    },
  );
  testWidgets(
    'T2 large text keeps directory and confirmation actions reachable',
    (t) async {
      final f = await mountSeries(
        t,
        remote: SeriesRemote()..watching = true,
        size: const Size(320, 640),
        scale: 2,
      );
      expect(t.takeException(), isNull);
      await watch(t);
      expect(t.takeException(), isNull);
      expect(seriesKey('series-confirm').hitTestable(), findsOneWidget);
      expect(seriesKey('series-cancel').hitTestable(), findsOneWidget);
      await seriesTap(t, 'series-cancel');
      await seriesTap(t, 'series-directory');
      expect(seriesKey('series-sort'), findsOneWidget);
      await t.tap(find.byTooltip('返回'));
      await settleImageWidgets(t);
      await watch(t);
      await t.tap(seriesKey('series-confirm'));
      await settleImageWidgets(t);
      expect(f.remote.watching, false);
      expect(f.remote.writes, 1);
      expect(t.takeException(), isNull);
    },
  );
}

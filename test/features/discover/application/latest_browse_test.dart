import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:pixivo/core/errors/app_failure.dart';
import 'package:pixivo/core/network/cancellation_signal.dart';
import 'package:pixivo/core/pagination/page_cursor.dart';
import 'package:pixivo/core/pagination/page_list_state.dart';
import 'package:pixivo/core/pagination/page_result.dart';
import 'package:pixivo/features/artworks/application/artwork_feed_controller.dart';
import 'package:pixivo/features/artworks/domain/artist.dart';
import 'package:pixivo/features/artworks/domain/artwork.dart';
import 'package:pixivo/features/artworks/domain/feed_query.dart';
import 'package:pixivo/features/artworks/domain/image_variants.dart';
import 'package:pixivo/features/discover/application/latest_browse_provider.dart';
import 'package:pixivo/features/discover/domain/latest_filters.dart';
import 'package:pixivo/features/content_control/domain/content_controls.dart';

import '../../../support/latest_spotlights_fakes.dart';

Artwork work(
  String id, {
  DateTime? date,
  int? ai,
  int? pages,
  int? rating,
  ArtworkKind kind = ArtworkKind.illustration,
}) => Artwork(
  id: id,
  title: '合成 $id',
  artist: const Artist(id: 'synthetic', name: '合成作者'),
  images: const ImageVariants(),
  kind: kind,
  createdAt: date,
  aiType: ai,
  pageCount: pages,
  ageRestriction: rating,
);

void main() {
  test(
    'time filters include exact cutoff and exclude future or unknown dates',
    () {
      for (final entry in {
        LatestPeriod.day: 1,
        LatestPeriod.threeDays: 3,
        LatestPeriod.week: 7,
      }.entries) {
        final filter = LatestFilters(period: entry.key),
            cutoff = latestSyntheticNow.subtract(Duration(days: entry.value));
        expect(
          filter.includes(work('cutoff', date: cutoff), latestSyntheticNow),
          isTrue,
        );
        expect(
          filter.includes(
            work(
              'older',
              date: cutoff.subtract(const Duration(microseconds: 1)),
            ),
            latestSyntheticNow,
          ),
          isFalse,
        );
        expect(
          filter.includes(
            work(
              'future',
              date: latestSyntheticNow.add(const Duration(seconds: 1)),
            ),
            latestSyntheticNow,
          ),
          isFalse,
        );
        expect(filter.includes(work('unknown'), latestSyntheticNow), isFalse);
      }
      expect(
        const LatestFilters().includes(work('unknown'), latestSyntheticNow),
        isTrue,
      );
    },
  );

  test('AI and multipage filters require evidence, while restricted is hidden by default', () {
    for (final ai in <int?>[null, 0, 1, 2, 3]) {
      expect(
        const LatestFilters(ai: LatestAi.nonAi)
            .includes(work('a', ai: ai), latestSyntheticNow),
        ai == 1,
      );
      expect(
        const LatestFilters(ai: LatestAi.generated)
            .includes(work('a', ai: ai), latestSyntheticNow),
        ai == 2,
      );
    }
    for (final pages in <int?>[null, 1, 2, 8]) {
      expect(
        const LatestFilters(multiplePagesOnly: true)
            .includes(work('a', pages: pages), latestSyntheticNow),
        (pages ?? 0) > 1,
      );
    }
    expect(
      const LatestFilters().includes(work('r', rating: 1), latestSyntheticNow),
      isFalse,
    );
    expect(
      const LatestFilters(showRestricted: true)
          .includes(work('r', rating: 1), latestSyntheticNow),
      isTrue,
    );
    expect(
      const LatestFilters(kind: LatestKind.ugoira)
          .includes(work('a', kind: ArtworkKind.ugoira), latestSyntheticNow),
      isTrue,
    );
    expect(
      const LatestFilters(kind: LatestKind.illustration)
          .includes(work('a', kind: ArtworkKind.ugoira), latestSyntheticNow),
      isFalse,
    );
  });

  test('all merges loaded sources, deduplicates IDs and stably sorts known timestamps', () {
    final now = latestSyntheticNow;
    final view = LatestBrowseState(const LatestFilters(), {
      ArtworkContentType.illustration: PageListState(
        items: [
          work('unknown'),
          work('tieA', date: now),
          work('older', date: now.subtract(const Duration(hours: 1))),
        ],
      ),
      ArtworkContentType.manga: PageListState(
        items: [
          work('tieB', date: now),
          work('tieA', date: now),
          work('unknown2'),
        ],
      ),
    }, now);
    expect(view.items.map((a) => a.id), [
      'tieA',
      'tieB',
      'older',
      'unknown',
      'unknown2',
    ]);
    expect(() => view.items.clear(), throwsUnsupportedError);
    expect(() => view.sources.clear(), throwsUnsupportedError);
  });

  test('snapshot, manual continuation, cursor loop and failures gate automatic paging', () {
    PageListState<Artwork> source({
      bool manual = false,
      bool loop = false,
      DateTime? snapshot,
      AppFailure? failure,
    }) => PageListState(
      items: [work('a')],
      hasLoaded: true,
      nextCursor: const TestCursor(),
      requiresManualLoad: manual,
      cursorLoopDetected: loop,
      snapshotSavedAt: snapshot,
      loadMoreError: failure,
    );
    LatestBrowseState view(PageListState<Artwork> value) => LatestBrowseState(
      const LatestFilters(kind: LatestKind.illustration),
      {ArtworkContentType.illustration: value},
      latestSyntheticNow,
    );
    expect(view(source()).canAutoLoadMore, isTrue);
    expect(view(source(manual: true)).canAutoLoadMore, isFalse);
    expect(view(source(manual: true)).canLoadMore, isTrue);
    expect(view(source(loop: true)).canLoadMore, isFalse);
    expect(view(source(snapshot: latestSyntheticNow)).canLoadMore, isFalse);
    expect(
      view(source(failure: const AppFailure(AppFailureKind.network)))
          .canAutoLoadMore,
      isFalse,
    );
  });

  Future<void> flush(LatestSpotlightsFixture f) async {
    for (var i = 0; i < 5; i++) {
      await Future<void>.delayed(Duration.zero);
      await f.container.pump();
    }
  }

  LatestSpotlightsFixture setup({int pageSize = 2}) {
    final f = LatestSpotlightsFixture(pageSize: pageSize);
    addTearDown(f.dispose);
    final sub = f.container.listen(latestBrowseProvider, (_, _) {});
    addTearDown(sub.close);
    return f;
  }

  test('tabs and local filters preserve both original source states without refetch', () async {
    final f = setup();
    await flush(f);
    final queries = [
      for (final type in ArtworkContentType.values)
        FeedQuery.latest(contentType: type),
    ];
    final before = [
      for (final query in queries) f.container.read(artworkFeedProvider(query)),
    ];
    final count = f.artworks.calls.length;
    final filters = f.container.read(latestFiltersProvider.notifier);
    for (final kind in LatestKind.values) {
      filters.apply(
        LatestFilters(
          kind: kind,
          ai: LatestAi.nonAi,
          period: LatestPeriod.week,
          multiplePagesOnly: true,
        ),
      );
      await flush(f);
      expect(f.artworks.calls.length, count);
      for (var i = 0; i < queries.length; i++) {
        expect(
          f.container.read(artworkFeedProvider(queries[i])),
          same(before[i]),
        );
      }
    }
  });

  test(
    'one failed source retains other data and retry targets only failed source',
    () async {
      final f = setup()..artworks.failInitial.add(ArtworkContentType.manga);
      await flush(f);
      expect(f.container.read(latestBrowseProvider).items, isNotEmpty);
      expect(f.container.read(latestBrowseProvider).hasProblem, isTrue);
      final before = f.artworks.calls.length;
      f.artworks.failInitial.clear();
      await f.container
          .read(latestBrowseActionsProvider)
          .retry(ArtworkContentType.manga);
      await flush(f);
      expect(f.artworks.calls.length, before + 1);
      expect(
        f.artworks.calls.last.$1,
        const FeedQuery.latest(contentType: ArtworkContentType.manga),
      );
      expect(
        f.container
            .read(latestBrowseProvider)
            .items
            .any((a) => a.kind == ArtworkKind.manga),
        isTrue,
      );
      expect(f.container.read(latestBrowseProvider).hasProblem, isFalse);
    },
  );

  test('pagination uses selected source cursor, retries append and retains inactive source', () async {
    final f = setup();
    await flush(f);
    const illustration = FeedQuery.latest(),
        manga = FeedQuery.latest(contentType: ArtworkContentType.manga);
    final original = f.container.read(artworkFeedProvider(illustration));
    final other = f.container.read(artworkFeedProvider(manga));
    f.container
        .read(latestFiltersProvider.notifier)
        .apply(const LatestFilters(kind: LatestKind.illustration));
    f.artworks.failMore.add(ArtworkContentType.illustration);
    await f.container.read(latestBrowseActionsProvider).loadMore();
    await flush(f);
    expect(f.artworks.calls.last.$2, same(original.nextCursor));
    expect(f.container.read(latestBrowseProvider).canAutoLoadMore, isFalse);
    expect(
      f.container.read(artworkFeedProvider(illustration)).items.length,
      original.items.length,
    );
    f.artworks.failMore.clear();
    await f.container
        .read(latestBrowseActionsProvider)
        .retry(ArtworkContentType.illustration);
    await flush(f);
    expect(f.artworks.calls.last.$2, same(original.nextCursor));
    expect(
      f.container.read(artworkFeedProvider(illustration)).items.length,
      greaterThan(original.items.length),
    );
    expect(f.container.read(artworkFeedProvider(manga)), same(other));
  });

  test('empty local view never automatically drains pages but manual load can find matches', () async {
    final f = setup(pageSize: 1);
    await flush(f);
    f.container
        .read(latestFiltersProvider.notifier)
        .apply(
          const LatestFilters(
            kind: LatestKind.illustration,
            ai: LatestAi.generated,
          ),
        );
    await flush(f);
    var state = f.container.read(latestBrowseProvider);
    expect(state.items, isEmpty);
    expect(state.canLoadMore, isTrue);
    expect(state.canAutoLoadMore, isFalse);
    final before = f.artworks.calls.length;
    await f.container
        .read(latestBrowseActionsProvider)
        .loadMore(automatic: true);
    expect(f.artworks.calls.length, before);
    await f.container.read(latestBrowseActionsProvider).loadMore();
    await flush(f);
    state = f.container.read(latestBrowseProvider);
    expect(state.items.single.isAiGenerated, isTrue);
    expect(f.artworks.calls.length, before + 1);
  });

  test(
    'local show restricted and AI all never bypass upstream content filters',
    () async {
      final f = setup();
      f.controls.value = LocalContentControls(
        hideAi: true,
        reduceSensitive: true,
      );
      f.artworks.onLatest = (_, _, _) async => PageResult(
        items: [
          work('normal', ai: 1),
          work('generated', ai: 2),
          work('restricted', rating: 1),
        ],
      );
      await flush(f);
      f.container
          .read(latestFiltersProvider.notifier)
          .apply(const LatestFilters(showRestricted: true));
      await flush(f);
      expect(f.container.read(latestBrowseProvider).items.map((a) => a.id), [
        'normal',
      ]);
      expect(f.controls.writes, 0);
    },
  );

  test(
    'account change resets filters and cancels/discards late old-source pages',
    () async {
      final f = setup();
      final late = Completer<PageResult<Artwork>>(),
          signals = <CancellationSignal>[];
      f.artworks.onLatest = (_, _, cancel) {
        signals.add(cancel!);
        return late.future;
      };
      await flush(f);
      f.container
          .read(latestFiltersProvider.notifier)
          .apply(
            const LatestFilters(
              kind: LatestKind.manga,
              ai: LatestAi.generated,
              showRestricted: true,
            ),
          );
      f.artworks.onLatest = (_, _, _) async =>
          PageResult(items: [work('new-account')]);
      f.container.read(syntheticLatestScopeProvider.notifier).change();
      await flush(f);
      expect(signals, isNotEmpty);
      expect(signals.every((s) => s.isCancelled), isTrue);
      final filters = f.container.read(latestFiltersProvider);
      expect(filters.kind, LatestKind.all);
      expect(filters.ai, LatestAi.all);
      expect(filters.showRestricted, isFalse);
      late.complete(PageResult(items: [work('stale-account')]));
      await flush(f);
      expect(f.container.read(latestBrowseProvider).items.map((a) => a.id), [
        'new-account',
      ]);
    },
  );
}

final class TestCursor implements PageCursor {
  const TestCursor();
}

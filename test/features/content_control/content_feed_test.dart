import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pixivo/core/errors/app_failure.dart';
import 'package:pixivo/core/network/cancellation_signal.dart';
import 'package:pixivo/core/pagination/page_cursor.dart';
import 'package:pixivo/core/pagination/page_result.dart';
import 'package:pixivo/features/artworks/application/artwork_feed_controller.dart';
import 'package:pixivo/features/artworks/application/artwork_providers.dart';
import 'package:pixivo/features/artworks/application/bookmark_controller.dart';
import 'package:pixivo/features/artworks/application/visible_artwork_feed_provider.dart';
import 'package:pixivo/features/artworks/data/demo_artwork_repository.dart';
import 'package:pixivo/features/artworks/domain/artist.dart';
import 'package:pixivo/features/artworks/domain/artwork.dart';
import 'package:pixivo/features/artworks/domain/artwork_detail.dart';
import 'package:pixivo/features/artworks/domain/bookmark_visibility.dart';
import 'package:pixivo/features/artworks/domain/feed_query.dart';
import 'package:pixivo/features/artworks/domain/image_variants.dart';
import 'package:pixivo/features/auth/application/auth_providers.dart';
import 'package:pixivo/features/content_control/application/content_control_providers.dart';
import 'package:pixivo/features/content_control/application/official_mute_provider.dart';
import 'package:pixivo/features/content_control/domain/content_controls.dart';
import 'package:pixivo/features/content_control/domain/official_mute.dart';

import '../../support/content_fakes.dart';

void main() {
  late ProviderContainer container;
  late _Feed repository;
  late SyntheticContentControls local;
  late SyntheticOfficialMute mute;
  const query = FeedQuery.recommended();
  const entry = OfficialMuteEntry(
    kind: OfficialMuteKind.artist,
    value: '200000009',
    label: '合成作者',
  );
  setUp(() {
    repository = _Feed();
    local = SyntheticContentControls();
    mute = SyntheticOfficialMute();
    container = ProviderContainer(
      overrides: [
        artworkRepositoryProvider.overrideWithValue(repository),
        contentControlsRepositoryProvider.overrideWithValue(local),
        officialMuteRepositoryProvider.overrideWithValue(mute),
        currentUserIdProvider.overrideWithValue('200000001'),
      ],
    );
  });
  tearDown(() => container.dispose());
  Future<void> ready() async {
    container.read(contentControlsProvider);
    container.read(officialMuteProvider);
    await _settle(container);
  }

  test('a completely filtered page keeps its cursor and requires manual continuation', () async {
    local.value = LocalContentControls(hideAi: true);
    await ready();
    final sub = container.listen(artworkFeedProvider(query), (_, _) {});
    await _settle(container);
    repository.pending.last.complete(
      PageResult(items: [_artwork('ai', ai: 2)], nextCursor: const _Cursor()),
    );
    await _settle(container);
    expect(sub.read().items, isEmpty);
    expect(sub.read().canLoadMore, isTrue);
    expect(sub.read().canAutoLoadMore, isFalse);
    final next = container.read(artworkFeedProvider(query).notifier).loadMore();
    repository.pending.last.complete(PageResult(items: [_artwork('normal')]));
    await next;
    expect(sub.read().items.single.id, 'normal');
  });
  test('hide saved works only projects recommendations without fetching or dropping loaded pages', () async {
    await ready();
    final home = container.listen(visibleArtworkFeedProvider(query), (_, _) {});
    final searchQuery = FeedQuery.search(word: 'synthetic');
    final search = container.listen(
      visibleArtworkFeedProvider(searchQuery),
      (_, _) {},
    );
    await _settle(container);
    for (final pending in repository.pending) {
      pending.complete(
        PageResult(
          items: [
            _artwork('saved', saved: true),
            _artwork('new', saved: false),
            _artwork('unknown'),
          ],
          nextCursor: const _Cursor(),
        ),
      );
    }
    await _settle(container);
    await container
        .read(contentControlsProvider.notifier)
        .setPreferences(hideBookmarked: true);
    await _settle(container);
    expect(home.read().items.map((a) => a.id), ['new', 'unknown']);
    expect(search.read().items.map((a) => a.id), ['saved', 'new', 'unknown']);
    expect(container.read(artworkFeedProvider(query)).items, hasLength(3));
    expect(home.read().nextCursor, isA<_Cursor>());
    expect(repository.pending, hasLength(2));
    await container
        .read(contentControlsProvider.notifier)
        .setPreferences(hideBookmarked: false);
    await _settle(container);
    expect(home.read().items, hasLength(3));
    expect(repository.pending, hasLength(2));
  });
  test(
    'all saved results retain manual continuation and later visible items',
    () async {
      local.value = LocalContentControls(hideBookmarked: true);
      await ready();
      final home = container.listen(
        visibleArtworkFeedProvider(query),
        (_, _) {},
      );
      await _settle(container);
      repository.pending.single.complete(
        PageResult(
          items: [_artwork('saved', saved: true)],
          nextCursor: const _Cursor(),
        ),
      );
      await _settle(container);
      expect(home.read().items, isEmpty);
      expect(home.read().canAutoLoadMore, isFalse);
      expect(home.read().canLoadMore, isTrue);
      final next = container
          .read(artworkFeedProvider(query).notifier)
          .loadMore();
      repository.pending.last.complete(
        PageResult(items: [_artwork('new', saved: false)]),
      );
      await next;
      await _settle(container);
      expect(home.read().items.single.id, 'new');
      expect(home.read().nextCursor, isNull);
    },
  );
  test('pending or failed bookmarks stay visible until confirmed, and unbookmark restores cached works', () async {
    local.value = LocalContentControls(hideBookmarked: true);
    await ready();
    final home = container.listen(visibleArtworkFeedProvider(query), (_, _) {});
    await _settle(container);
    repository.pending.single.complete(
      PageResult(items: [_artwork('new', saved: false)]),
    );
    await _settle(container);
    final controller = container.read(bookmarkControllerProvider.notifier);
    repository.bookmarkWrite = Completer<void>();
    final failed = controller.setBookmarked('new', true);
    await _settle(container);
    expect(home.read().items, hasLength(1));
    repository.bookmarkWrite!.completeError(
      const AppFailure(AppFailureKind.permissionDenied),
    );
    await failed;
    await _settle(container);
    expect(home.read().items, hasLength(1));
    repository.bookmarkWrite = Completer<void>();
    final saved = controller.setBookmarked('new', true);
    await _settle(container);
    expect(home.read().items, hasLength(1));
    repository.bookmarkWrite!.complete();
    await saved;
    await _settle(container);
    expect(home.read().items, isEmpty);
    await controller.setBookmarked('new', false);
    await _settle(container);
    expect(home.read().items.single.id, 'new');
    expect(repository.pending, hasLength(1));
  });
  test(
    'filter changes cancel and discard earlier pages before starting fresh',
    () async {
      await ready();
      final sub = container.listen(artworkFeedProvider(query), (_, _) {});
      await _settle(container);
      final old = repository.pending.last;
      final signal = repository.signals.last;
      await container
          .read(contentControlsProvider.notifier)
          .setPreferences(hideAi: true);
      await _settle(container);
      expect(signal?.isCancelled, isTrue);
      expect(repository.pending, hasLength(2));
      old.complete(PageResult(items: [_artwork('old')]));
      await _settle(container);
      expect(sub.read().items, isEmpty);
      repository.pending.last.complete(
        PageResult(items: [_artwork('ai', ai: 2), _artwork('new')]),
      );
      await _settle(container);
      expect(sub.read().items.single.id, 'new');
    },
  );
  test('official mute filters ordinary lists while author works remain placeholders', () async {
    mute.entries.add(entry);
    await ready();
    final home = container.listen(artworkFeedProvider(query), (_, _) {});
    final author = container.listen(
      artworkFeedProvider(FeedQuery.artistWorks(artistId: entry.value)),
      (_, _) {},
    );
    await _settle(container);
    for (final pending in repository.pending) {
      pending.complete(PageResult(items: [_artwork('muted')]));
    }
    await _settle(container);
    expect(home.read().items, isEmpty);
    expect(author.read().items.single.id, 'muted');
    expect(
      container.read(artworkContentGateProvider(author.read().items.single)),
      ArtworkContentGate.muted,
    );
  });
  test('local rules keep ordinary and private bookmark entries with explicit placeholders', () async {
    local.value = LocalContentControls(
      rules: [
        HiddenContentRule(kind: HiddenContentKind.artist, value: entry.value),
      ],
    );
    await ready();
    final home = container.listen(artworkFeedProvider(query), (_, _) {});
    final own = container.listen(
      artworkFeedProvider(
        FeedQuery.bookmarks(
          userId: '200000001',
          visibility: BookmarkVisibility.private,
        ),
      ),
      (_, _) {},
    );
    await _settle(container);
    for (final pending in repository.pending) {
      pending.complete(PageResult(items: [_artwork('hidden')]));
    }
    await _settle(container);
    expect(home.read().items, hasLength(1));
    expect(own.read().items, hasLength(1));
    expect(
      container.read(artworkContentGateProvider(own.read().items.single)),
      ArtworkContentGate.localRule,
    );
  });
  test(
    'unmute refreshes open details and removes stale metadata gates',
    () async {
      mute.entries.add(entry);
      await ready();
      final detail = container.listen(artworkProvider('detail'), (_, _) {});
      await _settle(container);
      expect(repository.detailReads, 1);
      expect(
        await container
            .read(officialMuteProvider.notifier)
            .setMuted(entry, false),
        isTrue,
      );
      await _settle(container);
      expect(repository.detailReads, 2);
      expect(
        container.read(
          artworkContentGateProvider(detail.read().requireValue.artwork),
        ),
        isNull,
      );
    },
  );
}

Artwork _artwork(String id, {int? ai, bool? muted, bool? saved}) => Artwork(
  id: id,
  title: '合成作品',
  artist: const Artist(id: '200000009', name: '合成作者'),
  images: const ImageVariants(),
  aiType: ai,
  isMuted: muted,
  isBookmarked: saved,
);

class _Cursor implements PageCursor {
  const _Cursor();
}

class _Feed extends DemoArtworkRepository {
  _Feed() : super(details: []);
  final pending = <Completer<PageResult<Artwork>>>[];
  final signals = <CancellationSignal?>[];
  int detailReads = 0;
  Completer<void>? bookmarkWrite;
  @override
  Future<void> addBookmark(
    String artworkId, {
    required BookmarkVisibility visibility,
    List<String> tags = const [],
    CancellationSignal? cancellation,
  }) => bookmarkWrite!.future;
  @override
  Future<void> removeBookmark(
    String artworkId, {
    CancellationSignal? cancellation,
  }) async {}
  @override
  Future<PageResult<Artwork>> fetchFeed(
    FeedQuery query, {
    PageCursor? cursor,
    CancellationSignal? cancellation,
  }) {
    final gate = Completer<PageResult<Artwork>>();
    pending.add(gate);
    signals.add(cancellation);
    return gate.future;
  }

  @override
  Future<ArtworkDetail> getDetail(
    String id, {
    CancellationSignal? cancellation,
  }) async {
    detailReads++;
    return ArtworkDetail(artwork: _artwork(id, muted: true));
  }
}

Future<void> _settle(ProviderContainer container) async {
  for (var i = 0; i < 4; i++) {
    await container.pump();
    await Future<void>.delayed(Duration.zero);
  }
}

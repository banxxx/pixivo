import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pixivo/core/pagination/page_result.dart';
import 'package:pixivo/features/artworks/application/artwork_account_scope.dart';
import 'package:pixivo/features/artworks/domain/bookmark_visibility.dart';
import 'package:pixivo/features/auth/application/auth_providers.dart';
import 'package:pixivo/features/novels/application/novel_providers.dart';
import 'package:pixivo/features/novels/application/novel_reading_providers.dart';
import 'package:pixivo/features/novels/domain/novel.dart';

import '../../support/novel_fakes.dart';
import 'novel_storage_test.dart' show progress;

void main() {
  ProviderContainer mount(FakeNovelRepository repo) => ProviderContainer(
    overrides: [
      novelRepositoryProvider.overrideWithValue(repo),
      currentUserIdProvider.overrideWithValue('synthetic'),
      artworkAccountScopeProvider.overrideWithValue(
        const ArtworkAccountScope(accountScope: 'synthetic-A', accountEpoch: 1),
      ),
    ],
  );
  const key = (kind: NovelActionKind.bookmark, id: '810001');
  test(
    'lost write response confirms once and preserves private tags',
    () async {
      final repo = FakeNovelRepository()..loseResponse = true;
      final c = mount(repo);
      addTearDown(c.dispose);
      final action = c.read(novelActionProvider(key).notifier);
      expect(
        await action.set(
          true,
          visibility: BookmarkVisibility.private,
          tags: ['合成'],
        ),
        true,
      );
      expect(repo.writes, 1);
      final state = c.read(novelActionProvider(key));
      expect(state.detail!.tags, ['合成']);
      expect(state.detail!.visibility, BookmarkVisibility.private);
      expect(state.uncertain, false);
    },
  );
  test(
    'uncertain outcome blocks duplicate POST until read-only verification',
    () async {
      final repo = FakeNovelRepository();
      final c = mount(repo);
      addTearDown(c.dispose);
      final action = c.read(novelActionProvider(key).notifier);
      await action.verify();
      repo.failConfirm = true;
      expect(await action.set(true), false);
      expect(c.read(novelActionProvider(key)).uncertain, true);
      await action.set(true);
      expect(repo.writes, 1);
      repo.failConfirm = false;
      expect(await action.verify(), true);
      expect(c.read(novelActionProvider(key)).value, true);
      expect(repo.writes, 1);
    },
  );
  test('rapid actions coalesce to one in-flight write', () async {
    final repo = FakeNovelRepository();
    final c = mount(repo);
    addTearDown(c.dispose);
    final action = c.read(novelActionProvider(key).notifier);
    await action.verify();
    repo.writeGate = Completer<void>();
    final pending = action.set(true);
    expect(await action.set(false), false);
    repo.writeGate!.complete();
    await pending;
    expect(repo.writes, 1);
  });
  test('account replacement cancels write and discards result', () async {
    final repo = FakeNovelRepository();
    final c = mount(repo);
    addTearDown(c.dispose);
    final provider = novelActionProvider(key);
    final action = c.read(provider.notifier);
    await action.verify();
    repo.writeGate = Completer<void>();
    final pending = action.set(true);
    c.updateOverrides([
      novelRepositoryProvider.overrideWithValue(repo),
      currentUserIdProvider.overrideWithValue('synthetic'),
      artworkAccountScopeProvider.overrideWithValue(
        const ArtworkAccountScope(accountScope: 'other', accountEpoch: 2),
      ),
    ]);
    c.read(provider);
    repo.writeGate!.complete();
    expect(await pending, false);
    expect(c.read(provider).value, isNull);
  });
  test(
    'pagination refresh ignores late initial result and merges pages',
    () async {
      final repo = FakeNovelRepository()
        ..feedGate = Completer<PageResult<Novel>>();
      final c = mount(repo);
      addTearDown(c.dispose);
      const q = NovelQuery();
      final sub = c.listen(novelFeedProvider(q), (_, _) {});
      addTearDown(sub.close);
      await Future<void>.delayed(Duration.zero);
      final gate = repo.feedGate!;
      final cancel = repo.lastCancellation;
      repo.feedGate = null;
      await c.read(novelFeedProvider(q).notifier).refresh();
      expect(cancel!.isCancelled, true);
      gate.complete(
        PageResult(
          items: [Novel(id: '99', title: 'late')],
        ),
      );
      await Future<void>.delayed(Duration.zero);
      expect(c.read(novelFeedProvider(q)).items.length, 3);
      await c.read(novelFeedProvider(q).notifier).loadMore();
      expect(c.read(novelFeedProvider(q)).items.length, 5);
    },
  );
  test('watch operations independently verify and refresh watchlist', () async {
    final repo = FakeNovelRepository()..loseResponse = true;
    final c = mount(repo);
    addTearDown(c.dispose);
    final action = c.read(
      novelActionProvider((kind: NovelActionKind.watch, id: '810200')).notifier,
    );
    expect(await action.set(true), true);
    expect(repo.writes, 1);
    expect((await repo.watchlist()).items.single.id, '810200');
  });
  test(
    'failed local save retains source position for explicit retry',
    () async {
      final local = FakeNovelReadingRepository()..failSave = true;
      final c = ProviderContainer(
        overrides: [novelReadingRepositoryProvider.overrideWithValue(local)],
      );
      addTearDown(c.dispose);
      c.read(novelReadingProvider);
      await Future<void>.delayed(Duration.zero);
      final action = c.read(novelReadingProvider.notifier);
      expect(await action.record(progress(20)), false);
      expect(c.read(novelReadingProvider).library!.entries.single.offset, 20);
      expect(c.read(novelReadingProvider).unsavedIds, {'810001'});
      local.failSave = false;
      expect(await action.record(progress(20)), true);
      expect(c.read(novelReadingProvider).unsavedIds, isEmpty);
    },
  );
}

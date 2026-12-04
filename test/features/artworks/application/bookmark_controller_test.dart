import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pixivo/core/config/app_data_mode.dart';
import 'package:pixivo/core/errors/app_failure.dart';
import 'package:pixivo/core/network/cancellation_signal.dart';
import 'package:pixivo/features/artworks/application/artwork_account_scope.dart';
import 'package:pixivo/features/artworks/application/artwork_providers.dart';
import 'package:pixivo/features/artworks/application/bookmark_controller.dart';
import 'package:pixivo/features/artworks/application/bookmark_providers.dart';
import 'package:pixivo/features/artworks/data/demo_artwork_repository.dart';
import 'package:pixivo/features/artworks/domain/artist.dart';
import 'package:pixivo/features/artworks/domain/artwork.dart';
import 'package:pixivo/features/artworks/domain/bookmark_detail.dart';
import 'package:pixivo/features/artworks/domain/bookmark_visibility.dart';
import 'package:pixivo/features/artworks/domain/image_variants.dart';

void main() {
  late _Repository repository;
  late ProviderContainer container;
  late BookmarkController controller;
  BookmarkState state([String id = 'work']) =>
      container.read(bookmarkProvider(id));
  void seed(bool? saved, {int? count = 10}) =>
      controller.seed(_artwork('work', saved, count));

  setUp(() {
    repository = _Repository();
    container = ProviderContainer(
      overrides: [
        artworkRepositoryProvider.overrideWithValue(repository),
        artworkAccountScopeProvider.overrideWithValue(_scope(1)),
      ],
    );
    addTearDown(container.dispose);
    controller = container.read(bookmarkControllerProvider.notifier);
  });

  test(
    'writes serialize and merge the newest intent with a stable count',
    () async {
      seed(false);
      final first = controller.setBookmarked('work', true, tags: ['星空']);
      final second = controller.setBookmarked('work', false);
      final latest = controller.setBookmarked('work', true, tags: ['星空']);
      expect(repository.writes, hasLength(1));
      expect(state().bookmarkCount, 11);
      repository.writes.single.succeed();
      await Future.wait([first, second, latest]);
      expect(repository.writes, hasLength(1));
      expect(state().confirmedBookmarked, isTrue);
      expect(state().bookmarkCount, 11);
      expect(state().tags, ['星空']);
    },
  );

  test('a final cancellation follows the in-flight add once', () async {
    seed(false);
    final first = controller.setBookmarked('work', true);
    final last = controller.setBookmarked('work', false);
    repository.writes.first.succeed();
    await _settle(container);
    expect(repository.writes.map((write) => write.saved), [true, false]);
    expect(state().bookmarkCount, 10);
    repository.writes.last.succeed();
    await Future.wait([first, last]);
    expect(state().confirmedBookmarked, isFalse);
    expect(state().bookmarkCount, 10);
  });

  test(
    'changing privacy retains fetched tags and does not alter count',
    () async {
      seed(true);
      final pending = controller.setBookmarked(
        'work',
        true,
        visibility: BookmarkVisibility.private,
      );
      expect(repository.writes, isEmpty);
      repository.reads.single.succeed(true, tags: ['既有标签']);
      await _settle(container);
      expect(repository.writes.single.tags, ['既有标签']);
      expect(repository.writes.single.visibility, BookmarkVisibility.private);
      repository.writes.single.succeed();
      await pending;
      expect(state().bookmarkCount, 10);
      expect(state().visibility, BookmarkVisibility.private);
    },
  );

  test('an explicit empty tag list replaces existing tags', () async {
    controller.acceptDetail(
      'work',
      BookmarkDetail(
        isBookmarked: true,
        visibility: BookmarkVisibility.public,
        tags: ['旧标签'],
      ),
      requestRevision: 0,
    );
    final pending = controller.setBookmarked('work', true, tags: []);
    expect(repository.reads, isEmpty);
    expect(repository.writes.single.tags, isEmpty);
    repository.writes.single.succeed();
    await pending;
    expect(state().tags, isEmpty);
  });

  test('a known failure restores confirmed state and count', () async {
    seed(false);
    final pending = controller.setBookmarked('work', true);
    repository.writes.single.fail(AppFailureKind.permissionDenied);
    await pending;
    expect(state().isBookmarked, isFalse);
    expect(state().bookmarkCount, 10);
    expect(state().error?.kind, AppFailureKind.permissionDenied);
  });

  test('an older rejection does not erase a later privacy choice', () async {
    seed(false);
    final first = controller.setBookmarked('work', true);
    final latest = controller.setBookmarked(
      'work',
      true,
      visibility: BookmarkVisibility.private,
    );
    repository.writes.first.fail(AppFailureKind.permissionDenied);
    await _settle(container);
    expect(repository.writes, hasLength(2));
    repository.writes.last.succeed();
    await Future.wait([first, latest]);
    expect(state().error, isNull);
    expect(state().visibility, BookmarkVisibility.private);
  });

  for (final failure in [AppFailureKind.timeout, AppFailureKind.invalidData]) {
    test(
      '$failure re-reads a possible committed mutation without replay',
      () async {
        seed(false);
        final pending = controller.setBookmarked(
          'work',
          true,
          visibility: BookmarkVisibility.private,
          tags: ['猫'],
        );
        repository.writes.single.fail(failure);
        await _settle(container);
        expect(state().isReconciling, isTrue);
        repository.reads.single.succeed(
          true,
          visibility: BookmarkVisibility.private,
          tags: ['猫'],
        );
        await pending;
        expect(repository.writes, hasLength(1));
        expect(state().error, isNull);
        expect(state().bookmarkCount, 11);
        expect(state().visibility, BookmarkVisibility.private);
      },
    );
  }

  test(
    'uncertain mutation with failed read stays unknown until retry',
    () async {
      seed(false);
      final pending = controller.setBookmarked('work', true);
      repository.writes.single.fail(AppFailureKind.network);
      await _settle(container);
      repository.reads.single.fail(AppFailureKind.network);
      await pending;
      expect(state().isBookmarked, isNull);
      expect(state().bookmarkCount, isNull);
      expect(state().needsConfirmation, isTrue);
      final retry = controller.reconcile('work');
      repository.reads.last.succeed(true);
      await retry;
      expect(state().needsConfirmation, isFalse);
      expect(state().isBookmarked, isTrue);
    },
  );

  test(
    'old snapshots and reads started during a mutation cannot replace it',
    () async {
      seed(false);
      final revision = controller.snapshotRevision;
      final pending = controller.setBookmarked('work', true);
      final during = controller.snapshotRevision;
      controller.acceptSnapshot(
        _artwork('work', false, 3),
        requestRevision: during,
      );
      expect(state().isBookmarked, isTrue);
      repository.writes.single.succeed();
      await pending;
      controller.acceptSnapshot(
        _artwork('work', false, 3),
        requestRevision: revision,
      );
      controller.acceptDetail(
        'work',
        BookmarkDetail(isBookmarked: false),
        requestRevision: during,
      );
      expect(state().confirmedBookmarked, isTrue);
      expect(state().bookmarkCount, 11);
      controller.acceptSnapshot(
        _artwork('work', true, 20),
        requestRevision: controller.snapshotRevision,
      );
      expect(state().bookmarkCount, 20);
    },
  );

  test(
    'unknown counts remain unknown and zero does not become negative',
    () async {
      seed(false, count: null);
      final first = controller.setBookmarked('work', true);
      repository.writes.single.succeed();
      await first;
      expect(state().bookmarkCount, isNull);
      controller.seed(_artwork('other', true, 0));
      final remove = controller.setBookmarked('other', false);
      repository.writes.last.succeed();
      await remove;
      expect(state('other').bookmarkCount, 0);
    },
  );

  test('account changes release waiters and discard a late write', () async {
    seed(false);
    final pending = controller.setBookmarked('work', true);
    final request = repository.writes.single;
    container.updateOverrides([
      artworkRepositoryProvider.overrideWithValue(repository),
      artworkAccountScopeProvider.overrideWithValue(_scope(2)),
    ]);
    await _settle(container);
    expect(state().hasSnapshot, isFalse);
    await pending;
    expect(request.cancellation?.isCancelled, isTrue);
    request.succeed();
    await _settle(container);
    expect(state().hasSnapshot, isFalse);
  });

  test('online signed-out writes are rejected before transport', () async {
    final isolated = ProviderContainer(
      overrides: [
        appDataModeProvider.overrideWithValue(AppDataMode.online),
        artworkRepositoryProvider.overrideWithValue(repository),
      ],
    );
    addTearDown(isolated.dispose);
    await isolated
        .read(bookmarkControllerProvider.notifier)
        .setBookmarked('work', true);
    expect(repository.writes, isEmpty);
    expect(
      isolated.read(bookmarkProvider('work')).error?.kind,
      AppFailureKind.authenticationRequired,
    );
  });

  test('bookmark detail provider merges a complete safe snapshot', () async {
    final subscription = container.listen(
      bookmarkDetailProvider('work'),
      (_, _) {},
    );
    addTearDown(subscription.close);
    final reading = container.read(bookmarkDetailProvider('work').future);
    repository.reads.single.succeed(
      true,
      visibility: BookmarkVisibility.private,
      tags: ['合成'],
    );
    await reading;
    expect(state().hasDetail, isTrue);
    expect(state().tags, ['合成']);
    expect(state().visibility, BookmarkVisibility.private);
  });

  test(
    'batch tag addition preserves privacy and reports partial failure',
    () async {
      final batch = controller.addTagToBookmarks(['one', 'two', 'three'], '星空');
      repository.reads.first.succeed(
        true,
        visibility: BookmarkVisibility.private,
        tags: ['旧'],
      );
      await _settle(container);
      expect(repository.writes.single.tags, ['旧', '星空']);
      expect(repository.writes.single.visibility, BookmarkVisibility.private);
      repository.writes.single.succeed();
      await _settle(container);
      repository.reads.last.succeed(
        true,
        tags: List.generate(10, (index) => 't$index'),
      );
      await _settle(container);
      repository.reads.last.succeed(false);
      final result = await batch;
      expect(result.successfulIds, ['one']);
      expect(result.failures.keys, ['two', 'three']);
      expect(repository.writes, hasLength(1));
    },
  );

  test(
    'batch tag addition is idempotent when the tag already exists',
    () async {
      final batch = controller.addTagToBookmarks(['one'], '星空');
      repository.reads.single.succeed(true, tags: ['星空']);
      final result = await batch;
      expect(result.successfulIds, ['one']);
      expect(repository.writes, isEmpty);
    },
  );

  test('batch tag addition stops after an account change', () async {
    final batch = controller.addTagToBookmarks(['one', 'two'], '星空');
    container.updateOverrides([
      artworkRepositoryProvider.overrideWithValue(repository),
      artworkAccountScopeProvider.overrideWithValue(_scope(2)),
    ]);
    await _settle(container);
    container.read(bookmarkControllerProvider);
    final result = await batch;
    expect(result.cancelled, isTrue);
    expect(result.failures.keys, ['one', 'two']);
    expect(repository.writes, isEmpty);
    repository.reads.single.succeed(true);
    await _settle(container);
  });
}

Future<void> _settle(ProviderContainer container) async {
  await container.pump();
  await Future<void>.delayed(Duration.zero);
  await container.pump();
}

ArtworkAccountScope _scope(int epoch) =>
    ArtworkAccountScope(accountScope: 'synthetic-viewer', accountEpoch: epoch);

Artwork _artwork(String id, bool? saved, int? count) => Artwork(
  id: id,
  title: '合成作品',
  artist: const Artist(),
  images: const ImageVariants(),
  isBookmarked: saved,
  bookmarkCount: count,
);

final class _Repository extends DemoArtworkRepository {
  final writes = <_Write>[];
  final reads = <_Read>[];

  @override
  Future<void> addBookmark(
    String artworkId, {
    required BookmarkVisibility visibility,
    List<String> tags = const [],
    CancellationSignal? cancellation,
  }) {
    final write = _Write(artworkId, true, visibility, tags, cancellation);
    writes.add(write);
    return write.completion.future;
  }

  @override
  Future<void> removeBookmark(
    String artworkId, {
    CancellationSignal? cancellation,
  }) {
    final write = _Write(artworkId, false, null, [], cancellation);
    writes.add(write);
    return write.completion.future;
  }

  @override
  Future<BookmarkDetail> getBookmarkDetail(
    String artworkId, {
    CancellationSignal? cancellation,
  }) {
    final read = _Read();
    reads.add(read);
    return read.completion.future;
  }
}

final class _Write {
  _Write(this.id, this.saved, this.visibility, this.tags, this.cancellation);
  final String id;
  final bool saved;
  final BookmarkVisibility? visibility;
  final List<String> tags;
  final CancellationSignal? cancellation;
  final completion = Completer<void>();
  void succeed() => completion.complete();
  void fail(AppFailureKind kind) => completion.completeError(AppFailure(kind));
}

final class _Read {
  final completion = Completer<BookmarkDetail>();
  void succeed(
    bool saved, {
    BookmarkVisibility visibility = BookmarkVisibility.public,
    List<String> tags = const [],
  }) => completion.complete(
    BookmarkDetail(
      isBookmarked: saved,
      visibility: saved ? visibility : null,
      tags: tags,
    ),
  );
  void fail(AppFailureKind kind) => completion.completeError(AppFailure(kind));
}

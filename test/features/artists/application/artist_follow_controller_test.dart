import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pixivo/core/errors/app_failure.dart';
import 'package:pixivo/core/network/cancellation_signal.dart';
import 'package:pixivo/core/pagination/page_cursor.dart';
import 'package:pixivo/core/pagination/page_result.dart';
import 'package:pixivo/features/artists/application/artist_follow_controller.dart';
import 'package:pixivo/features/artists/application/artist_providers.dart';
import 'package:pixivo/features/artists/domain/artist_detail.dart';
import 'package:pixivo/features/artists/domain/artist_preview.dart';
import 'package:pixivo/features/artists/domain/artist_query.dart';
import 'package:pixivo/features/artists/domain/artist_repository.dart';
import 'package:pixivo/features/artworks/application/artwork_account_scope.dart';
import 'package:pixivo/features/artworks/domain/artist.dart';
import 'package:pixivo/features/artworks/domain/bookmark_visibility.dart';
import 'package:pixivo/features/auth/application/auth_providers.dart';

void main() {
  late _Repository repository;
  late ProviderContainer container;
  late ArtistFollowController controller;

  setUp(() {
    repository = _Repository();
    container = ProviderContainer(
      overrides: [
        artistRepositoryProvider.overrideWithValue(repository),
        artworkAccountScopeProvider.overrideWithValue(_scope(1)),
        currentUserIdProvider.overrideWithValue('synthetic-viewer'),
      ],
    );
    controller = container.read(artistFollowControllerProvider.notifier);
    addTearDown(container.dispose);
  });

  ArtistFollowState state([String id = 'artist']) =>
      container.read(artistFollowProvider(id));

  void seed(bool? followed) =>
      controller.seed(Artist(id: 'artist', name: '合成作者', isFollowed: followed));

  test('initial snapshots preserve unknown visibility and valid false', () {
    seed(false);
    expect(state().hasSnapshot, isTrue);
    expect(state().isFollowed, isFalse);
    expect(state().visibility, isNull);
    controller.acceptSnapshot(
      const Artist(id: 'artist', isFollowed: true),
      requestRevision: controller.snapshotRevision,
    );
    expect(state().isFollowed, isTrue);
    expect(state().visibility, isNull);
    seed(false);
    expect(state().isFollowed, isTrue);
  });

  test(
    'one mutation updates all subscribers and records its visibility',
    () async {
      seed(false);
      final observed = <bool?>[];
      final subscription = container.listen(
        artistFollowProvider('artist'),
        (_, next) => observed.add(next.isFollowed),
      );
      addTearDown(subscription.close);
      final pending = controller.setFollowed(
        'artist',
        true,
        visibility: BookmarkVisibility.private,
      );
      expect(state().isFollowed, isTrue);
      expect(state().isSaving, isTrue);
      expect(repository.writes.single.visibility, BookmarkVisibility.private);
      repository.writes.single.succeed();
      await pending;
      expect(state().confirmedFollowed, isTrue);
      expect(state().visibility, BookmarkVisibility.private);
      expect(state().isSaving, isFalse);
      expect(observed, everyElement(isTrue));
    },
  );

  test(
    'rapid toggles serialize writes and coalesce the final intent',
    () async {
      seed(false);
      final first = controller.setFollowed('artist', true);
      final second = controller.setFollowed('artist', false);
      final third = controller.setFollowed('artist', true);
      expect(identical(first, second), isTrue);
      expect(identical(second, third), isTrue);
      expect(repository.writes, hasLength(1));
      repository.writes.single.succeed();
      await first;
      expect(repository.writes, hasLength(1));
      expect(state().isFollowed, isTrue);
    },
  );

  test('a later unfollow waits for the first follow to complete', () async {
    seed(false);
    final pending = controller.setFollowed('artist', true);
    unawaited(controller.setFollowed('artist', false));
    expect(repository.writes, hasLength(1));
    repository.writes.first.succeed();
    await _settle(container);
    expect(repository.writes, hasLength(2));
    expect(repository.writes.last.followed, isFalse);
    expect(state().isFollowed, isFalse);
    repository.writes.last.succeed();
    await pending;
    expect(state().confirmedFollowed, isFalse);
  });

  test(
    'public to private edits serialize even while already followed',
    () async {
      seed(false);
      final pending = controller.setFollowed('artist', true);
      unawaited(
        controller.setFollowed(
          'artist',
          true,
          visibility: BookmarkVisibility.private,
        ),
      );
      repository.writes.first.succeed();
      await _settle(container);
      expect(repository.writes, hasLength(2));
      expect(repository.writes.last.visibility, BookmarkVisibility.private);
      repository.writes.last.succeed();
      await pending;
      expect(state().visibility, BookmarkVisibility.private);
    },
  );

  test(
    'a known failure rolls back without issuing a read or another write',
    () async {
      seed(false);
      final pending = controller.setFollowed('artist', true);
      repository.writes.single.fail(AppFailureKind.permissionDenied);
      await pending;
      expect(state().isFollowed, isFalse);
      expect(state().error?.kind, AppFailureKind.permissionDenied);
      expect(repository.reads, isEmpty);
      expect(repository.writes, hasLength(1));
    },
  );

  test('an old failure does not roll back a newer intention', () async {
    seed(false);
    final pending = controller.setFollowed('artist', true);
    unawaited(controller.setFollowed('artist', false));
    repository.writes.single.fail(AppFailureKind.permissionDenied);
    await pending;
    expect(state().isFollowed, isFalse);
    expect(state().error, isNull);
    expect(repository.writes, hasLength(1));
  });

  test(
    'snapshots started before or during a completed write stay stale',
    () async {
      seed(false);
      final before = controller.snapshotRevision;
      final pending = controller.setFollowed('artist', true);
      final during = controller.snapshotRevision;
      controller.acceptSnapshot(
        const Artist(id: 'artist', isFollowed: false),
        requestRevision: before,
      );
      expect(state().isFollowed, isTrue);
      repository.writes.single.succeed();
      await pending;
      controller.acceptSnapshot(
        const Artist(id: 'artist', isFollowed: false),
        requestRevision: during,
      );
      expect(state().isFollowed, isTrue);
    },
  );

  test('timeout reads the relationship without replaying the write', () async {
    seed(false);
    final pending = controller.setFollowed(
      'artist',
      true,
      visibility: BookmarkVisibility.private,
    );
    repository.writes.single.fail(AppFailureKind.timeout);
    await _settle(container);
    expect(state().isReconciling, isTrue);
    expect(state().isFollowed, isNull);
    repository.reads.single.succeed(true);
    await pending;
    expect(state().isFollowed, isTrue);
    expect(state().visibility, isNull);
    expect(repository.writes, hasLength(1));
    expect(state().error?.kind, AppFailureKind.timeout);
  });

  test(
    'uncertain failure with a newer intent resumes only after a read',
    () async {
      seed(false);
      final pending = controller.setFollowed('artist', true);
      unawaited(controller.setFollowed('artist', false));
      repository.writes.single.fail(AppFailureKind.network);
      await _settle(container);
      expect(repository.writes, hasLength(1));
      repository.reads.single.succeed(true);
      await _settle(container);
      expect(repository.writes, hasLength(2));
      expect(repository.writes.last.followed, isFalse);
      repository.writes.last.succeed();
      await pending;
      expect(state().isFollowed, isFalse);
    },
  );

  test(
    'failed verification stays unknown until explicit reconciliation',
    () async {
      seed(false);
      final pending = controller.setFollowed('artist', true);
      repository.writes.single.fail(AppFailureKind.timeout);
      await _settle(container);
      repository.reads.single.fail(AppFailureKind.network);
      await pending;
      expect(state().isFollowed, isNull);
      expect(state().needsConfirmation, isTrue);
      seed(false);
      expect(state().isFollowed, isNull);
      final retry = controller.reconcile('artist');
      repository.reads.last.succeed(false);
      await retry;
      expect(state().isFollowed, isFalse);
      expect(state().needsConfirmation, isFalse);
      expect(state().error, isNull);
      expect(repository.writes, hasLength(1));
    },
  );

  test(
    'missing relationship fields cannot confirm an uncertain write',
    () async {
      seed(false);
      final pending = controller.setFollowed('artist', true);
      repository.writes.single.fail(AppFailureKind.serviceUnavailable);
      await _settle(container);
      repository.reads.single.succeed(null);
      await pending;
      expect(state().isFollowed, isNull);
      expect(state().needsConfirmation, isTrue);
      expect(state().error?.kind, AppFailureKind.invalidData);
    },
  );

  test('a user intention during manual reconciliation is preserved', () async {
    seed(null);
    final pending = controller.reconcile('artist');
    unawaited(controller.setFollowed('artist', true));
    expect(repository.writes, isEmpty);
    repository.reads.single.succeed(false);
    await _settle(container);
    expect(repository.writes, hasLength(1));
    repository.writes.single.succeed();
    await pending;
    expect(state().isFollowed, isTrue);
  });

  test('account changes cancel writes and ignore late completion', () async {
    seed(false);
    final pending = controller.setFollowed('artist', true);
    final request = repository.writes.single;
    container.updateOverrides([
      artistRepositoryProvider.overrideWithValue(repository),
      artworkAccountScopeProvider.overrideWithValue(_scope(2)),
      currentUserIdProvider.overrideWithValue('synthetic-viewer'),
    ]);
    await _settle(container);
    await pending;
    expect(request.cancellation?.isCancelled, isTrue);
    expect(state().hasSnapshot, isFalse);
    request.succeed();
    await _settle(container);
    expect(state().hasSnapshot, isFalse);
  });

  test('different authors can mutate independently', () async {
    final first = controller.setFollowed('artist', true);
    final second = controller.setFollowed('other', true);
    expect(repository.writes, hasLength(2));
    repository.writes.last.succeed();
    await second;
    expect(state('other').isSaving, isFalse);
    expect(state().isSaving, isTrue);
    repository.writes.first.succeed();
    await first;
  });

  test(
    'malformed successful response verifies possible server write',
    () async {
      seed(false);
      final pending = controller.setFollowed('artist', true);
      repository.writes.single.fail(AppFailureKind.invalidData);
      await _settle(container);
      expect(repository.reads, hasLength(1));
      repository.reads.single.succeed(true);
      await pending;
      expect(state().isFollowed, isTrue);
      expect(repository.writes, hasLength(1));
    },
  );

  test(
    'self follow and empty identifiers are rejected before transport',
    () async {
      await controller.setFollowed('synthetic-viewer', true);
      await controller.setFollowed('', true);
      expect(repository.writes, isEmpty);
      expect(
        state('synthetic-viewer').error?.kind,
        AppFailureKind.permissionDenied,
      );
      expect(state('').error?.kind, AppFailureKind.invalidData);
    },
  );

  test(
    'returning subscribers retain confirmed state in the same account',
    () async {
      final subscription = container.listen(
        artistFollowProvider('artist'),
        (_, _) {},
      );
      final pending = controller.setFollowed('artist', true);
      repository.writes.single.succeed();
      await pending;
      subscription.close();
      await _settle(container);
      expect(state().isFollowed, isTrue);
    },
  );
}

Future<void> _settle(ProviderContainer container) async {
  await container.pump();
  await Future<void>.delayed(Duration.zero);
  await container.pump();
}

ArtworkAccountScope _scope(int epoch) =>
    ArtworkAccountScope(accountScope: 'synthetic-viewer', accountEpoch: epoch);

final class _Repository implements ArtistRepository {
  final writes = <_Write>[];
  final reads = <_Read>[];

  @override
  Future<void> addFollow(
    String artistId, {
    required BookmarkVisibility visibility,
    CancellationSignal? cancellation,
  }) {
    final request = _Write(artistId, true, visibility, cancellation);
    writes.add(request);
    return request.completion.future;
  }

  @override
  Future<void> removeFollow(
    String artistId, {
    CancellationSignal? cancellation,
  }) {
    final request = _Write(artistId, false, null, cancellation);
    writes.add(request);
    return request.completion.future;
  }

  @override
  Future<ArtistDetail> getDetail(
    String artistId, {
    CancellationSignal? cancellation,
  }) {
    final request = _Read(artistId);
    reads.add(request);
    return request.completion.future;
  }

  @override
  Future<PageResult<ArtistPreview>> fetchArtists(
    ArtistQuery query, {
    PageCursor? cursor,
    CancellationSignal? cancellation,
  }) async => PageResult(items: const []);
}

final class _Write {
  _Write(this.id, this.followed, this.visibility, this.cancellation);
  final String id;
  final bool followed;
  final BookmarkVisibility? visibility;
  final CancellationSignal? cancellation;
  final completion = Completer<void>();
  void succeed() => completion.complete();
  void fail(AppFailureKind kind) => completion.completeError(AppFailure(kind));
}

final class _Read {
  _Read(this.id);
  final String id;
  final completion = Completer<ArtistDetail>();
  void succeed(bool? followed) => completion.complete(
    ArtistDetail(
      artist: Artist(id: id, isFollowed: followed),
    ),
  );
  void fail(AppFailureKind kind) => completion.completeError(AppFailure(kind));
}

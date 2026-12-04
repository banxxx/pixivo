import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pixivo/core/errors/app_failure.dart';
import 'package:pixivo/core/network/cancellation_signal.dart';
import 'package:pixivo/features/artworks/application/artwork_account_scope.dart';
import 'package:pixivo/features/artworks/application/artwork_providers.dart';
import 'package:pixivo/features/artworks/application/bookmark_controller.dart';
import 'package:pixivo/features/artworks/data/demo_artwork_repository.dart';
import 'package:pixivo/features/artworks/domain/artist.dart';
import 'package:pixivo/features/artworks/domain/artwork.dart';
import 'package:pixivo/features/artworks/domain/artwork_detail.dart';
import 'package:pixivo/features/artworks/domain/image_variants.dart';

void main() {
  late _DetailsRepository repository;
  late ProviderContainer container;
  setUp(() {
    repository = _DetailsRepository();
    container = ProviderContainer(
      overrides: [
        artworkRepositoryProvider.overrideWithValue(repository),
        artworkAccountScopeProvider.overrideWithValue(_scope(1)),
      ],
    );
    addTearDown(container.dispose);
  });

  test('retrying a detail refetches and seeds shared bookmark state', () async {
    final provider = artworkProvider('saved');
    final subscription = container.listen(provider, (_, _) {});
    addTearDown(subscription.close);
    final failed = expectLater(
      container.read(provider.future),
      throwsA(isA<AppFailure>()),
    );
    repository.requests.single.result.completeError(
      const AppFailure(AppFailureKind.network),
    );
    await failed;
    container.invalidate(provider);
    final retried = container.read(provider.future);
    expect(repository.requests, hasLength(2));
    repository.requests.last.result.complete(_detail('saved'));
    expect((await retried).artwork.id, 'saved');
    expect(container.read(bookmarkProvider('saved')).isBookmarked, isTrue);
  });

  test('offline detail does not seed shared bookmark state', () async {
    final provider = artworkProvider('cached');
    final subscription = container.listen(provider, (_, _) {});
    addTearDown(subscription.close);
    final result = container.read(provider.future);
    repository.requests.single.result.complete(
      ArtworkDetail(
        artwork: _detail('cached').artwork,
        snapshotSavedAt: DateTime.utc(2026, 12, 4),
      ),
    );
    expect((await result).snapshotSavedAt, isNotNull);
    expect(container.read(bookmarkProvider('cached')).hasSnapshot, isFalse);
  });

  test(
    'account changes clear bookmark state and cancel outstanding details',
    () async {
      container
          .read(bookmarkControllerProvider.notifier)
          .seed(_detail('old').artwork);
      final provider = artworkProvider('saved');
      final subscription = container.listen(provider, (_, _) {});
      addTearDown(subscription.close);
      final old = repository.requests.single;
      container.updateOverrides([
        artworkRepositoryProvider.overrideWithValue(repository),
        artworkAccountScopeProvider.overrideWithValue(_scope(2)),
      ]);
      await container.pump();
      expect(old.cancellation.isCancelled, isTrue);
      expect(container.read(bookmarkProvider('old')).hasSnapshot, isFalse);
      old.result.complete(_detail('saved'));
      await container.pump();
      expect(container.read(bookmarkProvider('saved')).hasSnapshot, isFalse);
      repository.requests.last.result.complete(_detail('saved'));
      await container.read(provider.future);
      expect(container.read(bookmarkProvider('saved')).isBookmarked, isTrue);
    },
  );

  test('releasing the detail view cancels its request', () async {
    final provider = artworkProvider('detail');
    final subscription = container.listen(provider, (_, _) {});
    final request = repository.requests.single;
    subscription.close();
    await container.pump();
    expect(request.cancellation.isCancelled, isTrue);
    request.result.complete(_detail('detail'));
    await container.pump();
    expect(container.read(provider.exists), isFalse);
  });
}

ArtworkAccountScope _scope(int epoch) =>
    ArtworkAccountScope(accountScope: 'synthetic-account', accountEpoch: epoch);

ArtworkDetail _detail(String id) => ArtworkDetail(
  artwork: Artwork(
    id: id,
    title: '合成作品',
    artist: const Artist(),
    images: const ImageVariants(),
    isBookmarked: true,
  ),
);

final class _DetailsRepository extends DemoArtworkRepository {
  final requests = <_DetailRequest>[];

  @override
  Future<ArtworkDetail> getDetail(
    String id, {
    CancellationSignal? cancellation,
  }) {
    final request = _DetailRequest(cancellation!);
    requests.add(request);
    return request.result.future;
  }
}

final class _DetailRequest {
  _DetailRequest(this.cancellation);

  final CancellationSignal cancellation;
  final result = Completer<ArtworkDetail>();
}

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pixivo/core/errors/app_failure.dart';
import 'package:pixivo/core/network/cancellation_signal.dart';
import 'package:pixivo/features/artworks/application/artwork_account_scope.dart';
import 'package:pixivo/features/artworks/application/artwork_providers.dart';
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

  test('retrying a saved list refetches failed details', () async {
    container.read(savedArtworkIdsProvider.notifier).toggle('saved');
    final subscription = container.listen(savedArtworksProvider, (_, _) {});
    addTearDown(subscription.close);
    final failed = expectLater(
      container.read(savedArtworksProvider.future),
      throwsA(isA<AppFailure>()),
    );
    repository.requests.single.result.completeError(
      const AppFailure(AppFailureKind.network),
    );
    await failed;
    container.invalidate(savedArtworksProvider);
    final retried = container.read(savedArtworksProvider.future);
    expect(repository.requests, hasLength(2));
    repository.requests.last.result.complete(_detail('saved'));
    expect((await retried).single.id, 'saved');
  });

  test(
    'account changes clear saved IDs and cancel their outstanding reads',
    () async {
      container.read(savedArtworkIdsProvider.notifier).toggle('saved');
      final subscription = container.listen(savedArtworksProvider, (_, _) {});
      addTearDown(subscription.close);
      final old = repository.requests.single;
      container.updateOverrides([
        artworkRepositoryProvider.overrideWithValue(repository),
        artworkAccountScopeProvider.overrideWithValue(_scope(2)),
      ]);
      await container.pump();
      expect(old.cancellation.isCancelled, isTrue);
      expect(container.read(savedArtworkIdsProvider), isEmpty);
      expect(await container.read(savedArtworksProvider.future), isEmpty);
      old.result.complete(_detail('saved'));
      await container.pump();
      expect(container.read(savedArtworksProvider).requireValue, isEmpty);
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

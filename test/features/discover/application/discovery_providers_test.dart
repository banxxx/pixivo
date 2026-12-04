import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pixivo/core/errors/app_failure.dart';
import 'package:pixivo/core/network/cancellation_signal.dart';
import 'package:pixivo/features/artworks/application/artwork_account_scope.dart';
import 'package:pixivo/features/discover/application/discovery_providers.dart';
import 'package:pixivo/features/discover/domain/discovery_repository.dart';
import 'package:pixivo/features/discover/domain/trending_tag.dart';

void main() {
  late _ControlledDiscoveryRepository repository;
  late ProviderContainer container;

  setUp(() {
    repository = _ControlledDiscoveryRepository();
    container = ProviderContainer(
      overrides: [
        discoveryRepositoryProvider.overrideWithValue(repository),
        artworkAccountScopeProvider.overrideWithValue(_scope(1)),
      ],
    );
    addTearDown(container.dispose);
  });

  test(
    'switching account cancels old tags and ignores their late response',
    () async {
      final subscription = container.listen(trendingTagsProvider, (_, _) {});
      addTearDown(subscription.close);
      final oldRequest = repository.requests.single;
      container.updateOverrides([
        discoveryRepositoryProvider.overrideWithValue(repository),
        artworkAccountScopeProvider.overrideWithValue(_scope(2)),
      ]);
      await container.pump();
      expect(oldRequest.cancellation.isCancelled, isTrue);
      final current = container.read(trendingTagsProvider.future);
      repository.requests.last.result.complete([
        const TrendingTag(name: '新账号主题'),
      ]);
      expect((await current).single.name, '新账号主题');
      oldRequest.result.complete([const TrendingTag(name: '旧账号主题')]);
      await container.pump();
      expect(
        container.read(trendingTagsProvider).requireValue.single.name,
        '新账号主题',
      );
    },
  );

  test('disposing the last listener cancels its tags request', () async {
    final subscription = container.listen(trendingTagsProvider, (_, _) {});
    final request = repository.requests.single;
    subscription.close();
    await container.pump();
    expect(request.cancellation.isCancelled, isTrue);
    request.result.complete([const TrendingTag(name: '迟到主题')]);
    await container.pump();
    expect(container.read(trendingTagsProvider.exists), isFalse);
  });

  test('failed tags retry only after an explicit refresh', () async {
    final subscription = container.listen(trendingTagsProvider, (_, _) {});
    addTearDown(subscription.close);
    final failed = expectLater(
      container.read(trendingTagsProvider.future),
      throwsA(isA<AppFailure>()),
    );
    repository.requests.single.result.completeError(
      const AppFailure(AppFailureKind.network),
    );
    await failed;
    await container.pump();
    expect(repository.requests, hasLength(1));

    container.invalidate(trendingTagsProvider);
    final retry = container.read(trendingTagsProvider.future);
    repository.requests.last.result.complete([const TrendingTag(name: '星空')]);
    final result = await retry;
    expect(result.single.name, '星空');
    expect(
      () => result.add(const TrendingTag(name: '不能添加')),
      throwsUnsupportedError,
    );
    expect(repository.requests, hasLength(2));
  });
}

ArtworkAccountScope _scope(int epoch) => ArtworkAccountScope(
  accountScope: 'synthetic-discovery',
  accountEpoch: epoch,
);

final class _ControlledDiscoveryRepository implements DiscoveryRepository {
  final requests = <_TagsRequest>[];

  @override
  Future<List<TrendingTag>> fetchTrendingTags({
    CancellationSignal? cancellation,
  }) {
    final request = _TagsRequest(cancellation!);
    requests.add(request);
    return request.result.future;
  }
}

final class _TagsRequest {
  _TagsRequest(this.cancellation);

  final CancellationSignal cancellation;
  final result = Completer<List<TrendingTag>>();
}

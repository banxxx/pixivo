import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/cancellation_signal.dart';
import '../../../core/network/bounded_read.dart';
import '../../artworks/application/artwork_account_scope.dart';
import '../domain/discovery_repository.dart';
import '../domain/trending_tag.dart';

final discoveryRepositoryProvider = Provider<DiscoveryRepository>(
  (ref) => throw StateError('DiscoveryRepository must be provided by the app.'),
);

final trendingTagsProvider = FutureProvider.autoDispose<List<TrendingTag>>((
  ref,
) async {
  ref.watch(artworkAccountScopeProvider);
  final repository = ref.watch(discoveryRepositoryProvider);
  final cancellation = CancellationSignal();
  ref.onDispose(cancellation.cancel);
  final tags = await boundedRead(
    (signal) => repository.fetchTrendingTags(cancellation: signal),
    cancellation: cancellation,
  );
  cancellation.throwIfCancelled();
  return List.unmodifiable(tags);
}, retry: (_, _) => null);

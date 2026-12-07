import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../artworks/application/artwork_account_scope.dart';
import '../../artworks/application/artwork_feed_controller.dart';
import '../../artworks/application/artwork_feed_state.dart';
import '../../artworks/domain/artwork.dart';
import '../../artworks/domain/feed_query.dart';
import '../domain/latest_filters.dart';

final latestClockProvider = Provider<DateTime Function()>(
  (ref) => DateTime.now,
);
final latestFiltersProvider =
    NotifierProvider.autoDispose<LatestFilterController, LatestFilters>(
      LatestFilterController.new,
    );

class LatestFilterController extends Notifier<LatestFilters> {
  @override
  LatestFilters build() {
    ref.watch(artworkAccountScopeProvider);
    return const LatestFilters();
  }

  void apply(LatestFilters filters) => state = filters;
}

/// Owns no synthetic cursor: each source keeps its query, cursor and lifecycle.
final latestBrowseProvider = Provider.autoDispose<LatestBrowseState>((ref) {
  final filters = ref.watch(latestFiltersProvider);
  final sources = {
    for (final type in ArtworkContentType.values)
      type: ref.watch(artworkFeedProvider(FeedQuery.latest(contentType: type))),
  };
  return LatestBrowseState(filters, sources, ref.watch(latestClockProvider)());
});

List<ArtworkContentType> latestSources(LatestKind kind) => switch (kind) {
  LatestKind.all => ArtworkContentType.values,
  LatestKind.manga => const [ArtworkContentType.manga],
  _ => const [ArtworkContentType.illustration],
};

final class LatestBrowseState {
  LatestBrowseState(
    this.filters,
    Map<ArtworkContentType, ArtworkFeedState> sources,
    this.now,
  ) : sources = Map.unmodifiable(sources) {
    final unique = <String, Artwork>{};
    for (final entry in selected) {
      for (final artwork in entry.value.items) {
        unique.putIfAbsent(artwork.id, () => artwork);
      }
    }
    final order = {for (final entry in unique.keys.indexed) entry.$2: entry.$1};
    final sorted = unique.values
        .where((a) => filters.includes(a, now))
        .toList();
    sorted.sort((a, b) {
      final at = a.createdAt, bt = b.createdAt;
      if (at == null && bt == null) return order[a.id]!.compareTo(order[b.id]!);
      if (at == null) return 1;
      if (bt == null) return -1;
      final date = bt.compareTo(at);
      return date == 0 ? order[a.id]!.compareTo(order[b.id]!) : date;
    });
    items = List.unmodifiable(sorted);
  }
  final LatestFilters filters;
  final Map<ArtworkContentType, ArtworkFeedState> sources;
  final DateTime now;
  late final List<Artwork> items;
  Iterable<MapEntry<ArtworkContentType, ArtworkFeedState>> get selected =>
      sources.entries.where((e) => latestSources(filters.kind).contains(e.key));
  bool get busy => selected.any(
    (e) =>
        e.value.isInitialLoading ||
        e.value.isRefreshing ||
        e.value.isLoadingMore,
  );
  bool get hasLoaded => selected.any((e) => e.value.hasLoaded);
  bool get canLoadMore => !busy && selected.any((e) => e.value.canLoadMore);
  bool get hasProblem => selected.any(
    (e) =>
        e.value.initialError != null ||
        e.value.refreshError != null ||
        e.value.loadMoreError != null ||
        e.value.cursorLoopDetected,
  );
  bool get canAutoLoadMore =>
      items.isNotEmpty &&
      !hasProblem &&
      !busy &&
      selected.any((e) => e.value.canAutoLoadMore);
}

final latestBrowseActionsProvider = Provider.autoDispose(
  (ref) => LatestBrowseActions(ref),
);

final class LatestBrowseActions {
  LatestBrowseActions(this.ref);
  final Ref ref;
  Future<void> refresh() async {
    final selected = latestSources(ref.read(latestFiltersProvider).kind);
    await Future.wait(
      selected.map(
        (type) => ref
            .read(
              artworkFeedProvider(FeedQuery.latest(contentType: type)).notifier,
            )
            .refresh(),
      ),
    );
  }

  Future<void> retry(ArtworkContentType type) {
    final provider = artworkFeedProvider(FeedQuery.latest(contentType: type));
    final state = ref.read(provider), controller = ref.read(provider.notifier);
    return state.loadMoreError != null && !state.cursorLoopDetected
        ? controller.loadMore()
        : controller.refresh();
  }

  Future<void> loadMore({bool automatic = false}) async {
    final view = ref.read(latestBrowseProvider);
    if (automatic ? !view.canAutoLoadMore : !view.canLoadMore) return;
    final operations = [
      for (final entry in view.selected)
        if (automatic ? entry.value.canAutoLoadMore : entry.value.canLoadMore)
          ref
              .read(
                artworkFeedProvider(FeedQuery.latest(contentType: entry.key))
                    .notifier,
              )
              .loadMore(automatic: automatic),
    ];
    await Future.wait(operations);
  }
}

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/errors/app_failure.dart';
import '../../../core/network/cancellation_signal.dart';
import '../../../core/pagination/page_list_controller.dart';
import '../../../core/pagination/page_list_state.dart';
import '../../../core/pagination/page_result.dart';
import '../../artworks/application/artwork_account_scope.dart';
import '../../auth/application/auth_providers.dart';
import '../../content_control/application/content_control_providers.dart';
import '../../manga/application/manga_providers.dart';
import '../../manga/application/manga_reading_providers.dart';
import '../../manga/application/manga_series_scope.dart';
import '../../manga/domain/manga_repository.dart';
import '../../manga/domain/manga_reading.dart';
import '../../novels/application/novel_providers.dart';
import '../../novels/application/novel_reading_providers.dart';
import '../../novels/domain/novel_repository.dart';
import '../../novels/domain/novel_reading.dart';
import '../domain/shelf_entry.dart';

typedef ShelfScope = ({
  ArtworkAccountScope account,
  String? user,
  MangaRepository manga,
  NovelRepository novels,
  MangaReadingRepository mangaLocal,
  NovelReadingRepository novelLocal,
});
final shelfScopeProvider = Provider<ShelfScope>(
  (ref) => (
    account: ref.watch(artworkAccountScopeProvider),
    user: ref.watch(currentUserIdProvider),
    manga: ref.watch(mangaRepositoryProvider),
    novels: ref.watch(novelRepositoryProvider),
    mangaLocal: ref.watch(mangaReadingRepositoryProvider),
    novelLocal: ref.watch(novelReadingRepositoryProvider),
  ),
);

Future<T> shelfBounded<T>(Future<T> future, CancellationSignal? cancel) async {
  try {
    return await future.timeout(const Duration(seconds: 20));
  } on TimeoutException {
    cancel?.cancel();
    throw const AppFailure(AppFailureKind.timeout);
  }
}

final shelfWatchlistProvider = NotifierProvider.autoDispose
    .family<ShelfWatchlistController, PageListState<ShelfEntry>, ShelfTab>(
      ShelfWatchlistController.new,
    );

class ShelfWatchlistController extends PageListController<ShelfEntry> {
  ShelfWatchlistController(this.tab);
  final ShelfTab tab;
  @override
  PageListState<ShelfEntry> build() {
    final scope = ref.watch(shelfScopeProvider);
    if (scope.user == null || tab == ShelfTab.local) {
      return PageListState(hasLoaded: true);
    }
    return initialize(
      identity: scope,
      readIdentity: () => ref.read(shelfScopeProvider),
      itemId: (e) => e.key.id,
      loadPage: ({cursor, cancellation}) async {
        if (tab == ShelfTab.manga) {
          final p = await shelfBounded(
            scope.manga.fetchWatchlist(
              cursor: cursor,
              cancellation: cancellation,
            ),
            cancellation,
          );
          return PageResult(
            items: [
              for (final n in p.items)
                ShelfEntry(
                  key: (kind: ShelfKind.mangaWatch, id: n.id),
                  mangaWatch: n,
                ),
            ],
            nextCursor: p.nextCursor,
          );
        }
        final p = await shelfBounded(
          scope.novels.watchlist(cursor: cursor, cancellation: cancellation),
          cancellation,
        );
        return PageResult(
          items: [
            for (final n in p.items)
              ShelfEntry(
                key: (kind: ShelfKind.novelWatch, id: n.id),
                novelSeries: n,
              ),
          ],
          nextCursor: p.nextCursor,
        );
      },
    );
  }

  Future<void> _checked(Future<void> Function() action) async {
    final scope = ref.read(shelfScopeProvider);
    if (scope.user == null || tab == ShelfTab.local) return;
    await action();
    if (!ref.mounted || scope != ref.read(shelfScopeProvider)) return;
    final error =
        state.initialError ?? state.refreshError ?? state.loadMoreError;
    if (error?.kind == AppFailureKind.authenticationRequired ||
        error?.kind == AppFailureKind.permissionDenied ||
        error?.kind == AppFailureKind.notFound) {
      state = PageListState(initialError: error);
    }
  }

  @override
  Future<void> refresh() => _checked(super.refresh);
  @override
  Future<void> loadMore({bool automatic = false}) =>
      _checked(() => super.loadMore(automatic: automatic));
}

final shelfEntryBlockedProvider = Provider.autoDispose.family<bool, ShelfEntry>(
  (ref, e) {
    final local = ref.watch(contentControlsProvider);
    if (local.isRestoring ||
        local.restoreFailed ||
        e.novelSeries?.masked == true ||
        e.mangaWatch?.maskText?.isNotEmpty == true) {
      return true;
    }
    if (e.mangaProgress != null &&
        ref.watch(artworkContentGateProvider(e.mangaProgress!.artwork)) !=
            null) {
      return true;
    }
    if (e.novelProgress != null &&
        ref.watch(novelGateProvider(e.novelProgress!.novel)) != null) {
      return true;
    }
    if (e.mangaWatch != null) {
      final m = e.mangaWatch!;
      if (ref.watch(
            mangaSeriesGateProvider(
              MangaSeries(id: m.id, title: m.title, artist: m.artist),
            ),
          ) !=
          null) {
        return true;
      }
    }
    return false;
  },
);

final shelfEntriesProvider = Provider.autoDispose
    .family<List<ShelfEntry>, ShelfTab>((ref, tab) {
      final manga = ref.watch(mangaReadingProvider).library;
      final novels = ref.watch(novelReadingProvider).library;
      if (tab == ShelfTab.local) {
        return [
          for (final p in manga?.entries ?? <MangaReadingProgress>[])
            ShelfEntry(
              key: (kind: ShelfKind.mangaLocal, id: p.artwork.id),
              mangaProgress: p,
            ),
          for (final p in novels?.entries ?? <NovelProgress>[])
            ShelfEntry(
              key: (kind: ShelfKind.novelLocal, id: p.novel.id),
              novelProgress: p,
            ),
        ]..sort((a, b) => b.readAt!.compareTo(a.readAt!));
      }
      return [
        for (final e in ref.watch(shelfWatchlistProvider(tab)).items)
          e.withProgress(
            manga: tab == ShelfTab.manga ? manga?.forSeries(e.key.id) : null,
            novel: tab == ShelfTab.novels ? novels?.forSeries(e.key.id) : null,
          ),
      ];
    });

List<ShelfEntry> shelfFilterEntries(
  List<ShelfEntry> entries,
  ShelfFilter filter,
) {
  final rows = entries
      .where((e) => !filter.unreadOnly || e.unread == true)
      .toList();
  if (filter.order == ShelfOrder.source) return rows;
  final indexes = {for (var i = 0; i < entries.length; i++) entries[i].key: i};
  rows.sort((a, b) {
    final av = filter.order == ShelfOrder.read ? a.readAt : a.updatedAt;
    final bv = filter.order == ShelfOrder.read ? b.readAt : b.updatedAt;
    if (av == null && bv != null) return 1;
    if (bv == null && av != null) return -1;
    final order = av == null ? 0 : bv!.compareTo(av);
    return order != 0 ? order : indexes[a.key]!.compareTo(indexes[b.key]!);
  });
  return rows;
}

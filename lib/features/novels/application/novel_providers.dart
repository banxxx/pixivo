import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../settings/application/interaction_preferences_provider.dart';

import '../../../core/config/demo_interactions.dart';
import '../../../core/errors/app_failure.dart';
import '../../../core/network/cancellation_signal.dart';
import '../../../core/network/bounded_read.dart';
import '../../../core/pagination/page_list_controller.dart';
import '../../../core/pagination/page_list_state.dart';
import '../../artworks/application/artwork_account_scope.dart';
import '../../artworks/application/feed_rate_limits.dart';
import '../../artworks/domain/bookmark_detail.dart';
import '../../artworks/domain/bookmark_tag.dart';
import '../../artworks/domain/bookmark_visibility.dart';
import '../../auth/application/auth_providers.dart';
import '../../content_control/application/content_control_providers.dart';
import '../../content_control/application/official_mute_provider.dart';
import '../../content_control/domain/content_controls.dart';
import '../../content_control/domain/official_mute.dart';
import '../data/demo_novel_repository.dart';
import '../domain/novel.dart';
import '../domain/novel_repository.dart';
import 'novel_reading_providers.dart';

final novelRepositoryProvider = Provider<NovelRepository>((ref) {
  ref.watch(artworkAccountScopeProvider);
  return DemoNovelRepository(sampleTags: ref.watch(demoInteractionsProvider));
});
final novelRevisionProvider = NotifierProvider<NovelRevision, int>(
  NovelRevision.new,
);

class NovelRevision extends Notifier<int> {
  @override
  int build() {
    ref.watch(artworkAccountScopeProvider);
    return 0;
  }

  void changed() => state++;
}

final novelFeedProvider = NotifierProvider.autoDispose
    .family<NovelFeedController, PageListState<Novel>, NovelQuery>(
      NovelFeedController.new,
    );

class NovelFeedController extends PageListController<Novel> {
  NovelFeedController(this.query);
  final NovelQuery query;
  @override
  PageListState<Novel> build() {
    final repo = ref.watch(novelRepositoryProvider);
    final scope = ref.watch(artworkAccountScopeProvider);
    final user = ref.watch(currentUserIdProvider);
    final revision = query.kind == NovelFeedKind.bookmarks
        ? ref.watch(novelRevisionProvider)
        : 0;
    return initialize(
      rateLimit: switch (query.kind) {
        NovelFeedKind.ranking =>
          ref
              .watch(feedRateLimitsProvider)
              .forEndpoint(repo, FeedRateLimitScope.novelRanking),
        NovelFeedKind.recommended =>
          ref
              .watch(feedRateLimitsProvider)
              .forEndpoint(repo, FeedRateLimitScope.novelRecommended),
        _ => null,
      },
      identity: (repo, scope, revision, user),
      readIdentity: () => (
        ref.read(novelRepositoryProvider),
        ref.read(artworkAccountScopeProvider),
        query.kind == NovelFeedKind.bookmarks
            ? ref.read(novelRevisionProvider)
            : 0,
        ref.read(currentUserIdProvider),
      ),
      loadPage: ({cursor, cancellation}) async {
        final request = repo.fetch(
          query,
          cursor: cursor,
          cancellation: cancellation,
        );
        if (query.kind != NovelFeedKind.recommended &&
            query.kind != NovelFeedKind.search) {
          return request;
        }
        try {
          return await request.timeout(const Duration(seconds: 20));
        } on TimeoutException {
          cancellation?.cancel();
          throw const AppFailure(AppFailureKind.timeout);
        }
      },
      itemId: (n) => n.id,
    );
  }
}

final novelDetailProvider = FutureProvider.autoDispose.family<Novel, String>((
  ref,
  id,
) {
  ref.watch(artworkAccountScopeProvider);
  ref.watch(currentUserIdProvider);
  final cancel = CancellationSignal();
  ref.onDispose(cancel.cancel);
  final repository = ref.watch(novelRepositoryProvider);
  return boundedRead(
    (signal) => repository.detail(id, cancellation: signal),
    cancellation: cancel,
  );
}, retry: (_, _) => null);
final novelDocumentProvider = FutureProvider.autoDispose
    .family<NovelDocument, String>((ref, id) {
      ref.watch(artworkAccountScopeProvider);
      ref.watch(currentUserIdProvider);
      // A pending body must not populate a replacement reading library.
      ref.watch(novelReadingRepositoryProvider);
      final cancel = CancellationSignal();
      ref.onDispose(cancel.cancel);
      final repository = ref.watch(novelRepositoryProvider);
      return boundedRead(
        (signal) => repository.document(id, cancellation: signal),
        cancellation: cancel,
      );
    }, retry: (_, _) => null);
final novelSeriesProvider = FutureProvider.autoDispose
    .family<NovelSeriesResult, String>((ref, id) {
      ref.watch(artworkAccountScopeProvider);
      ref.watch(currentUserIdProvider);
      final cancel = CancellationSignal();
      ref.onDispose(cancel.cancel);
      return ref
          .watch(novelRepositoryProvider)
          .series(id, cancellation: cancel);
    }, retry: (_, _) => null);
final novelChaptersProvider = NotifierProvider.autoDispose
    .family<NovelChaptersController, PageListState<Novel>, String>(
      NovelChaptersController.new,
    );

class NovelChaptersController extends PageListController<Novel> {
  NovelChaptersController(this.id);
  final String id;
  @override
  PageListState<Novel> build() {
    final repo = ref.watch(novelRepositoryProvider);
    final scope = ref.watch(artworkAccountScopeProvider);
    return initialize(
      identity: (repo, scope),
      readIdentity: () => (
        ref.read(novelRepositoryProvider),
        ref.read(artworkAccountScopeProvider),
      ),
      loadPage: ({cursor, cancellation}) async => (await repo.series(
        id,
        cursor: cursor,
        cancellation: cancellation,
      )).chapters,
      itemId: (n) => n.id,
    );
  }
}

final novelWatchlistProvider =
    NotifierProvider.autoDispose<
      NovelWatchlistController,
      PageListState<NovelSeries>
    >(NovelWatchlistController.new);

class NovelWatchlistController extends PageListController<NovelSeries> {
  @override
  PageListState<NovelSeries> build() {
    final repo = ref.watch(novelRepositoryProvider);
    final scope = ref.watch(artworkAccountScopeProvider);
    final revision = ref.watch(novelRevisionProvider);
    final user = ref.watch(currentUserIdProvider);
    return initialize(
      identity: (repo, scope, revision, user),
      readIdentity: () => (
        ref.read(novelRepositoryProvider),
        ref.read(artworkAccountScopeProvider),
        ref.read(novelRevisionProvider),
        ref.read(currentUserIdProvider),
      ),
      loadPage: repo.watchlist,
      itemId: (s) => s.id,
    );
  }
}

final novelTagsProvider = NotifierProvider.autoDispose
    .family<
      NovelTagsController,
      PageListState<BookmarkTag>,
      BookmarkVisibility
    >(NovelTagsController.new);

class NovelTagsController extends PageListController<BookmarkTag> {
  NovelTagsController(this.visibility);
  final BookmarkVisibility visibility;
  @override
  PageListState<BookmarkTag> build() {
    final repo = ref.watch(novelRepositoryProvider);
    final scope = ref.watch(artworkAccountScopeProvider);
    final revision = ref.watch(novelRevisionProvider);
    final user = ref.watch(currentUserIdProvider);
    return initialize(
      identity: (repo, scope, revision, user),
      readIdentity: () => (
        ref.read(novelRepositoryProvider),
        ref.read(artworkAccountScopeProvider),
        ref.read(novelRevisionProvider),
        ref.read(currentUserIdProvider),
      ),
      loadPage: ({cursor, cancellation}) {
        if (user == null) {
          throw const AppFailure(AppFailureKind.authenticationRequired);
        }
        return repo.bookmarkTags(
          user,
          visibility,
          cursor: cursor,
          cancellation: cancellation,
        );
      },
      itemId: (tag) => tag.name,
    );
  }
}

enum NovelActionKind { bookmark, watch }

typedef NovelActionKey = ({NovelActionKind kind, String id});
final novelActionProvider =
    NotifierProvider.family<
      NovelActionController,
      NovelActionState,
      NovelActionKey
    >(NovelActionController.new);

final class NovelActionState {
  const NovelActionState({
    this.value,
    this.detail,
    this.busy = false,
    this.uncertain = false,
    this.failure,
    this.pendingBookmark,
    this.bookmarkRead = false,
  });
  final bool? value;
  final BookmarkDetail? detail;
  final bool busy, uncertain;

  /// True only for a successful read, never for retained fallback detail.
  /// The read can still disagree with a pending write.
  final bool bookmarkRead;
  final AppFailure? failure;
  final NovelPendingBookmark? pendingBookmark;
}

/// Submitted intent retained in this account/object controller until readback
/// confirms it. Closing a sheet cannot discard or unlock an uncertain write.
final class NovelPendingBookmark {
  NovelPendingBookmark({
    required this.desired,
    required this.visibility,
    required List<String> tags,
  }) : tags = List.unmodifiable(tags);
  final bool desired;
  final BookmarkVisibility visibility;
  final List<String> tags;
  bool matches(BookmarkDetail detail) =>
      detail.isBookmarked == desired &&
      (!desired ||
          detail.visibility == visibility &&
              detail.tags.toSet().length == tags.toSet().length &&
              detail.tags.toSet().containsAll(tags));
}

class NovelActionController extends Notifier<NovelActionState> {
  NovelActionController(this.key);
  final NovelActionKey key;
  int _generation = 0;
  CancellationSignal? _request;
  @override
  NovelActionState build() {
    ref.watch(novelRepositoryProvider);
    ref.watch(artworkAccountScopeProvider);
    ref.watch(currentUserIdProvider);
    _generation++;
    _request?.cancel();
    ref.onDispose(() {
      _generation++;
      _request?.cancel();
    });
    return const NovelActionState();
  }

  Future<bool> verify() => state.busy ? Future.value(false) : _perform(null);
  Future<bool> set(
    bool desired, {
    BookmarkVisibility visibility = BookmarkVisibility.public,
    List<String> tags = const [],
  }) async {
    if (state.busy || state.uncertain) return false;
    final identity = (
      ref.read(novelRepositoryProvider),
      ref.read(artworkAccountScopeProvider),
      ref.read(currentUserIdProvider),
    );
    if (state.value == null && !await verify()) return false;
    if (!ref.mounted ||
        identity !=
            (
              ref.read(novelRepositoryProvider),
              ref.read(artworkAccountScopeProvider),
              ref.read(currentUserIdProvider),
            )) {
      return false;
    }
    return _perform(desired, visibility: visibility, tags: tags);
  }

  Future<bool> _perform(
    bool? desired, {
    BookmarkVisibility visibility = BookmarkVisibility.public,
    List<String> tags = const [],
  }) async {
    if (ref.read(currentUserIdProvider) == null) {
      state = const NovelActionState(
        failure: AppFailure(AppFailureKind.authenticationRequired),
      );
      return false;
    }
    final before = state;
    final pendingBookmark = key.kind == NovelActionKind.bookmark
        ? desired == null
              ? before.pendingBookmark
              : NovelPendingBookmark(
                  desired: desired,
                  visibility: desired
                      ? visibility
                      : before.detail?.visibility ?? visibility,
                  tags: desired ? tags : before.detail?.tags ?? tags,
                )
        : null;
    final generation = ++_generation;
    final cancel = _request = CancellationSignal();
    final repo = ref.read(novelRepositoryProvider);
    final account = ref.read(artworkAccountScopeProvider);
    final user = ref.read(currentUserIdProvider);
    bool current() =>
        _current(generation) &&
        identical(repo, ref.read(novelRepositoryProvider)) &&
        account == ref.read(artworkAccountScopeProvider) &&
        user == ref.read(currentUserIdProvider);
    state = NovelActionState(
      value: before.value,
      detail: before.detail,
      busy: true,
      uncertain: before.uncertain,
      pendingBookmark: pendingBookmark,
    );
    Object? writeError;
    if (desired != null) {
      try {
        if (key.kind == NovelActionKind.bookmark) {
          await repo
              .bookmark(
                key.id,
                desired,
                visibility: visibility,
                tags: tags,
                cancellation: cancel,
              )
              .timeout(const Duration(seconds: 20));
        } else {
          await repo
              .setWatching(key.id, desired, cancellation: cancel)
              .timeout(const Duration(seconds: 20));
        }
      } on TimeoutException {
        cancel.cancel();
        if (current()) {
          state = NovelActionState(
            value: before.value,
            detail: before.detail,
            uncertain: true,
            failure: const AppFailure(AppFailureKind.timeout),
            pendingBookmark: pendingBookmark,
          );
        }
        return false;
      } catch (error) {
        writeError = error;
      }
    }
    if (!current()) return false;
    try {
      BookmarkDetail? detail;
      bool? actual;
      if (key.kind == NovelActionKind.bookmark) {
        detail = await repo
            .bookmarkDetail(key.id, cancellation: cancel)
            .timeout(const Duration(seconds: 20));
        actual = detail.isBookmarked;
      } else {
        final result = await repo
            .series(key.id, cancellation: cancel)
            .timeout(const Duration(seconds: 20));
        if (result.series.id != key.id || result.series.masked) {
          throw const AppFailure(AppFailureKind.permissionDenied);
        }
        actual = result.series.watching;
      }
      if (!current()) return false;
      if (actual == null) throw const AppFailure(AppFailureKind.invalidData);
      final matches =
          desired == null ||
          actual == desired &&
              (detail == null ||
                  !desired ||
                  detail.visibility == visibility &&
                      detail.tags.toSet().length == tags.toSet().length &&
                      detail.tags.toSet().containsAll(tags));
      final definitiveRejection =
          writeError is AppFailure &&
          {
            AppFailureKind.authenticationRequired,
            AppFailureKind.permissionDenied,
            AppFailureKind.notFound,
            AppFailureKind.rateLimited,
          }.contains(writeError.kind);
      final unresolved =
          key.kind == NovelActionKind.bookmark &&
          (before.uncertain || desired != null && !definitiveRejection) &&
          (detail == null ||
              pendingBookmark == null ||
              !pendingBookmark.matches(detail));
      state = NovelActionState(
        value: actual,
        detail: detail,
        bookmarkRead: detail != null,
        uncertain: unresolved,
        pendingBookmark: unresolved ? pendingBookmark : null,
        failure: matches && !unresolved
            ? null
            : novelFailure(
                writeError ?? const AppFailure(AppFailureKind.invalidData),
              ),
      );
      if (desired != null || before.uncertain) {
        ref.read(novelRevisionProvider.notifier).changed();
      }
      if (key.kind == NovelActionKind.bookmark &&
          desired == true &&
          before.value == false &&
          matches &&
          writeError == null) {
        ref.read(bookmarkFeedbackProvider.notifier).confirmedAddition();
      }
      return matches && !unresolved;
    } catch (error) {
      if (error is TimeoutException) cancel.cancel();
      if (current()) {
        state = NovelActionState(
          value: before.value,
          detail: before.detail,
          uncertain: desired != null || before.uncertain,
          pendingBookmark: pendingBookmark,
          failure: error is TimeoutException
              ? const AppFailure(AppFailureKind.timeout)
              : novelFailure(error),
        );
      }
      return false;
    }
  }

  bool _current(int generation) => ref.mounted && generation == _generation;
}

AppFailure novelFailure(Object? error) =>
    error is AppFailure ? error : const AppFailure(AppFailureKind.unknown);

final novelGateProvider = Provider.autoDispose
    .family<ArtworkContentGate?, Novel>((ref, n) {
      final local = ref.watch(contentControlsProvider);
      final restricted = ref.watch(effectiveRestrictedModeProvider);
      final mute = ref.watch(officialMuteProvider.select((s) => s.value));
      if (local.isRestoring) return ArtworkContentGate.restoring;
      if (local.restoreFailed) return ArtworkContentGate.restoreFailed;
      if (!n.visible) return ArtworkContentGate.restricted;
      final muted = mute == null
          ? n.isMuted
          : mute.entries.any(
              (entry) => entry.kind == OfficialMuteKind.artist
                  ? entry.value == n.author.id
                  : n.tags.contains(entry.value),
            );
      if (muted) return ArtworkContentGate.muted;
      if (restricted && n.xRestrict > 0) return ArtworkContentGate.restricted;
      if (local.revealed.contains('novel:${n.id}')) return null;
      if (local.value.rules.any(
        (r) => switch (r.kind) {
          HiddenContentKind.artwork => false,
          HiddenContentKind.artist => r.value == n.author.id,
          HiddenContentKind.tag => n.tags.contains(r.value),
        },
      )) {
        return ArtworkContentGate.localRule;
      }
      if (local.value.hideAi && n.aiType == 2) return ArtworkContentGate.ai;
      if (n.xRestrict > 0 &&
          (local.value.confirmSensitive || local.value.reduceSensitive)) {
        return ArtworkContentGate.sensitive;
      }
      return null;
    });

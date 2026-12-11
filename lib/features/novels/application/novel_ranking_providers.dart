import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/errors/app_failure.dart';
import '../../../core/pagination/page_list_controller.dart';
import '../../../core/pagination/page_list_state.dart';
import '../../artworks/application/artwork_account_scope.dart';
import '../../artworks/application/feed_rate_limits.dart';
import '../../auth/application/auth_providers.dart';
import '../../discover/application/ranking_date.dart';
import '../domain/novel.dart';
import 'novel_providers.dart';

final novelRankingScopeProvider = Provider(
  (ref) => (
    ref.watch(artworkAccountScopeProvider),
    ref.watch(currentUserIdProvider),
    ref.watch(novelRepositoryProvider),
  ),
);

String? checkedNovelRankingDate(String? value, DateTime now) {
  if (value == null) return null;
  final date = parseRankingDate(value);
  if (date == null ||
      date.year < 2007 ||
      date.isAfter(rankingCalendarToday(now))) {
    return null;
  }
  return value;
}

final novelRankingFeedProvider = NotifierProvider.autoDispose
    .family<NovelRankingController, PageListState<Novel>, NovelQuery>(
      NovelRankingController.new,
    );

class NovelRankingController extends PageListController<Novel> {
  NovelRankingController(this.query);
  final NovelQuery query;
  @override
  PageListState<Novel> build() {
    final scope = ref.watch(novelRankingScopeProvider);
    final repository = ref.watch(novelRepositoryProvider);
    return initialize(
      rateLimit: ref
          .watch(feedRateLimitsProvider)
          .forEndpoint(repository, FeedRateLimitScope.novelRanking),
      identity: scope,
      readIdentity: () => ref.read(novelRankingScopeProvider),
      loadPage: ({cursor, cancellation}) async {
        if (query.kind != NovelFeedKind.ranking ||
            query.date !=
                checkedNovelRankingDate(
                  query.date,
                  ref.read(rankingClockProvider)(),
                )) {
          throw const AppFailure(AppFailureKind.invalidData);
        }
        try {
          return await repository
              .fetch(query, cursor: cursor, cancellation: cancellation)
              .timeout(const Duration(seconds: 20));
        } on TimeoutException {
          cancellation?.cancel();
          throw const AppFailure(AppFailureKind.timeout);
        }
      },
      itemId: (novel) => novel.id,
    );
  }
}

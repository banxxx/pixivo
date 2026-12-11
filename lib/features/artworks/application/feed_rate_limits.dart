import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/rate_limit.dart';
import '../../../core/network/rate_limit_clock.dart';
import '../../auth/application/auth_providers.dart';
import 'artwork_account_scope.dart';

/// Known endpoint families only: no inferred global/service-wide limit.
enum FeedRateLimitScope { artworkRecommended, novelRecommended, novelRanking }

final feedRateLimitsProvider = Provider((ref) {
  ref.watch(artworkAccountScopeProvider);
  ref.watch(currentUserIdProvider);
  return FeedRateLimits(ref.watch(rateLimitClockProvider));
});

final class FeedRateLimits {
  FeedRateLimits(this.now);
  final DateTime Function() now;
  final _repositories = Expando<Map<FeedRateLimitScope, RateLimitGate>>();

  RateLimitGate forEndpoint(Object repository, FeedRateLimitScope endpoint) =>
      (_repositories[repository] ??= {}).putIfAbsent(
        endpoint,
        () => RateLimitGate(now: now),
      );
}

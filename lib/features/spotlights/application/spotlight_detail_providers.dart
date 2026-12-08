import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/cancellation_signal.dart';
import '../../artworks/application/artwork_account_scope.dart';
import '../../artworks/application/artwork_providers.dart';
import '../../auth/application/auth_providers.dart';
import '../domain/spotlight.dart';
import '../domain/spotlight_link_actions.dart';
import 'spotlight_providers.dart';

final spotlightLinksProvider = Provider<SpotlightLinkActions?>((ref) => null);
final spotlightSourceScopeProvider = Provider(
  (ref) => (
    ref.watch(artworkAccountScopeProvider),
    ref.watch(currentUserIdProvider),
    ref.watch(spotlightRepositoryProvider),
  ),
);
final spotlightDetailScopeProvider = Provider(
  (ref) => (
    ref.watch(spotlightSourceScopeProvider),
    ref.watch(artworkRepositoryProvider),
    ref.watch(spotlightLinksProvider),
  ),
);

SpotlightArticle? validSpotlightSeed(String id, SpotlightArticle? article) {
  if (article == null || article.id != id) return null;
  try {
    checkedSpotlightUri(id, article.url);
    return article;
  } catch (_) {
    return null;
  }
}

final spotlightDetailProvider = FutureProvider.autoDispose
    .family<SpotlightArticle, String>((ref, id) async {
      ref.watch(spotlightSourceScopeProvider);
      final url = checkedSpotlightUri(
        id,
        Uri.https('www.pixivision.net', '/zh/a/$id'),
      );
      final signal = CancellationSignal();
      ref.onDispose(signal.cancel);
      try {
        final page = await ref
            .watch(spotlightRepositoryProvider)
            .fetch(SpotlightCategory.all, cancellation: signal)
            .timeout(const Duration(seconds: 20));
        for (final article in page.items) {
          if (article.id == id && validSpotlightSeed(id, article) != null) {
            return article;
          }
        }
        // A missing row on one list page is not proof that the official article is absent.
        return SpotlightArticle(id: id, title: '', url: url);
      } on TimeoutException {
        signal.cancel();
        rethrow;
      }
    }, retry: (_, _) => null);

Future<SpotlightLinkResult> runSpotlightLink(
  SpotlightLinkActions? adapter,
  SpotlightLinkAction action,
  SpotlightArticle article, {
  SpotlightShareOrigin? origin,
}) async {
  checkedSpotlightUri(article.id, article.url);
  if (adapter == null) return SpotlightLinkResult.unavailable;
  return (() async {
    switch (action) {
      case SpotlightLinkAction.browser:
        return await adapter.open(article.id, article.url)
            ? SpotlightLinkResult.opened
            : SpotlightLinkResult.unavailable;
      case SpotlightLinkAction.copy:
        await adapter.copy(article.id, article.url);
        return SpotlightLinkResult.copied;
      case SpotlightLinkAction.share:
        if (origin == null) return SpotlightLinkResult.unavailable;
        return adapter.share(article.id, article.url, origin: origin);
    }
  })().timeout(const Duration(seconds: 30));
}

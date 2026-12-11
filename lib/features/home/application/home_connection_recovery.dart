import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../artworks/application/artwork_account_scope.dart';
import '../../artworks/application/artwork_providers.dart';
import '../../auth/application/auth_providers.dart';
import '../../discover/application/discovery_providers.dart';
import '../../settings/application/app_preferences_provider.dart';
import '../../settings/domain/interaction_preferences.dart';
import '../../novels/application/novel_providers.dart'
    show novelRepositoryProvider;

final homeRecoveryIdentityProvider = Provider.autoDispose
    .family<Object, StartupDestination>(
      (ref, category) => (
        category,
        ref.watch(artworkAccountScopeProvider),
        ref.watch(currentUserIdProvider),
        ref.watch(artworkRepositoryProvider),
        ref.watch(discoveryRepositoryProvider),
        category == StartupDestination.novel
            ? ref.watch(novelRepositoryProvider)
            : null,
      ),
    );

final homeConnectionRecoveryProvider = NotifierProvider.autoDispose
    .family<HomeConnectionRecovery, bool, StartupDestination>(
      HomeConnectionRecovery.new,
    );

/// A transport change is only an invitation to retry, not API reachability.
/// No request, pagination, download or write is replayed by this observer.
class HomeConnectionRecovery extends Notifier<bool> {
  HomeConnectionRecovery(this.category);
  final StartupDestination category;

  @override
  bool build() {
    ref.watch(homeRecoveryIdentityProvider(category));
    ref.listen(networkAccessProvider, (previous, next) {
      final access = next.value;
      if (access == NetworkAccess.offline) {
        state = false;
      } else if (previous?.value == NetworkAccess.offline &&
          (access == NetworkAccess.wifi ||
              access == NetworkAccess.cellular ||
              access == NetworkAccess.other)) {
        state = true;
      }
    });
    return false;
  }

  void dismiss() => state = false;
}

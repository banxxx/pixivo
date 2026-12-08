import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../auth/application/auth_providers.dart';
import '../domain/artwork_repository.dart';
import 'artwork_account_scope.dart';
import 'artwork_providers.dart';

typedef FavoritesScope = ({
  ArtworkAccountScope account,
  String? userId,
  ArtworkRepository repository,
});

final favoritesScopeProvider = Provider<FavoritesScope>(
  (ref) => (
    account: ref.watch(artworkAccountScopeProvider),
    userId: ref.watch(currentUserIdProvider),
    repository: ref.watch(artworkRepositoryProvider),
  ),
);

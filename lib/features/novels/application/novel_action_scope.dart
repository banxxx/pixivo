import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../artworks/application/artwork_account_scope.dart';
import '../../auth/application/auth_providers.dart';
import '../domain/novel_repository.dart';
import 'novel_providers.dart';

typedef NovelActionScope = ({
  ArtworkAccountScope account,
  String? user,
  NovelRepository repository,
});
final novelActionScopeProvider = Provider<NovelActionScope>(
  (ref) => (
    account: ref.watch(artworkAccountScopeProvider),
    user: ref.watch(currentUserIdProvider),
    repository: ref.watch(novelRepositoryProvider),
  ),
);

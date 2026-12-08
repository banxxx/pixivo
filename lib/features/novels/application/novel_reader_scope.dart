import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../artworks/application/artwork_account_scope.dart';
import '../../auth/application/auth_providers.dart';
import '../domain/novel_repository.dart';
import '../domain/novel_reading.dart';
import 'novel_providers.dart';
import 'novel_reading_providers.dart';

typedef NovelReaderScope = ({
  ArtworkAccountScope account,
  String? user,
  NovelRepository remote,
  NovelReadingRepository local,
});
final novelReaderScopeProvider = Provider<NovelReaderScope>(
  (ref) => (
    account: ref.watch(artworkAccountScopeProvider),
    user: ref.watch(currentUserIdProvider),
    remote: ref.watch(novelRepositoryProvider),
    local: ref.watch(novelReadingRepositoryProvider),
  ),
);

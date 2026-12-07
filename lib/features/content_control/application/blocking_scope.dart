import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../artists/application/artist_providers.dart';
import '../../artworks/application/artwork_account_scope.dart';
import '../../auth/application/auth_providers.dart';
import '../domain/blocking_links.dart';
import 'content_control_providers.dart';
import 'official_mute_provider.dart';

final blockingLinksProvider = Provider<BlockingLinks?>((ref) => null);

/// Non-secret dependency identities; open drafts never migrate to a new scope.
final blockingScopeProvider = Provider<Object>(
  (ref) => (
    ref.watch(artworkAccountScopeProvider),
    ref.watch(currentUserIdProvider),
    ref.watch(contentControlsRepositoryProvider),
    ref.watch(officialMuteRepositoryProvider),
    ref.watch(artistRepositoryProvider),
    ref.watch(blockingLinksProvider),
  ),
);

enum BlockingSection { mute, block, local }

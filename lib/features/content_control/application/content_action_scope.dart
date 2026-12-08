import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../artists/application/artist_providers.dart';
import '../../artworks/application/artwork_account_scope.dart';
import '../../artworks/application/artwork_providers.dart';
import '../../auth/application/auth_providers.dart';
import 'content_control_providers.dart';
import 'official_content_actions_provider.dart';
import 'official_mute_provider.dart';

/// Non-secret identities used to invalidate open content-action drafts/results.
final sensitiveContentScopeProvider = Provider<Object>(
  (ref) => (
    ref.watch(artworkAccountScopeProvider),
    ref.watch(currentUserIdProvider),
    ref.watch(contentControlsRepositoryProvider),
  ),
);

/// Image gates can be used without an artist repository or action adapters.
final contentRevealScopeProvider = Provider<Object>(
  (ref) => (
    ref.watch(sensitiveContentScopeProvider),
    ref.watch(officialMuteRepositoryProvider),
  ),
);

final contentActionScopeProvider = Provider<Object>(
  (ref) => (
    ref.watch(artworkAccountScopeProvider),
    ref.watch(currentUserIdProvider),
    ref.watch(contentControlsRepositoryProvider),
    ref.watch(officialContentActionsProvider),
    ref.watch(artworkRepositoryProvider),
    ref.watch(artistRepositoryProvider),
  ),
);

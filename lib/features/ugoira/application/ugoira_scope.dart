import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../artworks/application/artwork_account_scope.dart';
import '../../artworks/application/artwork_providers.dart';
import '../../auth/application/auth_providers.dart';
import '../../downloads/application/download_controller.dart';
import 'ugoira_controller.dart';

final ugoiraScopeProvider = Provider<Object>(
  (ref) => (
    ref.watch(artworkAccountScopeProvider),
    ref.watch(currentUserIdProvider),
    ref.watch(artworkRepositoryProvider),
    ref.watch(ugoiraRepositoryProvider),
    ref.watch(ugoiraProcessorProvider),
    ref.watch(downloadManagerProvider),
  ),
);

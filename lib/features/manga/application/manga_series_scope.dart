import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../artworks/application/artwork_account_scope.dart';
import '../../auth/application/auth_providers.dart';
import '../../content_control/application/content_control_providers.dart';
import '../../content_control/application/official_mute_provider.dart';
import '../../content_control/domain/content_controls.dart';
import '../../content_control/domain/official_mute.dart';
import '../domain/manga_repository.dart';
import 'manga_providers.dart';

typedef MangaSeriesScope = ({
  ArtworkAccountScope account,
  String? user,
  MangaRepository remote,
});
final mangaSeriesScopeProvider = Provider<MangaSeriesScope>(
  (ref) => (
    account: ref.watch(artworkAccountScopeProvider),
    user: ref.watch(currentUserIdProvider),
    remote: ref.watch(mangaRepositoryProvider),
  ),
);

final mangaSeriesGateProvider = Provider.autoDispose
    .family<ArtworkContentGate?, MangaSeries>((ref, series) {
      final local = ref.watch(contentControlsProvider);
      if (local.isRestoring) return ArtworkContentGate.restoring;
      if (local.restoreFailed) return ArtworkContentGate.restoreFailed;
      final artist = series.artist.id;
      if (artist != null &&
          local.value.rules.any(
            (r) => r.kind == HiddenContentKind.artist && r.value == artist,
          )) {
        return ArtworkContentGate.localRule;
      }
      final mute = ref.watch(officialMuteProvider).value;
      if (artist != null &&
          mute?.entries.any(
                (r) => r.kind == OfficialMuteKind.artist && r.value == artist,
              ) ==
              true) {
        return ArtworkContentGate.muted;
      }
      return null;
    });

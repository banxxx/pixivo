import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/demo_interactions.dart';

import '../../artworks/application/artwork_account_scope.dart';
import '../../artworks/application/artwork_providers.dart';
import '../../artworks/domain/artwork_repository.dart';
import '../../auth/application/auth_providers.dart';
import '../domain/manga_reading.dart';
import '../domain/manga_repository.dart';
import 'manga_providers.dart';
import 'manga_reading_providers.dart';
import 'manga_translation_controller.dart';
import '../domain/manga_translation.dart';
import '../../translation/application/translation_controller.dart';
import '../../translation/domain/translation_configuration.dart';

typedef MangaReaderScope = ({
  ArtworkAccountScope account,
  String? user,
  ArtworkRepository remote,
  MangaReadingRepository local,
  MangaRepository chapters,
  MangaTranslationEngine? translations,
  TranslationRepository? translationSettings,
});

final mangaReaderScopeProvider = Provider<MangaReaderScope>(
  (ref) => (
    account: ref.watch(artworkAccountScopeProvider),
    user: ref.watch(currentUserIdProvider),
    remote: ref.watch(artworkRepositoryProvider),
    local: ref.watch(mangaReadingRepositoryProvider),
    chapters: ref.watch(mangaRepositoryProvider),
    translations: ref.watch(mangaTranslationEngineProvider),
    translationSettings: ref.watch(demoInteractionsProvider)
        ? null
        : ref.watch(translationRepositoryProvider),
  ),
);

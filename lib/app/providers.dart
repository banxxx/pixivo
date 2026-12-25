import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:drift_flutter/drift_flutter.dart';
import 'package:path_provider/path_provider.dart';

import '../core/config/app_data_mode.dart';
import '../core/config/demo_interactions.dart';
import '../features/manga/application/manga_translation_controller.dart';
import '../features/manga/data/demo_manga_translation.dart';
import '../features/manga/presentation/manga_text_layout.dart';
import '../features/settings/application/feedback_controller.dart';
import '../features/settings/data/demo_feedback.dart';
import '../features/artworks/application/global_tag_actions.dart';
import '../features/novels/data/demo_novel_repository.dart';
import '../core/images/image_cache_service.dart';
import '../core/images/pixiv_image_file_service.dart';
import '../core/images/image_cache_service_provider.dart';
import '../features/settings/application/image_source_controller.dart';
import '../core/network/api_session.dart';
import '../core/network/pixiv_connection_provider.dart';
import '../core/network/pixiv_hosts.dart';
import '../core/network/pixiv_api_client.dart';
import '../core/storage/app_database.dart';
import '../core/storage/drift_local_data_store.dart';
import '../features/artists/application/artist_providers.dart';
import '../features/artists/data/demo_artist_repository.dart';
import '../features/artists/data/remote_artist_repository.dart';
import '../features/artworks/application/artwork_providers.dart';
import '../features/artworks/application/artwork_account_scope.dart';
import '../features/artworks/data/demo_artwork_repository.dart';
import '../features/artworks/data/remote_artwork_repository.dart';
import '../features/artworks/data/snapshot_artwork_repository.dart';
import '../features/auth/application/auth_providers.dart';
import '../features/auth/application/auth_session_manager.dart';
import '../features/auth/data/secure_session_store.dart';
import '../features/auth/data/pixiv_auth_configuration.dart';
import '../features/auth/data/pixiv_auth_repository.dart';
import '../features/auth/data/pixiv_oauth_client.dart';
import '../features/auth/data/system_auth_browser.dart';
import '../features/auth/domain/auth_browser.dart';
import '../features/auth/domain/auth_repository.dart';
import '../features/auth/domain/session_store.dart';
import '../features/discover/application/discovery_providers.dart';
import '../features/discover/data/demo_discovery_repository.dart';
import '../features/discover/data/remote_discovery_repository.dart';
import '../features/history/application/history_controller.dart';
import '../features/history/application/local_storage_providers.dart';
import '../features/history/data/stored_history_repository.dart';
import '../features/settings/application/viewing_preferences.dart';
import '../features/settings/application/bookmark_preferences.dart';
import '../features/settings/data/shared_preferences_bookmark_preferences_repository.dart';
import '../features/settings/data/shared_preferences_viewing_preferences_repository.dart';
import 'download_providers.dart';
import '../features/comments/application/comment_providers.dart';
import '../features/comments/data/remote_comment_repository.dart';
import '../features/content_control/application/content_control_providers.dart';
import '../features/content_control/data/remote_account_content_repository.dart';
import '../features/content_control/data/remote_official_mute_repository.dart';
import '../features/content_control/application/official_mute_provider.dart';
import '../features/manga/application/manga_providers.dart';
import '../features/manga/data/remote_manga_repository.dart';
import '../features/ugoira/application/ugoira_controller.dart';
import '../features/ugoira/data/remote_ugoira_repository.dart';
import '../features/novels/application/novel_providers.dart';
import '../features/novels/data/remote_novel_repository.dart';
import '../features/settings/application/app_preferences_provider.dart';
import '../features/settings/data/app_preferences_repository.dart';
import '../features/settings/application/interaction_preferences_provider.dart';
import '../features/settings/data/interaction_platform.dart';
import '../features/spotlights/application/spotlight_providers.dart';
import '../features/spotlights/data/spotlight_repository.dart';

import 'package:connectivity_plus/connectivity_plus.dart';

export 'download_providers.dart' show nativeDownloadManagerOverride;

final appPreferencesOverride = appPreferencesRepositoryProvider.overrideWith(
  (ref) => StoredAppPreferences(),
);
final lastHomeOverride = lastHomeRepositoryProvider.overrideWith(
  (ref) => StoredLastHome(),
);
final interactionHapticsOverride = interactionHapticsProvider.overrideWithValue(
  const PlatformInteractionHaptics(),
);
final networkAccessOverride = networkAccessProvider.overrideWith((ref) async* {
  final connectivity = Connectivity();
  NetworkAccess map(List<ConnectivityResult> values) {
    if (values.contains(ConnectivityResult.mobile)) {
      return NetworkAccess.cellular;
    }
    if (values.contains(ConnectivityResult.wifi)) return NetworkAccess.wifi;
    if (values.contains(ConnectivityResult.ethernet)) {
      return NetworkAccess.other;
    }
    if (values.contains(ConnectivityResult.none)) return NetworkAccess.offline;
    return NetworkAccess.unknown;
  }

  try {
    yield map(await connectivity.checkConnectivity());
    await for (final values in connectivity.onConnectivityChanged) {
      yield map(values);
    }
  } catch (_) {
    yield NetworkAccess.unknown;
  }
});

final imageCacheOverride = imageCacheServiceProvider.overrideWith((ref) {
  final scope = ref.watch(artworkAccountScopeProvider);
  final plan = ref.watch(imageRoutePlanProvider);
  final retry = ref.watch(demoInteractionsProvider)
      ? 0
      : ref.watch(
          imageSourceControllerProvider.select((s) => s.retryGeneration),
        );
  final sourceScope = ref.watch(imageSourceScopeProvider);
  if (plan == null) return null;
  final sourceController = ref.read(imageSourceControllerProvider.notifier);
  final service = ImageCacheService(
    accountScope: scope.accountScope,
    accountEpoch: scope.accountEpoch,
    sourceRevision: '${plan.cacheIdentity}:$retry',
    fileService: PixivImageFileService(
      adapter: ref.watch(pixivConnectionProvider).createAdapter(),
      allowedHosts: PixivHosts.images,
      routePlan: plan,
      resolveRequest: sourceController.readRequest,
      onRouteResult: (result) =>
          sourceController.report(plan, sourceScope, result),
    ),
  );
  ref.onDispose(() {
    unawaited(service.dispose().catchError((Object _) {}));
  });
  return service;
});

final viewingPreferencesOverride = viewingPreferencesRepositoryProvider
    .overrideWith((ref) => SharedPreferencesViewingPreferencesRepository());

final bookmarkPreferencesOverride = bookmarkPreferencesRepositoryProvider
    .overrideWith((ref) => SharedPreferencesBookmarkPreferencesRepository());

final persistentLocalDataOverride = localDataStoreProvider.overrideWith((ref) {
  final downloads = ref.watch(downloadLifecycleProvider);
  return DriftLocalDataStore(
    AppDatabase(
      driftDatabase(
        name: 'pixivo_local',
        native: DriftNativeOptions(
          databaseDirectory: getApplicationSupportDirectory,
        ),
      ),
    ),
    beforeClose: downloads.close,
  );
});

final historyRepositoryOverride = historyRepositoryProvider.overrideWith(
  (ref) =>
      StoredHistoryRepository(storage: ref.watch(localStorageSessionProvider)),
);

final Provider<DemoArtistRepository> demoArtistRepositoryProvider = Provider(
  (ref) => DemoArtistRepository(
    sampleRelations: ref.watch(demoInteractionsProvider),
    accountScope: 'demo-viewer',
    publicBookmarkCount: () =>
        ref.read(demoArtworkRepositoryProvider).publicBookmarkCount,
  ),
);

final Provider<DemoArtworkRepository> demoArtworkRepositoryProvider = Provider(
  (ref) => DemoArtworkRepository(
    pageSize: 4,
    sampleTags: ref.watch(demoInteractionsProvider),
    accountScope: 'demo-viewer',
    follows: (id, visibility) =>
        ref.read(demoArtistRepositoryProvider).isFollowing(id, visibility),
  ),
);

final demoInteractionOverrides = [
  enableDemoInteractionsProvider.overrideWithValue(true),
  mangaTranslationEngineProvider.overrideWith(
    (ref) =>
        ref.watch(demoInteractionsProvider) ? DemoMangaTranslation() : null,
  ),
  mangaTypesetterProvider.overrideWith(
    (ref) =>
        MangaTypesetter(verticalEnabled: ref.watch(demoInteractionsProvider)),
  ),
  feedbackRepositoryProvider.overrideWith(
    (ref) =>
        ref.watch(demoInteractionsProvider) ? DemoFeedbackRepository() : null,
  ),
  feedbackSamplePickersProvider.overrideWith(
    (ref) => ref.watch(demoInteractionsProvider)
        ? DemoFeedbackPicker.catalog
        : const {},
  ),
  feedbackEnvironmentReaderProvider.overrideWith(
    (ref) =>
        ref.watch(demoInteractionsProvider) ? DemoFeedbackEnvironment() : null,
  ),
  demoTagEditorProvider(
    TagCollection.artworks,
  ).overrideWith((ref) => ref.watch(demoArtworkRepositoryProvider).tagEditor),
  demoTagEditorProvider(TagCollection.novels).overrideWith((ref) {
    final novels = ref.watch(novelRepositoryProvider);
    return novels is DemoNovelRepository ? novels.tagEditor : null;
  }),
];

final artworkRepositoryOverride = artworkRepositoryProvider.overrideWith(
  (ref) => SnapshotArtworkRepository(
    source: ref.watch(demoArtworkRepositoryProvider),
    storage: ref.watch(localStorageSessionProvider),
  ),
);

final artistRepositoryOverride = artistRepositoryProvider.overrideWith(
  (ref) => ref.watch(demoArtistRepositoryProvider),
);

final demoCurrentUserIdOverride = currentUserIdProvider.overrideWithValue(
  'demo-viewer',
);

final discoveryRepositoryOverride = discoveryRepositoryProvider.overrideWith(
  (ref) => DemoDiscoveryRepository(),
);

final apiSessionSourceProvider = Provider<ApiSessionSource>(
  (ref) => throw StateError('An API session source must be injected.'),
);

/// The platform authorization adapter is supplied after its flow is verified.
/// Tests inject a synthetic repository and an in-memory store at this boundary.
final authRepositoryProvider = Provider<AuthRepository>(
  (ref) => throw StateError('An authentication repository must be injected.'),
);

final pixivAuthConfigurationProvider = Provider<PixivAuthConfiguration>(
  (ref) => const PixivAuthConfiguration(
    clientId: String.fromEnvironment('PIXIV_CLIENT_ID'),
    clientSecret: String.fromEnvironment('PIXIV_CLIENT_SECRET'),
    userAgent: String.fromEnvironment(
      'PIXIV_USER_AGENT',
      defaultValue: 'Pixivo/1.0.0',
    ),
  ),
);

final authBrowserProvider = Provider<AuthBrowser>((ref) {
  final browser = SystemAuthBrowser();
  ref.onDispose(browser.dispose);
  return browser;
});

final pixivOAuthClientProvider = Provider<PixivOAuthClient>((ref) {
  final client = PixivOAuthClient(
    configuration: ref.watch(pixivAuthConfigurationProvider),
    adapter: ref.watch(pixivConnectionProvider).createAdapter(),
  );
  ref.onDispose(client.close);
  return client;
});

final onlineAuthRepositoryOverride = authRepositoryProvider.overrideWith((ref) {
  final repository = PixivAuthRepository(
    configuration: ref.watch(pixivAuthConfigurationProvider),
    browser: ref.watch(authBrowserProvider),
    client: ref.watch(pixivOAuthClientProvider),
    authorizationSupported:
        !kIsWeb &&
        ref.watch(pixivConnectionProvider).mode !=
            PixivConnectionMode.invalidProxy &&
        (defaultTargetPlatform == TargetPlatform.android ||
            defaultTargetPlatform == TargetPlatform.iOS),
  );
  ref.onDispose(repository.dispose);
  return repository;
});

final sessionStoreProvider = Provider<SessionStore>(
  (ref) => SecureSessionStore(),
);

final authSessionManagerOverride = authSessionManagerProvider.overrideWith((
  ref,
) {
  final manager = AuthSessionManager(
    repository: ref.watch(authRepositoryProvider),
    store: ref.watch(sessionStoreProvider),
  );
  if (kDebugMode) {
    // A failed authorization can publish more than once while cleaning up.
    // Keep the intervening null so a later attempt can report the same code.
    final diagnostics = manager.changes
        .map((state) => state.authFailureCode)
        .distinct()
        .listen((code) {
          if (code != null) debugPrint('[PixivoAuth] $code');
        });
    ref.onDispose(() => unawaited(diagnostics.cancel()));
  }
  ref.onDispose(manager.dispose);
  return manager;
});

final authenticatedApiSessionOverride = apiSessionSourceProvider.overrideWith(
  (ref) =>
      ref.watch(authSessionManagerProvider) ??
      (throw StateError('An authentication manager must be injected.')),
);

final authenticatedArtworkScopeOverride = artworkAccountScopeProvider
    .overrideWith((ref) {
      final scope = ref.watch(
        authStateProvider.select(
          (state) => (state.accountScope, state.accountEpoch),
        ),
      );
      return ArtworkAccountScope(
        accountScope: scope.$1,
        accountEpoch: scope.$2,
      );
    });

final pixivApiClientProvider = Provider<PixivApiClient>((ref) {
  final configuration = ref.watch(pixivAuthConfigurationProvider);
  final language = ref.watch(
    appPreferencesProvider.select((s) => s.value.acceptLanguage),
  );
  final client = PixivApiClient(
    sessions: ref.watch(apiSessionSourceProvider),
    adapter: ref.watch(pixivConnectionProvider).createAdapter(),
    compatibilityHeaders: {
      'Accept-Language': ?language,
      if (configuration.isConfigured) 'User-Agent': configuration.userAgent,
    },
  );
  ref.onDispose(client.close);
  return client;
});

/// Selected by an online composition after its session source is available.
final remoteArtworkRepositoryOverride = artworkRepositoryProvider.overrideWith(
  (ref) => SnapshotArtworkRepository(
    source: RemoteArtworkRepository(client: ref.watch(pixivApiClientProvider)),
    storage: ref.watch(localStorageSessionProvider),
  ),
);

final remoteDiscoveryRepositoryOverride = discoveryRepositoryProvider
    .overrideWith(
      (ref) =>
          RemoteDiscoveryRepository(client: ref.watch(pixivApiClientProvider)),
    );

final remoteArtistRepositoryOverride = artistRepositoryProvider.overrideWith(
  (ref) => RemoteArtistRepository(client: ref.watch(pixivApiClientProvider)),
);

final remoteCommentRepositoryOverride = commentRepositoryProvider.overrideWith(
  (ref) => RemoteCommentRepository(client: ref.watch(pixivApiClientProvider)),
);

final remoteAccountContentOverride = accountContentRepositoryProvider
    .overrideWith(
      (ref) =>
          RemoteAccountContentRepository(ref.watch(pixivApiClientProvider)),
    );

final remoteOfficialMuteOverride = officialMuteRepositoryProvider.overrideWith(
  (ref) => RemoteOfficialMuteRepository(ref.watch(pixivApiClientProvider)),
);

final remoteMangaRepositoryOverride = mangaRepositoryProvider.overrideWith(
  (ref) => RemoteMangaRepository(ref.watch(pixivApiClientProvider)),
);

final remoteNovelRepositoryOverride = novelRepositoryProvider.overrideWith(
  (ref) => RemoteNovelRepository(ref.watch(pixivApiClientProvider)),
);

final remoteUgoiraRepositoryOverride = ugoiraRepositoryProvider.overrideWith((
  ref,
) {
  final repository = RemoteUgoiraRepository(ref.watch(pixivApiClientProvider));
  ref.onDispose(repository.close);
  return repository;
});

/// Shared by the normal entry point and synthetic online composition tests.
final onlineAppOverrides = [
  spotlightRepositoryProvider.overrideWith(
    (ref) => RemoteSpotlightRepository(ref.watch(pixivApiClientProvider)),
  ),
  appDataModeProvider.overrideWithValue(AppDataMode.online),
  onlineAuthRepositoryOverride,
  authSessionManagerOverride,
  authenticatedApiSessionOverride,
  authenticatedArtworkScopeOverride,
  historyRepositoryOverride,
  remoteArtworkRepositoryOverride,
  remoteDiscoveryRepositoryOverride,
  remoteArtistRepositoryOverride,
  remoteCommentRepositoryOverride,
  remoteAccountContentOverride,
  remoteOfficialMuteOverride,
  remoteMangaRepositoryOverride,
  remoteNovelRepositoryOverride,
  remoteUgoiraRepositoryOverride,
];

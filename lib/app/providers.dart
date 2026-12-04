import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/config/app_data_mode.dart';
import '../core/images/image_cache_service.dart';
import '../core/images/image_cache_service_provider.dart';
import '../core/network/api_session.dart';
import '../core/network/pixiv_api_client.dart';
import '../features/artworks/application/artwork_providers.dart';
import '../features/artworks/application/artwork_account_scope.dart';
import '../features/artworks/data/demo_artwork_repository.dart';
import '../features/artworks/data/remote_artwork_repository.dart';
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
import '../features/settings/application/viewing_preferences.dart';
import '../features/settings/data/shared_preferences_viewing_preferences_repository.dart';

final imageCacheOverride = imageCacheServiceProvider.overrideWith((ref) {
  final scope = ref.watch(artworkAccountScopeProvider);
  final service = ImageCacheService(
    accountScope: scope.accountScope,
    accountEpoch: scope.accountEpoch,
  );
  ref.onDispose(() {
    unawaited(service.dispose().catchError((Object _) {}));
  });
  return service;
});

final viewingPreferencesOverride = viewingPreferencesRepositoryProvider
    .overrideWith((ref) => SharedPreferencesViewingPreferencesRepository());

final artworkRepositoryOverride = artworkRepositoryProvider.overrideWith(
  (ref) => DemoArtworkRepository(pageSize: 4),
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
  final client = PixivApiClient(
    sessions: ref.watch(apiSessionSourceProvider),
    compatibilityHeaders: {
      if (configuration.isConfigured) 'User-Agent': configuration.userAgent,
    },
  );
  ref.onDispose(client.close);
  return client;
});

/// Selected by an online composition after its session source is available.
final remoteArtworkRepositoryOverride = artworkRepositoryProvider.overrideWith(
  (ref) => RemoteArtworkRepository(client: ref.watch(pixivApiClientProvider)),
);

final remoteDiscoveryRepositoryOverride = discoveryRepositoryProvider
    .overrideWith(
      (ref) =>
          RemoteDiscoveryRepository(client: ref.watch(pixivApiClientProvider)),
    );

/// Shared by the normal entry point and synthetic online composition tests.
final onlineAppOverrides = [
  appDataModeProvider.overrideWithValue(AppDataMode.online),
  onlineAuthRepositoryOverride,
  authSessionManagerOverride,
  authenticatedApiSessionOverride,
  authenticatedArtworkScopeOverride,
  remoteArtworkRepositoryOverride,
  remoteDiscoveryRepositoryOverride,
];

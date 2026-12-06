import '../features/settings/application/about_providers.dart';
import '../features/settings/data/github_release_repository.dart';
import '../features/settings/data/platform_app_info.dart';
import '../features/settings/data/platform_settings_links.dart';
import '../features/settings/application/background_privacy_provider.dart';
import '../features/settings/data/platform_background_privacy.dart';
import '../features/settings/application/image_probe_controller.dart';
import '../features/settings/data/platform_probe_network.dart';
import '../features/settings/data/public_image_probe_transport.dart';
import '../features/settings/application/image_source_controller.dart';
import '../features/settings/data/public_image_source_repository.dart';
import '../features/settings/application/image_source_editor_controller.dart';
import '../features/settings/data/public_custom_image_test_transport.dart';
import '../features/artworks/application/artwork_account_scope.dart';

/// Native/remote choices live at composition, never in settings application.
final settingsPlatformOverrides = [
  imageSourceSelectionRepositoryProvider.overrideWith(
    (_) => StoredPublicImageSources(),
  ),
  customImageTestTransportProvider.overrideWith(
    (_) => PublicCustomImageTestTransport(),
  ),
  imageSourceScopeProvider.overrideWith(
    (ref) => ref.watch(artworkAccountScopeProvider),
  ),
  imageProbeTransportProvider.overrideWith((_) => PublicImageProbeTransport()),
  imageProbeNetworkProvider.overrideWith((_) => platformProbeNetwork()),
  backgroundPrivacyAdapterProvider.overrideWith(
    (ref) => PlatformBackgroundPrivacy(),
  ),
  appInfoReaderProvider.overrideWith((ref) => PlatformAppInfo()),
  releaseRepositoryProvider.overrideWith((ref) {
    final repository = GithubReleaseRepository();
    ref.onDispose(repository.close);
    return repository;
  }),
  externalLinkLauncherProvider.overrideWithValue(openPlatformSettingsLink),
];

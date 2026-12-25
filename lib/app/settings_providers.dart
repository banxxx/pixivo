import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/config/demo_interactions.dart';
import '../core/images/image_source.dart';
import '../core/network/pixiv_connection_provider.dart';
import '../features/settings/application/service_probe_providers.dart';
import '../features/settings/data/pixiv_service_connection_probe.dart';
import '../features/settings/data/demo_image_sources.dart';
import '../features/settings/domain/image_source_probe.dart';
import '../features/settings/domain/image_source_editor.dart';
import '../features/translation/data/demo_translation_service.dart';
import '../features/settings/application/about_providers.dart';
import '../features/translation/application/translation_controller.dart';
import '../features/translation/data/secure_translation_repository.dart';
import '../features/translation/data/chat_completions_gateway.dart';
import '../features/settings/application/feedback_controller.dart';
import '../features/settings/application/license_providers.dart';
import '../features/settings/data/bundled_app_licenses.dart';
import '../features/settings/data/platform_feedback_environment.dart';
import '../features/settings/data/github_release_repository.dart';
import '../features/settings/data/platform_app_info.dart';
import '../features/settings/data/platform_settings_links.dart';
import '../features/settings/application/background_privacy_provider.dart';
import '../features/settings/data/platform_background_privacy.dart';
import '../features/settings/application/image_probe_controller.dart';
import '../features/settings/data/platform_probe_network.dart';
import '../features/settings/data/public_image_probe_transport.dart';
import '../features/settings/application/image_source_controller.dart';
import '../features/settings/data/secure_image_source_repository.dart';
import '../features/settings/application/image_source_editor_controller.dart';
import '../features/settings/data/public_custom_image_test_transport.dart';
import '../features/artworks/application/artwork_account_scope.dart';

final platformFeedbackEnvironmentOverride = feedbackEnvironmentReaderProvider
    .overrideWith(
      (ref) => PlatformFeedbackEnvironment(ref.watch(appInfoReaderProvider)),
    );

/// Native/remote choices live at composition, never in settings application.
final _demoMirrors = Provider(
  (ref) => ref.watch(demoInteractionsProvider) ? DemoImageSources() : null,
);
final _demoTranslation = Provider(
  (ref) =>
      ref.watch(demoInteractionsProvider) ? DemoTranslationService() : null,
);
final demoSettingsOverrides = [
  translationRepositoryProvider.overrideWith(
    (ref) => ref.watch(_demoTranslation),
  ),
  translationGatewayProvider.overrideWith((ref) => ref.watch(_demoTranslation)),
  imageSourceSelectionRepositoryProvider.overrideWith(
    (ref) => ref.watch(_demoMirrors),
  ),
  imageSourceBaseRegistryProvider.overrideWith(
    (ref) => ref.watch(_demoMirrors) == null
        ? ImageSourceRegistry.official()
        : DemoImageSources.registry,
  ),
  imageProbeCatalogProvider.overrideWith(
    (ref) => ref.watch(_demoMirrors) == null
        ? ImageProbeCatalog(revision: 'unconfigured')
        : DemoImageSources.catalog,
  ),
  imageProbeTransportProvider.overrideWith((ref) => ref.watch(_demoMirrors)),
  imageProbeNetworkProvider.overrideWith(
    (ref) => Stream.value(
      ref.watch(_demoMirrors) == null
          ? const ProbeNetwork()
          : const ProbeNetwork(
              connection: ProbeConnection.wifi,
              metered: false,
            ),
    ),
  ),
  customImageFixturesProvider.overrideWith(
    (ref) => ref.watch(_demoMirrors) == null
        ? CustomImageFixtures(revision: 'unconfigured')
        : DemoImageSources.fixtures,
  ),
  customImageTestTransportProvider.overrideWith(
    (ref) => ref.watch(_demoMirrors),
  ),
  // Never let a simulated selection become a cache or download transport.
  imageRoutePlanProvider.overrideWith(
    (ref) => ImageRoutePlan(
      ImageSourceRegistry.official(),
      const ImageSourceSelection(),
    ),
  ),
];

final onlineSettingsOverrides = [
  serviceProbeProvider.overrideWith(
    (ref) => PixivServiceConnectionProbe(ref.watch(pixivConnectionProvider)),
  ),
  translationRepositoryProvider.overrideWith(
    (_) => SecureTranslationRepository(),
  ),
  translationGatewayProvider.overrideWith((ref) {
    final transport = TranslationDioTransport();
    ref.onDispose(transport.close);
    return ChatCompletionsGateway(transport.send);
  }),
  imageSourceSelectionRepositoryProvider.overrideWith(
    (_) => SecureImageSourceRepository(),
  ),
  customImageTestTransportProvider.overrideWith(
    (_) => PublicCustomImageTestTransport(),
  ),
  imageProbeTransportProvider.overrideWith((_) => PublicImageProbeTransport()),
  imageProbeNetworkProvider.overrideWith((_) => platformProbeNetwork()),
];
final settingsPlatformOverrides = [
  appLicenseReaderProvider.overrideWith((ref) => BundledAppLicenseReader()),
  imageSourceScopeProvider.overrideWith(
    (ref) => ref.watch(artworkAccountScopeProvider),
  ),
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

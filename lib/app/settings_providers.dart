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

/// Native/remote choices live at composition, never in settings application.
final settingsPlatformOverrides = [
  translationRepositoryProvider.overrideWith(
    (_) => SecureTranslationRepository(),
  ),
  translationGatewayProvider.overrideWith((ref) {
    final transport = TranslationDioTransport();
    ref.onDispose(transport.close);
    return ChatCompletionsGateway(transport.send);
  }),
  appLicenseReaderProvider.overrideWith((ref) => BundledAppLicenseReader()),
  feedbackEnvironmentReaderProvider.overrideWith(
    (ref) => PlatformFeedbackEnvironment(ref.watch(appInfoReaderProvider)),
  ),
  imageSourceSelectionRepositoryProvider.overrideWith(
    (_) => SecureImageSourceRepository(),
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

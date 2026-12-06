import '../features/settings/application/about_providers.dart';
import '../features/settings/data/github_release_repository.dart';
import '../features/settings/data/platform_app_info.dart';
import '../features/settings/data/platform_settings_links.dart';

/// Native/remote choices live at composition, never in settings application.
final settingsPlatformOverrides = [
  appInfoReaderProvider.overrideWith((ref) => PlatformAppInfo()),
  releaseRepositoryProvider.overrideWith((ref) {
    final repository = GithubReleaseRepository();
    ref.onDispose(repository.close);
    return repository;
  }),
  externalLinkLauncherProvider.overrideWithValue(openPlatformSettingsLink),
];

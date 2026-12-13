import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'app/app.dart';
import 'app/providers.dart';
import 'app/settings_providers.dart';
import 'app/tag_providers.dart';
import 'app/comment_providers.dart';
import 'app/artwork_action_providers.dart';

void main() {
  const mode = String.fromEnvironment('PIXIVO_DATA_MODE', defaultValue: 'demo');
  if (mode != 'demo' && mode != 'online') {
    throw StateError('PIXIVO_DATA_MODE must be demo or online.');
  }
  runApp(
    ProviderScope(
      overrides: [
        ...settingsPlatformOverrides,
        ...tagPlatformOverrides,
        ...commentPlatformOverrides,
        ...artworkActionPlatformOverrides,
        if (mode == 'online') ...[
          ...onlineSettingsOverrides,
          platformFeedbackEnvironmentOverride,
          ...onlineAppOverrides,
        ] else ...[
          ...demoInteractionOverrides,
          ...demoSettingsOverrides,
          artworkRepositoryOverride,
          discoveryRepositoryOverride,
          artistRepositoryOverride,
          demoCurrentUserIdOverride,
          historyRepositoryOverride,
        ],
        persistentLocalDataOverride,
        nativeDownloadManagerOverride,
        imageCacheOverride,
        viewingPreferencesOverride,
        bookmarkPreferencesOverride,
        appPreferencesOverride,
        lastHomeOverride,
        interactionHapticsOverride,
        networkAccessOverride,
      ],
      child: const PixivoApp(),
    ),
  );
}

import '../features/tags/application/tag_providers.dart';
import '../features/tags/data/platform_tag_actions.dart';

final tagPlatformOverrides = [
  tagActionsProvider.overrideWith((ref) => PlatformTagActions()),
];

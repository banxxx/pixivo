import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/platform_official_content_actions.dart';
import '../domain/official_content_actions.dart';

final officialContentActionsProvider = Provider<OfficialContentActions>(
  (ref) => PlatformOfficialContentActions(),
);

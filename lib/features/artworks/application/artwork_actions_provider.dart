import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/artwork_link_actions.dart';
import '../domain/artwork_share_image_actions.dart';

final artworkLinkActionsProvider = Provider<ArtworkLinkActions?>((ref) => null);

final artworkShareImageActionsProvider = Provider<ArtworkShareImageActions?>(
  (ref) => null,
);

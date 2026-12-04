import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'image_cache_service.dart';

/// The app supplies the scoped disk cache. Asset-only previews need none.
final imageCacheServiceProvider = Provider<ImageCacheService?>((ref) => null);

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'image_cache_service.dart';

/// The app supplies the scoped disk cache. Asset-only previews need none.
final imageCacheServiceProvider = Provider<ImageCacheService?>((ref) => null);

final clearImageCacheProvider = Provider<Future<void> Function()>((ref) {
  return () async {
    final service = ref.read(imageCacheServiceProvider);
    if (service == null) return;
    try {
      await service.dispose();
    } finally {
      if (ref.mounted &&
          identical(service, ref.read(imageCacheServiceProvider))) {
        ref.invalidate(imageCacheServiceProvider);
      }
    }
  };
});

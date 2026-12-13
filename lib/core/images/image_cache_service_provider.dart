import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'image_cache_service.dart';

/// The app supplies the scoped disk cache. Asset-only previews need none.
final imageCacheServiceProvider = Provider<ImageCacheService?>((ref) => null);

/// Identifies the normal service replacement caused by a captured clear action.
/// Consumers must still reject unrelated service or action replacements.
final imageCacheResetProvider =
    NotifierProvider<ImageCacheResetController, ImageCacheReset?>(
      ImageCacheResetController.new,
    );

class ImageCacheReset {
  ImageCacheReset(this.action);
  final Future<void> Function() action;
}

class ImageCacheResetController extends Notifier<ImageCacheReset?> {
  @override
  ImageCacheReset? build() => null;
  void record(Future<void> Function() action) =>
      state = ImageCacheReset(action);
}

final clearImageCacheProvider = Provider<Future<void> Function()>((ref) {
  // Bind the operation before any asynchronous confirmation or account switch.
  final service = ref.watch(imageCacheServiceProvider);
  Future<void> clear() async {
    if (service == null) return;
    try {
      await service.dispose();
    } finally {
      if (ref.mounted &&
          identical(service, ref.read(imageCacheServiceProvider))) {
        ref.read(imageCacheResetProvider.notifier).record(clear);
        ref.invalidate(imageCacheServiceProvider);
      }
    }
  }

  return clear;
});

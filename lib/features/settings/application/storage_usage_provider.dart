import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/images/image_cache_service_provider.dart';
import '../../artworks/application/artwork_account_scope.dart';

/// Only current account-generation cache files are counted. No global scan.
final imageCacheUsageProvider = FutureProvider.autoDispose<int>((ref) async {
  ref.watch(artworkAccountScopeProvider);
  final service = ref.watch(imageCacheServiceProvider);
  return service == null ? 0 : service.diskUsageBytes();
});

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/images/image_cache_service_provider.dart';
import '../application/download_action_scope.dart';

/// Remove only this stale modal, never an unrelated route above it.
class DownloadScopeGuard extends ConsumerWidget {
  const DownloadScopeGuard({
    required this.scope,
    required this.child,
    this.guardCache = false,
    this.cacheIdentity,
    super.key,
  });
  final Object scope;
  final bool guardCache;
  final Object? cacheIdentity;
  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final current = ref.watch(downloadActionScopeProvider);
    final cache = guardCache ? ref.watch(imageCacheServiceProvider) : null;
    if (current != scope || (guardCache && !identical(cache, cacheIdentity))) {
      final route = ModalRoute.of(context);
      final navigator = Navigator.of(context);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (context.mounted && route != null && route.isActive) {
          navigator.removeRoute(route);
        }
      });
      return const SizedBox.shrink();
    }
    return child;
  }
}

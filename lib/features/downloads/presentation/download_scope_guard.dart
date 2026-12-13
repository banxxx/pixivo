import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/images/image_cache_service_provider.dart';
import '../application/download_action_scope.dart';
import '../application/download_controller.dart';

/// Remove only this stale modal, never an unrelated route above it.
class DownloadScopeGuard extends ConsumerStatefulWidget {
  const DownloadScopeGuard({
    required this.scope,
    required this.child,
    this.guardCache = false,
    this.cacheIdentity,
    this.expireOnCover = false,
    this.isValid,
    super.key,
  });
  final Object scope;
  final bool guardCache;
  final Object? cacheIdentity;
  final bool expireOnCover;
  final bool Function()? isValid;
  final Widget child;
  @override
  ConsumerState<DownloadScopeGuard> createState() => _GuardState();
}

class _GuardState extends ConsumerState<DownloadScopeGuard>
    with WidgetsBindingObserver {
  bool _expired = false, _wasCurrent = false, _removalScheduled = false;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (widget.expireOnCover && state != AppLifecycleState.resumed) {
      setState(() => _expired = true);
    }
  }

  void _remove() {
    if (_removalScheduled) return;
    _removalScheduled = true;
    final route = ModalRoute.of(context), navigator = Navigator.of(context);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && route != null && route.isActive) {
        navigator.removeRoute(route);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final current = ref.watch(downloadActionScopeProvider);
    final cache = widget.guardCache
        ? ref.watch(imageCacheServiceProvider)
        : null;
    if (widget.guardCache) ref.watch(clearImageCacheProvider);
    if (widget.isValid != null) ref.watch(downloadControllerProvider);
    final onTop = ModalRoute.isCurrentOf(context) ?? true;
    if (widget.expireOnCover && _wasCurrent && !onTop) _expired = true;
    _wasCurrent = onTop;
    if (_expired ||
        current != widget.scope ||
        (widget.guardCache && !identical(cache, widget.cacheIdentity)) ||
        !(widget.isValid?.call() ?? true)) {
      _remove();
      return const SizedBox.shrink();
    }
    return widget.child;
  }
}

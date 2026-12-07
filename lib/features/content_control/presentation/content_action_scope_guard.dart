import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../application/content_action_scope.dart';

void closeContentActionRoute(BuildContext context) {
  final route = ModalRoute.of(context), navigator = Navigator.of(context);
  WidgetsBinding.instance.addPostFrameCallback((_) {
    if (context.mounted && route?.isActive == true) {
      navigator.removeRoute(route!);
    }
  });
}

class ContentActionScopeGuard extends ConsumerWidget {
  const ContentActionScopeGuard({
    required this.child,
    this.sensitive = false,
    super.key,
  });
  final Widget child;
  final bool sensitive;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.listen(
      sensitive ? sensitiveContentScopeProvider : contentActionScopeProvider,
      (_, _) => closeContentActionRoute(context),
    );
    return child;
  }
}

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../application/interaction_preferences_provider.dart';

class InteractionFeedbackHost extends ConsumerWidget {
  const InteractionFeedbackHost({required this.child, super.key});
  final Widget child;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.listen(bookmarkFeedbackProvider, (old, next) {
      if (next <= (old ?? 0)) return;
      final messenger = ScaffoldMessenger.maybeOf(context);
      messenger?.hideCurrentSnackBar();
      messenger?.showSnackBar(
        SnackBar(content: Text(context.l10n.interactionSaved)),
      );
    });
    return child;
  }
}

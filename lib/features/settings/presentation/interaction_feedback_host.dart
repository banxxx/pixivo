import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../application/interaction_preferences_provider.dart';
import '../../artworks/domain/bookmark_visibility.dart';
import '../../../shared/widgets/app_glyph.dart';

class InteractionFeedbackHost extends ConsumerWidget {
  const InteractionFeedbackHost({required this.child, super.key});
  final Widget child;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.listen(bookmarkFeedbackProvider, (old, next) {
      if (next <= (old ?? 0)) return;
      final messenger = ScaffoldMessenger.maybeOf(context);
      messenger?.clearSnackBars();
      final visibility = ref
          .read(bookmarkFeedbackProvider.notifier)
          .lastVisibility;
      messenger?.showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          showCloseIcon: true,
          closeIconColor: Colors.white,
          backgroundColor: const Color(0xFF21242F),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          content: Row(
            children: [
              const AppGlyphIcon(
                AppGlyph.circleCheck,
                size: 17,
                color: Color(0xFF4ED4AE),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  switch (visibility) {
                    BookmarkVisibility.public => context.l10n.detailPublicSaved,
                    BookmarkVisibility.private =>
                      context.l10n.detailPrivateSaved,
                    null => context.l10n.interactionSaved,
                  },
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 10,
                    height: 1.4,
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    });
    return child;
  }
}

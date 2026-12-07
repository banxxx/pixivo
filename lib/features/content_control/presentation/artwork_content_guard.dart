import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../artworks/domain/artwork.dart';
import '../application/content_control_providers.dart';
import 'artwork_sensitive_dialog.dart';

/// Never builds the image/gallery subtree until the policy permits it.
class ArtworkContentGuard extends ConsumerWidget {
  const ArtworkContentGuard({
    required this.artwork,
    required this.child,
    this.compact = false,
    super.key,
  });
  final Artwork artwork;
  final Widget child;
  final bool compact;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final gate = ref.watch(artworkContentGateProvider(artwork));
    if (gate == null) return child;
    final message = switch (gate) {
      ArtworkContentGate.restoring => context.l10n.artworkContentGuardChildren,
      ArtworkContentGate.restoreFailed =>
        context.l10n.artworkContentGuardChildren2,
      ArtworkContentGate.localRule => context.l10n.artworkContentGuardChildren3,
      ArtworkContentGate.ai => context.l10n.artworkContentGuardChildren4,
      ArtworkContentGate.sensitive => context.l10n.artworkContentGuardChildren5,
      ArtworkContentGate.restricted =>
        context.l10n.artworkContentGuardChildren6,
      ArtworkContentGate.muted => context.l10n.artworkContentGuardChildren7,
    };
    if (compact) {
      // A tiny preview has no space for the full explanation or reveal action.
      // Keep the image subtree absent; the containing row still opens its page.
      return Semantics(
        label: message,
        image: true,
        child: ColoredBox(
          color: Theme.of(context).colorScheme.surfaceContainerHighest,
          child: const Center(
            child: Icon(Icons.visibility_off_outlined, size: 18),
          ),
        ),
      );
    }
    final canReveal =
        gate == ArtworkContentGate.localRule ||
        gate == ArtworkContentGate.ai ||
        gate == ArtworkContentGate.sensitive;
    return ColoredBox(
      color: Theme.of(context).colorScheme.surfaceContainerHighest,
      child: Center(
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  message,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.onSurface,
                  ),
                ),
                if (canReveal)
                  TextButton(
                    key: ValueKey('content-reveal-${artwork.id}'),
                    onPressed: () {
                      if (gate == ArtworkContentGate.sensitive) {
                        showSensitiveArtworkDialog(context, ref, artwork);
                      } else {
                        ref
                            .read(contentControlsProvider.notifier)
                            .reveal(artwork.id);
                      }
                    },
                    child: Text(context.l10n.artworkContentGuardChild),
                  ),
                if (gate == ArtworkContentGate.restoreFailed)
                  TextButton(
                    onPressed: () => ref.invalidate(contentControlsProvider),
                    child: Text(context.l10n.reload),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

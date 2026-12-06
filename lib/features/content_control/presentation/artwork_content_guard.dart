import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../artworks/domain/artwork.dart';
import '../application/content_control_providers.dart';

/// Never builds the image/gallery subtree until the policy permits it.
class ArtworkContentGuard extends ConsumerWidget {
  const ArtworkContentGuard({
    required this.artwork,
    required this.child,
    super.key,
  });
  final Artwork artwork;
  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final gate = ref.watch(artworkContentGateProvider(artwork));
    if (gate == null) return child;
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
                  switch (gate) {
                    ArtworkContentGate.restoring =>
                      context.l10n.artworkContentGuardChildren,
                    ArtworkContentGate.restoreFailed =>
                      context.l10n.artworkContentGuardChildren2,
                    ArtworkContentGate.localRule =>
                      context.l10n.artworkContentGuardChildren3,
                    ArtworkContentGate.ai =>
                      context.l10n.artworkContentGuardChildren4,
                    ArtworkContentGate.sensitive =>
                      context.l10n.artworkContentGuardChildren5,
                    ArtworkContentGate.restricted =>
                      context.l10n.artworkContentGuardChildren6,
                    ArtworkContentGate.muted =>
                      context.l10n.artworkContentGuardChildren7,
                  },
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.onSurface,
                  ),
                ),
                if (canReveal)
                  TextButton(
                    key: ValueKey('content-reveal-${artwork.id}'),
                    onPressed: () => ref
                        .read(contentControlsProvider.notifier)
                        .reveal(artwork.id),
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

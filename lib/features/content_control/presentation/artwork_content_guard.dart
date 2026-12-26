import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../../shared/widgets/app_glyph.dart';
import '../../artworks/domain/artwork.dart';
import '../application/content_control_providers.dart';
import '../application/content_action_scope.dart';
import 'artwork_sensitive_dialog.dart';

/// Never builds the image/gallery subtree until the policy permits it.
class ArtworkContentGuard extends ConsumerWidget {
  const ArtworkContentGuard({
    required this.artwork,
    required this.child,
    this.compact = false,
    this.cardStyle = false,
    this.allowReveal = true,
    super.key,
  });
  final Artwork artwork;
  final Widget child;
  final bool compact;
  final bool cardStyle;
  final bool allowReveal;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final gate = ref.watch(artworkContentGateProvider(artwork));
    if (gate == null) return child;
    final scope = ref.watch(contentRevealScopeProvider);
    final colors = Theme.of(context).colorScheme;
    final message = switch (gate) {
      ArtworkContentGate.restoring => context.l10n.artworkContentGuardChildren,
      ArtworkContentGate.restoreFailed =>
        context.l10n.artworkContentGuardChildren2,
      ArtworkContentGate.localRule => context.l10n.artworkContentGuardChildren3,
      ArtworkContentGate.ai => context.l10n.artworkContentGuardChildren4,
      ArtworkContentGate.sensitive => context.l10n.artworkContentGuardChildren5,
      ArtworkContentGate.restricted =>
        context.l10n.artworkContentGuardChildren6,
      ArtworkContentGate.muted =>
        cardStyle
            ? context.l10n.contentMutedBadge
            : context.l10n.artworkContentGuardChildren7,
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
    final showCardAction = cardStyle && canReveal && allowReveal;
    final dark = colors.brightness == Brightness.dark;
    return ColoredBox(
      color: cardStyle && Theme.of(context).brightness == Brightness.light
          ? const Color(0xFFEDF0F5)
          : colors.surfaceContainerHighest,
      child: Center(
        child: SingleChildScrollView(
          child: Padding(
            padding: EdgeInsets.fromLTRB(12, showCardAction ? 30 : 12, 12, 12),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (cardStyle) ...[
                  ExcludeSemantics(
                    child: AppGlyphIcon(
                      AppGlyph.eyeOffOutline,
                      size: 20,
                      color: dark
                          ? const Color(0xFF7F8A9D)
                          : const Color(0xFFA7ADB7),
                    ),
                  ),
                  const SizedBox(height: 6),
                ],
                Text(
                  message,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: cardStyle ? 11 : null,
                    height: cardStyle ? 16 / 11 : null,
                    fontWeight: cardStyle ? FontWeight.w500 : null,
                    color: cardStyle
                        ? colors.onSurfaceVariant
                        : colors.onSurface,
                  ),
                ),
                if (canReveal && allowReveal)
                  TextButton(
                    key: ValueKey('content-reveal-${artwork.id}'),
                    style: cardStyle
                        ? TextButton.styleFrom(
                            minimumSize: const Size(56, 48),
                            padding: const EdgeInsets.only(top: 6, bottom: 18),
                            textStyle: Theme.of(context).textTheme.labelLarge
                                ?.copyWith(fontSize: 10, height: 1.4),
                          )
                        : null,
                    onPressed: () {
                      if (!context.mounted ||
                          scope != ref.read(contentRevealScopeProvider)) {
                        return;
                      }
                      if (gate == ArtworkContentGate.sensitive) {
                        showSensitiveArtworkDialog(context, ref, artwork);
                      } else {
                        ref
                            .read(contentControlsProvider.notifier)
                            .revealLocal(artwork);
                      }
                    },
                    child: cardStyle
                        ? Container(
                            key: ValueKey('content-reveal-label-${artwork.id}'),
                            decoration: ShapeDecoration(
                              color: colors.primaryContainer,
                              shape: const StadiumBorder(),
                            ),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 5,
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(Icons.visibility_outlined, size: 12),
                                const SizedBox(width: 4),
                                Text(context.l10n.artworkContentGuardChild),
                              ],
                            ),
                          )
                        : Text(context.l10n.artworkContentGuardChild),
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

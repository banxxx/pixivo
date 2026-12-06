import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../../../core/config/app_data_mode.dart';
import '../../../auth/application/auth_providers.dart';
import '../../../settings/application/bookmark_preferences.dart';
import '../../application/artwork_account_scope.dart';
import '../../application/bookmark_controller.dart';
import '../../domain/artwork.dart';
import 'bookmark_edit_sheet.dart';

class ArtworkBookmarkControl extends ConsumerWidget {
  const ArtworkBookmarkControl({
    required this.artwork,
    this.compact = true,
    super.key,
  });

  final Artwork artwork;
  final bool compact;

  Future<void> _toggle(BuildContext context, WidgetRef ref) async {
    final online = ref.read(appDataModeProvider) == AppDataMode.online;
    if (online && !ref.read(authStateProvider).hasSession) {
      context.push('/settings/account');
      return;
    }
    final controller = ref.read(bookmarkControllerProvider.notifier);
    final scope = ref.read(artworkAccountScopeProvider);
    controller.seed(artwork);
    final state = ref.read(bookmarkProvider(artwork.id));
    if (state.needsConfirmation || state.isBookmarked == null) {
      await controller.reconcile(artwork.id);
      if (!context.mounted) return;
      _reportFailure(context, ref, scope);
      return;
    }
    if (state.isBookmarked == true) {
      await controller.setBookmarked(artwork.id, false);
      if (!context.mounted) return;
      _reportFailure(context, ref, scope);
      return;
    }
    final preferences = ref.read(bookmarkPreferencesProvider);
    if (preferences.isRestoring) return;
    final visibility = preferences.visibility;
    if (visibility == null) {
      await showBookmarkEditor(context, artwork: artwork, editing: false);
      return;
    }
    await controller.setBookmarked(
      artwork.id,
      true,
      visibility: visibility,
      tags: const [],
    );
    if (!context.mounted) return;
    _reportFailure(context, ref, scope);
  }

  void _reportFailure(
    BuildContext context,
    WidgetRef ref,
    ArtworkAccountScope scope,
  ) {
    if (!context.mounted || scope != ref.read(artworkAccountScopeProvider)) {
      return;
    }
    final result = ref.read(bookmarkProvider(artwork.id));
    if (result.error != null) {
      ScaffoldMessenger.maybeOf(context)?.showSnackBar(
        SnackBar(content: Text(bookmarkFailureText(result.error))),
      );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final online = ref.watch(appDataModeProvider) == AppDataMode.online;
    final signedOut = online && !ref.watch(authStateProvider).hasSession;
    final state = ref.watch(bookmarkProvider(artwork.id));
    final preferences = ref.watch(bookmarkPreferencesProvider);
    final saved = state.hasSnapshot ? state.isBookmarked : artwork.isBookmarked;
    final bookmarkCount = state.hasSnapshot
        ? state.bookmarkCount
        : artwork.bookmarkCount;
    final busy =
        state.isSaving || state.isReconciling || preferences.isRestoring;
    final needsConfirmation = state.needsConfirmation || saved == null;
    final title = artwork.title.isEmpty
        ? context.l10n.untitledArtwork
        : artwork.title;
    final tooltip = signedOut
        ? context.l10n.artworkBookmarkControlBuild((title).toString())
        : needsConfirmation
        ? context.l10n.artworkBookmarkControlBuild2((title).toString())
        : saved == true
        ? context.l10n.artworkBookmarkControlBuild3((title).toString())
        : context.l10n.artworkBookmarkControlBuild4((title).toString());
    final VoidCallback? onPressed = busy ? null : () => _toggle(context, ref);
    final icon = needsConfirmation
        ? Icons.help_outline_rounded
        : Icons.favorite_border_rounded;
    final Widget image = busy
        ? const SizedBox.square(
            dimension: 18,
            child: CircularProgressIndicator(strokeWidth: 2),
          )
        : Icon(
            saved == true ? Icons.favorite_rounded : icon,
            size: compact ? 18 : 20,
            color: saved == true ? Theme.of(context).colorScheme.primary : null,
          );
    Widget accessible(Widget child) => Semantics(
      button: true,
      enabled: onPressed != null,
      toggled: needsConfirmation ? null : saved,
      label: tooltip,
      value: state.isSaving
          ? context.l10n.bookmarkSaving
          : state.isReconciling
          ? context.l10n.bookmarkChecking
          : needsConfirmation
          ? context.l10n.bookmarkUnknown
          : saved == true
          ? context.l10n.bookmarked
          : context.l10n.notBookmarked,
      liveRegion: true,
      onTap: onPressed,
      excludeSemantics: true,
      child: child,
    );
    if (compact) {
      return accessible(
        IconButton(
          key: ValueKey('bookmark-${artwork.id}'),
          tooltip: tooltip,
          isSelected: saved,
          icon: image,
          onPressed: onPressed,
        ),
      );
    }
    return Wrap(
      spacing: 4,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        accessible(
          Tooltip(
            message: tooltip,
            child: TextButton.icon(
              key: ValueKey('bookmark-${artwork.id}'),
              onPressed: onPressed,
              icon: image,
              label: Text(
                signedOut
                    ? context.l10n.signInToBookmark
                    : needsConfirmation
                    ? context.l10n.confirmBookmark
                    : saved == true
                    ? context.l10n.bookmarked
                    : context.l10n.bookmarkArtwork,
              ),
            ),
          ),
        ),
        if (!signedOut && saved == true)
          IconButton(
            key: ValueKey('bookmark-edit-${artwork.id}'),
            tooltip: context.l10n.editBookmark,
            onPressed: busy
                ? null
                : () => showBookmarkEditor(
                    context,
                    artwork: artwork,
                    editing: true,
                  ),
            icon: const Icon(Icons.tune_rounded, size: 20),
          ),
        if (bookmarkCount != null)
          Text('$bookmarkCount', style: Theme.of(context).textTheme.bodySmall),
        if (state.error != null && !busy)
          TextButton(
            onPressed: () => ref
                .read(bookmarkControllerProvider.notifier)
                .reconcile(artwork.id),
            child: Text(context.l10n.artworkBookmarkControlChild),
          ),
      ],
    );
  }
}

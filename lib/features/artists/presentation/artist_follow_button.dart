import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../../core/config/app_data_mode.dart';
import '../../artworks/application/artwork_account_scope.dart';
import '../../artworks/domain/artist.dart';
import '../../artworks/domain/bookmark_visibility.dart';
import '../../auth/application/auth_providers.dart';
import '../application/artist_follow_controller.dart';

enum _FollowAction { public, private, remove }

class ArtistFollowButton extends ConsumerWidget {
  const ArtistFollowButton({required this.artist, super.key});

  final Artist artist;

  Future<void> _chooseFollow(
    BuildContext context,
    WidgetRef ref,
    String artistId,
    bool followed,
  ) async {
    final scope = ref.read(artworkAccountScopeProvider);
    final action = await showModalBottomSheet<_FollowAction>(
      context: context,
      useSafeArea: true,
      isScrollControlled: true,
      builder: (context) => SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.only(top: 12, bottom: 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.all(16),
                child: Text(
                  followed
                      ? context.l10n.artistFollowButtonChild
                      : context.l10n.followedArtists,
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ),
              ListTile(
                leading: const Icon(Icons.person_add_outlined),
                title: Text(context.l10n.artistFollowButtonTitle),
                subtitle: Text(context.l10n.artistFollowButtonSubtitle),
                onTap: () => Navigator.pop(context, _FollowAction.public),
              ),
              ListTile(
                leading: const Icon(Icons.lock_outline),
                title: Text(context.l10n.privateFollowing),
                subtitle: Text(context.l10n.artistFollowButtonSubtitle2),
                onTap: () => Navigator.pop(context, _FollowAction.private),
              ),
              if (followed)
                ListTile(
                  leading: const Icon(Icons.person_remove_outlined),
                  title: Text(context.l10n.artistFollowButtonTitle2),
                  onTap: () => Navigator.pop(context, _FollowAction.remove),
                ),
            ],
          ),
        ),
      ),
    );
    if (!context.mounted ||
        action == null ||
        scope != ref.read(artworkAccountScopeProvider)) {
      return;
    }
    final controller = ref.read(artistFollowControllerProvider.notifier);
    controller.seed(artist);
    await controller.setFollowed(
      artistId,
      action != _FollowAction.remove,
      visibility: action == _FollowAction.private
          ? BookmarkVisibility.private
          : BookmarkVisibility.public,
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final artistId = artist.id;
    if (artistId == null || artistId.trim().isEmpty) {
      return const SizedBox.shrink();
    }
    if (ref.watch(currentUserIdProvider) == artistId) {
      return const SizedBox.shrink();
    }
    final online = ref.watch(appDataModeProvider) == AppDataMode.online;
    if (online && !ref.watch(authStateProvider).hasSession) {
      return TextButton(
        onPressed: () => context.push('/settings/account'),
        child: Text(context.l10n.artistFollowButtonChild2),
      );
    }
    final state = ref.watch(artistFollowProvider(artistId));
    final followed = state.hasSnapshot ? state.isFollowed : artist.isFollowed;
    final busy = state.isSaving || state.isReconciling;
    final mustConfirm = state.needsConfirmation || followed == null;
    final String label;
    if (state.isSaving) {
      label = context.l10n.artistFollowButtonBuild;
    } else if (state.isReconciling) {
      label = context.l10n.artistFollowButtonBuild2;
    } else if (mustConfirm) {
      label = context.l10n.artistFollowButtonBuild3;
    } else if (followed == true) {
      label = state.visibility == BookmarkVisibility.private
          ? context.l10n.artistFollowButtonBuild4
          : context.l10n.artistFollowButtonBuild5;
    } else {
      label = context.l10n.artistFollowButtonBuild6;
    }
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        OutlinedButton.icon(
          key: ValueKey('artist-follow-$artistId'),
          onPressed: busy
              ? null
              : () async {
                  if (mustConfirm) {
                    final controller = ref.read(
                      artistFollowControllerProvider.notifier,
                    );
                    controller.seed(artist);
                    await controller.reconcile(artistId);
                  } else {
                    await _chooseFollow(
                      context,
                      ref,
                      artistId,
                      followed == true,
                    );
                  }
                },
          icon: busy
              ? const SizedBox.square(
                  dimension: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : Icon(
                  mustConfirm
                      ? Icons.sync
                      : followed == true
                      ? Icons.check
                      : Icons.add,
                  size: 18,
                ),
          label: Text(label),
        ),
        if (state.error != null && !busy)
          TextButton(
            onPressed: () => ref
                .read(artistFollowControllerProvider.notifier)
                .reconcile(artistId),
            child: Text(context.l10n.artistFollowButtonChild3),
          ),
      ],
    );
  }
}

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../../app/theme/app_theme.dart';

import '../../../shared/theme/app_press.dart';
import '../../../core/config/app_data_mode.dart';
import '../../../shared/widgets/app_glyph.dart';
import '../../../shared/widgets/app_loading.dart';
import '../../artworks/domain/artist.dart';
import '../../artworks/domain/bookmark_visibility.dart';
import '../../auth/application/auth_providers.dart';
import '../../content_control/application/demo_blocks.dart';
import '../application/artist_follow_controller.dart';
import '../application/artist_browse_state.dart';
import 'artist_browse_chrome.dart';

enum _FollowAction { public, private, remove }

class ArtistFollowButton extends ConsumerWidget {
  const ArtistFollowButton({
    required this.artist,
    this.compact = false,
    this.paddedTapTarget = false,
    this.prominent = false,
    this.detailStyle = false,
    this.iconOnly = false,
    super.key,
  });

  final Artist artist;
  final bool compact;
  final bool paddedTapTarget;
  final bool prominent;
  final bool detailStyle;
  final bool iconOnly;

  Future<void> _chooseFollow(
    BuildContext context,
    WidgetRef ref,
    String artistId,
    bool followed,
  ) async {
    final scope = ref.read(artistInteractionScopeProvider);
    final action = await showModalBottomSheet<_FollowAction>(
      context: context,
      useSafeArea: true,
      isScrollControlled: true,
      builder: (context) => ArtistScopeGuard(
        child: SingleChildScrollView(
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
      ),
    );
    if (!context.mounted ||
        action == null ||
        scope != ref.read(artistInteractionScopeProvider) ||
        ref.read(artistBlockedProvider(artistId))) {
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
    Widget actionIcon(String label, Widget icon, VoidCallback? onPressed) =>
        IconButton(
          key: ValueKey('artist-follow-$artistId'),
          tooltip: '${artist.name} · $label',
          constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
          color: AppActionColors.of(context).onSoft,
          onPressed: onPressed,
          icon: icon,
        );

    if (ref.watch(artistBlockedProvider(artistId))) {
      final colors = Theme.of(context).colorScheme;
      if (iconOnly) {
        return actionIcon(
          context.l10n.blockDemoReason,
          const AppGlyphIcon(AppGlyph.lockOutline, size: 13),
          null,
        );
      }
      return Tooltip(
        message: context.l10n.blockDemoReason,
        triggerMode: TooltipTriggerMode.longPress,
        child: OutlinedButton.icon(
          key: ValueKey('artist-follow-$artistId'),
          onPressed: null,
          style: OutlinedButton.styleFrom(
            minimumSize: Size(prominent ? 92 : 80, prominent ? 34 : 30),
            padding: const EdgeInsets.symmetric(horizontal: 12),
            disabledBackgroundColor: colors.brightness == Brightness.dark
                ? AppColors.commentDarkRaisedSurface
                : const Color(0xffedf0f5),
            disabledForegroundColor: colors.onSurfaceVariant,
            side: BorderSide.none,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(detailStyle ? 8 : 99),
            ),
          ),
          icon: const AppGlyphIcon(AppGlyph.lockOutline, size: 13),
          label: Text(
            context.l10n.blockDemoFollow,
            style: const TextStyle(
              fontSize: 11,
              height: 16 / 11,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      );
    }
    final online = ref.watch(appDataModeProvider) == AppDataMode.online;
    if (online && !ref.watch(authStateProvider).hasSession) {
      if (iconOnly) {
        return actionIcon(
          context.l10n.artistFollowButtonChild2,
          const Icon(Icons.login, size: 15),
          () => context.push('/settings/account'),
        );
      }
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
    Future<void> activate() async {
      if (mustConfirm) {
        final controller = ref.read(artistFollowControllerProvider.notifier);
        controller.seed(artist);
        await controller.reconcile(artistId);
      } else {
        await _chooseFollow(context, ref, artistId, followed == true);
      }
    }

    if (iconOnly) {
      final retry = state.error != null && !busy;
      return actionIcon(
        retry ? context.l10n.artistFollowButtonChild3 : label,
        busy
            ? const AppInlineProgress(size: 13)
            : AppGlyphIcon(
                mustConfirm || retry
                    ? AppGlyph.refresh
                    : followed == true
                    ? AppGlyph.check
                    : AppGlyph.plus,
                size: 13,
                color: followed == true && !mustConfirm && !retry
                    ? Theme.of(context).colorScheme.onSurfaceVariant
                    : AppActionColors.of(context).onSoft,
              ),
        busy
            ? null
            : retry
            ? () => ref
                  .read(artistFollowControllerProvider.notifier)
                  .reconcile(artistId)
            : activate,
      );
    }
    final double iconSize = compact ? 13 : 18;
    final actions = AppActionColors.of(context);
    final showIcon =
        (!prominent && !detailStyle) || followed == true || mustConfirm || busy;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        OutlinedButton(
          key: ValueKey('artist-follow-$artistId'),
          style: compact
              ? OutlinedButton.styleFrom(
                  minimumSize: detailStyle
                      ? const Size(50, 30)
                      : prominent
                      ? const Size(52, 34)
                      : Size(followed == true ? 79 : 67, 30),
                  padding: EdgeInsets.symmetric(
                    horizontal: prominent || detailStyle ? 14 : 12,
                  ),
                  backgroundColor: followed == true
                      ? Theme.of(context).colorScheme.surfaceContainerHighest
                      : prominent
                      ? actions.fill
                      : actions.soft,
                  foregroundColor: followed == true
                      ? Theme.of(context).colorScheme.onSurfaceVariant
                      : prominent
                      ? actions.onFill
                      : actions.onSoft,
                  side: BorderSide.none,
                  textStyle: Theme.of(context).textTheme.labelLarge!.copyWith(
                    fontSize: detailStyle ? 11 : 12,
                    height: detailStyle ? 16 / 11 : 17 / 12,
                    fontWeight: prominent || detailStyle
                        ? FontWeight.w600
                        : const FontWeight(440),
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(
                      detailStyle
                          ? 8
                          : prominent
                          ? 17
                          : 15,
                    ),
                  ),
                  tapTargetSize: paddedTapTarget
                      ? MaterialTapTargetSize.padded
                      : MaterialTapTargetSize.shrinkWrap,
                ).withoutPressOverlay()
              : null,
          onPressed: busy ? null : activate,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (busy)
                AppInlineProgress(size: iconSize)
              else if (compact && showIcon)
                AppGlyphIcon(
                  mustConfirm
                      ? AppGlyph.refresh
                      : followed == true
                      ? AppGlyph.check
                      : AppGlyph.plus,
                  size: iconSize,
                  color: followed == true
                      ? Theme.of(context).colorScheme.onSurfaceVariant
                      : prominent
                      ? actions.onFill
                      : actions.onSoft,
                )
              else if (showIcon)
                Icon(
                  mustConfirm
                      ? Icons.sync
                      : followed == true
                      ? Icons.check
                      : Icons.add,
                  size: iconSize,
                ),
              if (showIcon) SizedBox(width: compact ? 5 : 8),
              Flexible(child: Text(label)),
            ],
          ),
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

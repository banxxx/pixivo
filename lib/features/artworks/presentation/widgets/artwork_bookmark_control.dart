import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';
import 'package:intl/intl.dart';

import '../../../../shared/theme/app_press.dart';
import '../../../../core/config/app_data_mode.dart';
import '../../../../core/errors/app_failure.dart';
import '../../../../shared/widgets/app_action_feedback.dart';
import '../../../../shared/widgets/app_glyph.dart';
import '../../../../shared/widgets/app_image_action.dart';
import '../../../../shared/widgets/app_loading.dart';
import '../../../../shared/widgets/browse_chrome.dart';
import '../../../auth/application/auth_providers.dart';
import '../../../content_control/application/demo_blocks.dart';
import '../../../settings/application/bookmark_preferences.dart';
import '../../../settings/application/app_preferences_provider.dart';
import '../../../settings/application/interaction_preferences_provider.dart';
import '../../application/artwork_account_scope.dart';
import '../../application/artwork_providers.dart';
import '../../application/bookmark_controller.dart';
import '../../domain/artwork.dart';
import 'bookmark_edit_sheet.dart';

class ArtworkBookmarkControl extends ConsumerWidget {
  const ArtworkBookmarkControl({
    required this.artwork,
    this.compact = true,
    this.cardStyle = false,
    this.cardIconSize = 14,
    this.cardOutlineColor,
    this.overlay = false,
    this.viewerStyle = false,
    this.detailStyle = false,
    this.readerStyle = false,
    this.rankingStyle = false,
    this.latestStyle = false,
    this.canInteract,
    this.alignment = Alignment.center,
    this.iconPadding,
    super.key,
  });

  final Artwork artwork;
  final bool compact;
  final bool rankingStyle, latestStyle;
  final bool cardStyle, overlay;
  final double cardIconSize;
  final Color? cardOutlineColor;
  final bool viewerStyle;
  final bool detailStyle;
  final bool readerStyle;
  final bool Function()? canInteract;
  final Alignment alignment;
  final EdgeInsetsGeometry? iconPadding;

  // Use the lower portion of the 48px target as the gap to the next cover.
  static const latestSpacing = EdgeInsets.only(bottom: 16);

  Object _identity(WidgetRef ref) => (
    ref.read(artworkAccountScopeProvider),
    ref.read(currentUserIdProvider),
    ref.read(artworkRepositoryProvider),
  );

  Future<void> _toggle(BuildContext context, WidgetRef ref) async {
    if (!(canInteract?.call() ?? true)) return;
    final online = ref.read(appDataModeProvider) == AppDataMode.online;
    if (online && !ref.read(authStateProvider).hasSession) {
      context.push('/settings/account');
      return;
    }
    final controller = ref.read(bookmarkControllerProvider.notifier);
    final scope = _identity(ref);
    controller.seed(artwork);
    final state = ref.read(bookmarkProvider(artwork.id));
    if (state.isSaving || state.isReconciling) return;
    if (state.needsConfirmation || state.isBookmarked == null) {
      await controller.reconcile(artwork.id);
      if (!context.mounted) return;
      _reportFailure(context, ref, scope);
      return;
    }
    if (!ref.read(interactionPreferencesProvider).directBookmark) {
      await _edit(context, ref);
      return;
    }
    if (state.isBookmarked == true) {
      await controller.setBookmarked(artwork.id, false);
      if (!context.mounted) return;
      _reportFailure(context, ref, scope, writeAttempt: true);
      return;
    }
    final preferences = ref.read(bookmarkPreferencesProvider);
    if (preferences.isRestoring) return;
    if (preferences.failure == BookmarkPreferencesFailure.restore) {
      await _edit(context, ref);
      return;
    }
    final visibility = ref.read(effectiveBookmarkVisibilityProvider);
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
    if (!context.mounted || scope != _identity(ref)) {
      return;
    }
    final result = ref.read(bookmarkProvider(artwork.id));
    if (result.confirmedBookmarked == true &&
        result.error == null &&
        !result.needsConfirmation) {
      await ref
          .read(bookmarkPreferencesProvider.notifier)
          .setVisibility(visibility);
    }
    if (!context.mounted) return;
    _reportFailure(context, ref, scope, writeAttempt: true);
  }

  Future<void> _edit(BuildContext context, WidgetRef ref) async {
    if (!(canInteract?.call() ?? true)) return;
    if (ref.read(appDataModeProvider) == AppDataMode.online &&
        !ref.read(authStateProvider).hasSession) {
      context.push('/settings/account');
      return;
    }
    final controller = ref.read(bookmarkControllerProvider.notifier);
    controller.seed(artwork);
    final scope = _identity(ref);
    var state = ref.read(bookmarkProvider(artwork.id));
    if (state.isSaving || state.isReconciling) return;
    if (state.needsConfirmation || state.isBookmarked == null) {
      await controller.reconcile(artwork.id);
      if (!context.mounted ||
          scope != _identity(ref) ||
          !(canInteract?.call() ?? true)) {
        return;
      }
      state = ref.read(bookmarkProvider(artwork.id));
      if (state.error != null ||
          state.needsConfirmation ||
          state.isBookmarked == null) {
        _reportFailure(context, ref, scope);
        return;
      }
    }
    if (!context.mounted || !(canInteract?.call() ?? true)) return;
    await showBookmarkEditor(
      context,
      artwork: artwork,
      editing: state.isBookmarked == true,
      initialVisibility: ref.read(effectiveBookmarkVisibilityProvider),
    );
  }

  void _reportFailure(
    BuildContext context,
    WidgetRef ref,
    Object scope, {
    bool writeAttempt = false,
  }) {
    if (!context.mounted ||
        scope != _identity(ref) ||
        !(canInteract?.call() ?? true)) {
      return;
    }
    final result = ref.read(bookmarkProvider(artwork.id));
    if (result.error != null) {
      final restored =
          writeAttempt &&
          !result.needsConfirmation &&
          result.confirmedBookmarked != null &&
          result.error?.kind == AppFailureKind.permissionDenied;
      presentAppActionFeedback(
        ScaffoldMessenger.maybeOf(context),
        appActionFeedback(
          backgroundColor: AppActionFeedback.surface(context),
          message: result.needsConfirmation
              ? context.l10n.actionFeedbackBookmarkUncertain
              : restored
              ? context.l10n.actionFeedbackBookmarkRestored
              : bookmarkFailureText(result.error),
          tone: result.needsConfirmation
              ? AppActionFeedbackTone.information
              : AppActionFeedbackTone.failure,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final online = ref.watch(appDataModeProvider) == AppDataMode.online;
    final signedOut = online && !ref.watch(authStateProvider).hasSession;
    final state = ref.watch(bookmarkProvider(artwork.id));
    final preferences = ref.watch(bookmarkPreferencesProvider);
    final appPreferences = ref.watch(appPreferencesProvider);
    final saved = state.hasSnapshot ? state.isBookmarked : artwork.isBookmarked;
    final bookmarkCount = state.hasSnapshot
        ? state.bookmarkCount
        : artwork.bookmarkCount;
    final loading =
        state.isSaving ||
        state.isReconciling ||
        preferences.isRestoring ||
        preferences.isSaving ||
        appPreferences.restoring;
    final blocked = ref.watch(artistBlockedProvider(artwork.artist.id));
    final highlight = saved == true && !blocked;
    final busy = blocked || loading || appPreferences.restoreFailed;
    final needsConfirmation = state.needsConfirmation || saved == null;
    final title = artwork.title.isEmpty
        ? context.l10n.untitledArtwork
        : artwork.title;
    final tooltip = blocked
        ? context.l10n.blockDemoReason
        : appPreferences.restoreFailed
        ? context.l10n.settingsReadFailed
        : signedOut
        ? context.l10n.artworkBookmarkControlBuild((title).toString())
        : needsConfirmation
        ? context.l10n.artworkBookmarkControlBuild2((title).toString())
        : saved == true
        ? context.l10n.artworkBookmarkControlBuild3((title).toString())
        : context.l10n.artworkBookmarkControlBuild4((title).toString());
    final VoidCallback? onPressed = busy
        ? null
        : () {
            if (canInteract?.call() ?? true) _toggle(context, ref);
          };
    final VoidCallback? onLongPress = busy
        ? null
        : () {
            if (canInteract?.call() ?? true) _edit(context, ref);
          };
    final icon = needsConfirmation
        ? Icons.help_outline_rounded
        : Icons.favorite_border_rounded;
    final double iconSize = readerStyle
        ? 22
        : cardStyle
        ? cardIconSize
        : compact
        ? 18
        : 20;
    final Widget image = loading
        ? AppInlineProgress(size: iconSize, onDark: readerStyle || overlay)
        : (cardStyle || readerStyle) && !needsConfirmation
        ? AppGlyphIcon(
            saved == true ? AppGlyph.heartFilled : AppGlyph.heartOutline,
            size: iconSize,
            color: highlight
                ? const Color(0xFFFF3E3E)
                : readerStyle
                ? Colors.white
                : overlay
                ? BrowseSurface.mutedIcon(context)
                : cardOutlineColor ??
                      (Theme.of(context).brightness == Brightness.light
                          ? const Color(0xFFA7ADB7)
                          : Theme.of(context).colorScheme.outline),
          )
        : Icon(
            saved == true ? Icons.favorite_rounded : icon,
            size: iconSize,
            color: highlight ? Theme.of(context).colorScheme.primary : null,
          );
    Widget accessible(Widget child) => Semantics(
      button: true,
      enabled: onPressed != null,
      toggled: needsConfirmation ? null : saved,
      label: (rankingStyle || latestStyle) && bookmarkCount != null
          ? '$tooltip, ${context.l10n.latestBookmarkCount(bookmarkCount)}'
          : tooltip,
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
      onLongPress: onLongPress,
      child: GestureDetector(onLongPress: onLongPress, child: child),
    );
    if (rankingStyle || latestStyle) {
      final colors = Theme.of(context).colorScheme;
      final dark = colors.brightness == Brightness.dark;
      final size = overlay || latestStyle ? 12.0 : 14.0;
      final tint = overlay
          ? Colors.white
          : latestStyle
          ? colors.onSurfaceVariant
          : dark
          ? const Color(0xFF7F8A9D)
          : const Color(0xFFA7ADB7);
      final locale = context.l10n.localeName;
      final countText = bookmarkCount == null
          ? null
          : Text(
              (bookmarkCount < 10000
                      ? NumberFormat.decimalPattern(locale)
                      : NumberFormat.compact(locale: locale))
                  .format(bookmarkCount),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: 10,
                height: latestStyle ? 1.4 : 1.2,
                fontWeight: overlay ? FontWeight.w600 : FontWeight.w400,
                color: overlay
                    ? Colors.white
                    : latestStyle
                    ? colors.onSurfaceVariant
                    : dark
                    ? const Color(0xFFAEB8C8)
                    : colors.onSurfaceVariant,
              ),
            );
      final parts = <Widget>[
        if (loading)
          AppInlineProgress(size: size, onDark: overlay)
        else if (needsConfirmation)
          Icon(Icons.help_outline, size: size, color: tint)
        else
          AppGlyphIcon(
            saved == true ? AppGlyph.heartFilled : AppGlyph.heartOutline,
            size: size,
            color: highlight ? const Color(0xFFFF3E3E) : tint,
          ),
        if (countText != null)
          latestStyle ? Flexible(child: countText) : countText,
      ];
      return accessible(
        Tooltip(
          message: tooltip,
          triggerMode: TooltipTriggerMode.manual,
          child: TextButton(
            key: ValueKey('bookmark-${artwork.id}'),
            onPressed: onPressed,
            style: TextButton.styleFrom(
              minimumSize: const Size(48, 48),
              padding: latestStyle ? latestSpacing : EdgeInsets.zero,
              alignment: latestStyle
                  ? Alignment.centerLeft
                  : Alignment.centerRight,
            ).withoutPressOverlay(),
            child: overlay || latestStyle
                ? Row(
                    mainAxisSize: MainAxisSize.min,
                    spacing: latestStyle ? 3 : 4,
                    children: parts,
                  )
                : Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    spacing: 4,
                    children: parts,
                  ),
          ),
        ),
      );
    }
    if (detailStyle) {
      return accessible(
        Tooltip(
          message: tooltip,
          triggerMode: TooltipTriggerMode.manual,
          child: TextButton(
            key: ValueKey('bookmark-${artwork.id}'),
            onPressed: onPressed,
            style: TextButton.styleFrom(
              minimumSize: const Size(48, 48),
              padding: EdgeInsets.zero,
              alignment: Alignment.centerLeft,
              foregroundColor: Theme.of(context).colorScheme.onSurfaceVariant,
            ).withoutPressOverlay(),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                loading
                    ? const AppInlineProgress(size: 14)
                    : needsConfirmation
                    ? const Icon(Icons.help_outline, size: 14)
                    : AppGlyphIcon(
                        saved == true
                            ? AppGlyph.heartFilled
                            : AppGlyph.heartOutline,
                        size: 14,
                        color: highlight ? const Color(0xFFFF3E3E) : null,
                      ),
                const SizedBox(width: 5),
                Flexible(
                  child: Text(
                    bookmarkCount == null
                        ? '—'
                        : NumberFormat.decimalPattern().format(bookmarkCount),
                    style: const TextStyle(
                      fontSize: 11,
                      height: 16 / 11,
                      fontWeight: FontWeight.w400,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }
    if (viewerStyle) {
      return accessible(
        AppImageAction(
          key: ValueKey('bookmark-${artwork.id}'),
          label: saved == true
              ? context.l10n.bookmarked
              : context.l10n.viewerBookmark,
          tooltip: tooltip,
          onPressed: onPressed,
          busy: loading,
          icon: needsConfirmation
              ? const Icon(Icons.help_outline_rounded, size: 20)
              : AppGlyphIcon(
                  saved == true ? AppGlyph.heartFilled : AppGlyph.heartOutline,
                  size: 20,
                  color: highlight ? const Color(0xFFFF3E3E) : Colors.white,
                ),
        ),
      );
    }
    if (compact) {
      return accessible(
        Tooltip(
          message: tooltip,
          triggerMode: TooltipTriggerMode.manual,
          child: IconButton(
            key: ValueKey('bookmark-${artwork.id}'),
            isSelected: saved,
            icon: image,
            style: readerStyle
                ? IconButton.styleFrom(
                    minimumSize: const Size(48, 48),
                    padding: EdgeInsets.zero,
                    foregroundColor: Colors.white,
                  ).withoutPressOverlay()
                : cardStyle
                ? IconButton.styleFrom(
                    alignment: alignment,
                    minimumSize: const Size(48, 48),
                    padding: iconPadding ?? const EdgeInsets.all(1),
                    foregroundColor: overlay ? Colors.white : null,
                  ).withoutPressOverlay()
                : null,
            onPressed: onPressed,
          ),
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
            triggerMode: TooltipTriggerMode.manual,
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

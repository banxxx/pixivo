import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../../app/theme/app_theme.dart';
import '../../../core/images/image_cache_service_provider.dart';
import '../../../shared/theme/app_surfaces.dart';
import '../../../shared/widgets/app_glyph.dart';
import '../../../shared/widgets/app_sheet_close_button.dart';
import '../../../shared/widgets/app_modal.dart';
import '../../../shared/widgets/app_surface.dart';
import '../../artists/application/artist_providers.dart';
import '../../artists/presentation/artist_avatar.dart';
import '../../artworks/domain/artist.dart';
import '../../settings/presentation/settings_row.dart';
import '../application/auth_providers.dart';
import '../application/auth_state.dart';
import 'account_components.dart';
import 'account_confirmation.dart';
import 'account_theme.dart';

Future<void> showAccountSwitcher(BuildContext context) =>
    showAppBottomSheet<void>(
      context: context,
      showDragHandle: false,
      backgroundColor: Colors.transparent,
      builder: (_) => const AccountTheme(sheet: true, child: AccountSwitcher()),
    );

class AccountSwitcher extends ConsumerWidget {
  const AccountSwitcher({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(authStateProvider);
    final controller = ref.read(authStateProvider.notifier);
    final colors = Theme.of(context).colorScheme;
    final strings = context.l10n;
    final enabled =
        (!state.isBusy || state.phase == AuthPhase.refreshing) &&
        state.issue != AuthIssue.clear &&
        state.issue != AuthIssue.restore;
    final profiles = {
      if (state.hasSession)
        for (final account in state.accounts)
          account.id: ref.watch(artistDetailProvider(account.id)).asData?.value,
    };
    Future<void> select(String? selected) async {
      if (selected == null) {
        await controller.useGuest();
      } else {
        await controller.switchAccount(selected);
      }
      if (context.mounted &&
          ModalRoute.of(context)?.isCurrent == true &&
          ref.read(authStateProvider).selectedAccountId == selected &&
          ref.read(authStateProvider).issue != AuthIssue.select) {
        Navigator.of(context).pop();
      }
    }

    Future<void> manage(SavedAccount account) async {
      final epoch = state.accountEpoch;
      final action = await showAppDialog<String>(
        context: context,
        barrierColor: Colors.transparent,
        builder: (dialogContext) => SimpleDialog(
          backgroundColor: colors.brightness == Brightness.dark
              ? colors.surfaceContainerLow
              : colors.surface,
          title: Text(strings.accountSwitcherTooltip),
          children: [
            if (state.authorizationAvailable)
              SimpleDialogOption(
                onPressed: () => Navigator.pop(dialogContext, 'authorize'),
                child: Text(strings.accountPageRetryLabel4),
              ),
            SimpleDialogOption(
              onPressed: () => Navigator.pop(dialogContext, 'remove'),
              child: Text(strings.accountSwitcherChild3),
            ),
            SimpleDialogOption(
              onPressed: () => Navigator.pop(dialogContext),
              child: Text(strings.cancel),
            ),
          ],
        ),
      );
      if (!context.mounted ||
          epoch != ref.read(authStateProvider).accountEpoch) {
        return;
      }
      if (action == 'authorize') {
        Navigator.of(context).pop();
        await controller.reauthorize(account.id);
      } else if (action == 'remove') {
        await _confirmRemove(context, ref, account);
      }
    }

    final large = MediaQuery.textScalerOf(context).scale(15) > 20;
    final availableHeight =
        MediaQuery.sizeOf(context).height -
        MediaQuery.viewPaddingOf(context).top -
        12;
    final desiredHeight = large
        ? availableHeight
        : 296.0 + state.accounts.length * 96;
    // The page already has a scrim. When a dialog covers the switcher,
    // only its sheet still needs dimming.
    final covered = ModalRoute.isCurrentOf(context) == false;
    return Container(
      foregroundDecoration: covered
          ? BoxDecoration(
              color: AppSurfaces.of(context).scrim,
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(22),
              ),
            )
          : null,
      height: math.min(availableHeight, math.max(392.0, desiredHeight)),
      child: AccountModalSurface(
        sheet: true,
        elevatedFrost: true,
        child: Column(
          children: [
            SizedBox(
              height: 20,
              child: Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: colors.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(99),
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 8),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Semantics(
                          header: true,
                          child: Text(
                            strings.accountSwitcherChild,
                            style: const TextStyle(
                              fontSize: 24,
                              height: 35 / 24,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          strings.accountSwitcherDescription,
                          style: TextStyle(
                            fontSize: 12,
                            height: 17 / 12,
                            color: colors.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  AppSheetCloseButton(
                    tooltip: strings.close,
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: EdgeInsets.fromLTRB(
                  20,
                  8,
                  20,
                  math.max(34.0, MediaQuery.paddingOf(context).bottom),
                ),
                children: [
                  if (state.accounts.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 24),
                      child: Text(strings.accountSwitcherChild2),
                    ),
                  for (final account in state.accounts) ...[
                    Builder(
                      builder: (context) {
                        final selected = account.id == state.selectedAccountId;
                        final detail = profiles[account.id];
                        final artist = detail?.artist ?? Artist(id: account.id);
                        final name = artist.name.isNotEmpty
                            ? artist.name
                            : 'Pixiv ID ${account.id}';
                        final meta = account.requiresLogin
                            ? strings.accountSwitcherSubtitle
                            : detail?.accountName != null
                            ? '@${detail!.accountName!}'
                            : selected
                            ? strings.accountSwitcherSubtitle2
                            : strings.accountSwitcherSubtitle3;
                        final row = Tooltip(
                          message: strings.accountSwitcherTooltip,
                          child: InkWell(
                            key: ValueKey('account-${account.id}'),
                            onTap: enabled ? () => select(account.id) : null,
                            onLongPress: enabled ? () => manage(account) : null,
                            borderRadius: BorderRadius.circular(16),
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(minHeight: 80),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                  vertical: 12,
                                ),
                                child: Row(
                                  children: [
                                    ArtistAvatar(artist: artist),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Wrap(
                                            spacing: 6,
                                            crossAxisAlignment:
                                                WrapCrossAlignment.center,
                                            children: [
                                              Text(
                                                name,
                                                style: const TextStyle(
                                                  fontSize: 15,
                                                  height: 22 / 15,
                                                  fontWeight: FontWeight.w600,
                                                ),
                                              ),
                                              if (selected)
                                                Container(
                                                  padding:
                                                      const EdgeInsets.symmetric(
                                                        horizontal: 7,
                                                        vertical: 2,
                                                      ),
                                                  decoration: BoxDecoration(
                                                    color: colors.primary,
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                          99,
                                                        ),
                                                  ),
                                                  child: Text(
                                                    strings.accountCurrentBadge,
                                                    style: TextStyle(
                                                      fontSize: 9,
                                                      height: 13 / 9,
                                                      fontWeight:
                                                          FontWeight.w600,
                                                      color: colors.onPrimary,
                                                    ),
                                                  ),
                                                ),
                                            ],
                                          ),
                                          const SizedBox(height: 4),
                                          Text(
                                            meta,
                                            style: TextStyle(
                                              fontSize: 12,
                                              height: 17 / 12,
                                              color: colors.onSurfaceVariant,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    if (selected)
                                      AppGlyphIcon(
                                        AppGlyph.circleCheck,
                                        size: 22,
                                        color: AppActionColors.of(context)
                                            .onSoft,
                                      )
                                    else
                                      Padding(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 8,
                                          vertical: 6,
                                        ),
                                        child: Text(
                                          strings.accountSwitchAction,
                                          style: TextStyle(
                                            fontWeight: FontWeight.w600,
                                            fontSize: 12,
                                            height: 17 / 12,
                                            color: colors.onSurfaceVariant,
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        );
                        return selected
                            ? Material(
                                color: colors.primaryContainer,
                                borderRadius: BorderRadius.circular(16),
                                child: row,
                              )
                            : AppSurface.frosted(child: row);
                      },
                    ),
                    const SizedBox(height: 16),
                  ],
                  if (state.issue == AuthIssue.clear ||
                      state.issue == AuthIssue.select)
                    TextButton(
                      onPressed: state.isBusy ? null : controller.retry,
                      child: Text(strings.accountSwitcherChild4),
                    ),
                  if (state.isBusy) const LinearProgressIndicator(),
                  AppSurface.frosted(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Column(
                        children: [
                          _Option(
                            title: strings.accountAddPixiv,
                            icon: const AppGlyphIcon(AppGlyph.plus, size: 17),
                            tone: AppIconTone.accent,
                            onTap: enabled && state.authorizationAvailable
                                ? () {
                                    Navigator.pop(context);
                                    controller.signIn();
                                  }
                                : null,
                          ),
                          _Option(
                            title: strings.profileEnterGuest,
                            glyph: AppGlyph.discoverFilled,
                            tone: AppIconTone.sky,
                            onTap: enabled ? () => select(null) : null,
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Option extends StatelessWidget {
  const _Option({
    required this.title,
    required this.tone,
    this.onTap,
    this.icon,
    this.glyph,
  });
  final String title;
  final AppIconTone tone;
  final VoidCallback? onTap;
  final Widget? icon;
  final AppGlyph? glyph;
  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return InkWell(
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 56),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Row(
            children: [
              glyph != null
                  ? SettingsIcon(glyph: glyph, tone: tone)
                  : Container(
                      width: 36,
                      height: 36,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: colors.primaryContainer,
                        borderRadius: BorderRadius.circular(11),
                      ),
                      child: IconTheme(
                        data: IconThemeData(
                          color: AppActionColors.of(context).onSoft,
                        ),
                        child: icon!,
                      ),
                    ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    fontWeight: FontWeight.w500,
                    fontSize: 14,
                    height: 20 / 14,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              AppGlyphIcon(
                AppGlyph.chevronRight,
                size: 16,
                color: colors.brightness == Brightness.dark
                    ? colors.outline
                    : colors.outline.withValues(alpha: .55),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

Future<void> _confirmRemove(
  BuildContext context,
  WidgetRef ref,
  SavedAccount account,
) async {
  final epoch = ref.read(authStateProvider).accountEpoch;
  final confirmed = await showAppDialog<bool>(
    context: context,
    barrierColor: Colors.transparent,
    builder: (context) => AlertDialog(
      backgroundColor: Theme.of(context).brightness == Brightness.dark
          ? Theme.of(context).colorScheme.surfaceContainerLow
          : Theme.of(context).colorScheme.surface,
      title: Text(context.l10n.accountSwitcherChild3),
      content: Text(
        context.l10n.accountSwitcherContent((account.id).toString()),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: Text(context.l10n.cancel),
        ),
        TextButton(
          onPressed: () => Navigator.pop(context, true),
          style: TextButton.styleFrom(foregroundColor: accountDanger(context)),
          child: Text(context.l10n.accountSwitcherChild5),
        ),
      ],
    ),
  );
  if (confirmed == true &&
      context.mounted &&
      ref.read(authStateProvider).accountEpoch == epoch) {
    await ref.read(authStateProvider.notifier).removeAccount(account.id);
  }
}

Future<void> confirmClearAllAccounts(
  BuildContext context,
  WidgetRef ref,
) async {
  final epoch = ref.read(authStateProvider).accountEpoch;
  final strings = context.l10n;
  final result = await showAppDialog<AccountConfirmationResult>(
    context: context,
    useSafeArea: false,
    builder: (_) => const AccountConfirmation(clearAll: true),
  );
  if (result == null ||
      !context.mounted ||
      ref.read(authStateProvider).accountEpoch != epoch) {
    return;
  }
  if (result.clearImages) {
    try {
      await ref.read(clearImageCacheProvider)();
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(strings.storageSettingsPageClear2)),
        );
      }
      return;
    }
    if (!context.mounted || ref.read(authStateProvider).accountEpoch != epoch) {
      return;
    }
  }
  await ref.read(authStateProvider.notifier).clearAllAccounts();
}

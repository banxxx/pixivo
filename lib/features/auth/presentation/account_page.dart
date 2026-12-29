import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../../app/theme/app_theme.dart';
import '../../../core/config/app_data_mode.dart';
import '../../../core/config/demo_interactions.dart';
import '../../../shared/theme/app_icon_palette.dart';
import '../../../shared/widgets/app_glyph.dart';
import '../../../shared/widgets/app_modal.dart';
import '../../../shared/widgets/app_surface.dart';
import '../../../shared/widgets/app_switch.dart';
import '../../artists/application/artist_providers.dart';
import '../../artists/presentation/artist_avatar.dart';
import '../../artworks/domain/artist.dart';
import '../../settings/presentation/settings_sections.dart';
import '../application/auth_providers.dart';
import '../application/auth_state.dart';
import 'account_components.dart';
import 'account_confirmation.dart';
import 'account_status.dart';
import 'account_switcher.dart';
import 'demo_lock_page.dart';

class AccountPage extends ConsumerWidget {
  const AccountPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final account = ref.watch(authStateProvider);
    final controller = ref.read(authStateProvider.notifier);
    final colors = Theme.of(context).colorScheme;
    final strings = context.l10n;
    final canAuthorize =
        account.authorizationAvailable &&
        !account.isBusy &&
        !account.hasSession &&
        account.issue != AuthIssue.clear &&
        (account.issue == null || account.phase == AuthPhase.requiresLogin);
    final canRetry =
        account.issue != null &&
        !account.isBusy &&
        (account.phase != AuthPhase.requiresLogin ||
            account.issue == AuthIssue.clear ||
            account.issue == AuthIssue.identity);
    final canClear =
        account.hasSession ||
        account.phase == AuthPhase.requiresLogin ||
        account.issue == AuthIssue.restore ||
        account.issue == AuthIssue.persist;
    final selected = account.selectedAccountId ?? account.userId;
    final detail = account.hasSession && selected != null
        ? ref.watch(artistDetailProvider(selected)).asData?.value
        : null;
    final artist = detail?.artist ?? Artist(id: selected);
    final canManage = !account.isBusy || account.phase == AuthPhase.refreshing;
    return Scaffold(
      appBar: AppBar(
        toolbarHeight: 52,
        leading: const _AccountBackButton(),
        actions: const [BrowseHomeAction()],
      ),
      body: SafeArea(
        top: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 28),
          children: [
            Semantics(
              header: true,
              child: Text(
                strings.accountPageChildren,
                style: const TextStyle(
                  fontSize: 28,
                  height: 41 / 28,
                  fontWeight: FontWeight(460),
                ),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              strings.accountSecurityDescription,
              style: TextStyle(
                fontSize: 13,
                height: 19 / 13,
                color: colors.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 12),
            AppSurface.frosted(
              emphasized: true,
              child: InkWell(
                onTap: account.hasSession && GoRouter.maybeOf(context) != null
                    ? () => context.push('/profile/edit')
                    : null,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 112),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 20,
                    ),
                    child: account.hasSession
                        ? LayoutBuilder(
                            builder: (context, constraints) {
                              final compact =
                                  MediaQuery.textScalerOf(context).scale(18) >
                                      24 ||
                                  constraints.maxWidth < 290;
                              final status = Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: colors.primaryContainer,
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  accountStatusTitle(account),
                                  style: TextStyle(
                                    fontSize: 10,
                                    height: 14 / 10,
                                    color: AppActionColors.of(context).onSoft,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              );
                              return Row(
                                children: [
                                  ArtistAvatar(artist: artist, size: 56),
                                  const SizedBox(width: 14),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        if (artist.name.isNotEmpty)
                                          Text(
                                            artist.name,
                                            maxLines: 2,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(
                                              fontSize: 18,
                                              height: 26 / 18,
                                              fontWeight: FontWeight.w400,
                                            ),
                                          ),
                                        const SizedBox(height: 3),
                                        Text(
                                          detail?.accountName == null
                                              ? 'Pixiv ID $selected'
                                              : '@${detail!.accountName!}',
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            fontFamily: 'Inter',
                                            fontSize: 12,
                                            height: 15 / 12,
                                            color: colors.onSurfaceVariant,
                                          ),
                                        ),
                                        if (compact) ...[
                                          const SizedBox(height: 8),
                                          status,
                                        ],
                                      ],
                                    ),
                                  ),
                                  if (!compact) ...[
                                    const SizedBox(width: 14),
                                    status,
                                  ],
                                  const SizedBox(width: 14),
                                  AppGlyphIcon(
                                    AppGlyph.chevronRight,
                                    size: 18,
                                    color: colors.outline.withValues(
                                      alpha: .55,
                                    ),
                                  ),
                                ],
                              );
                            },
                          )
                        : Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Semantics(
                                liveRegion: true,
                                child: Text(
                                  accountStatusTitle(account),
                                  style: const TextStyle(
                                    fontSize: 20,
                                    height: 1.45,
                                    fontWeight: FontWeight.w400,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                accountStatusDescription(
                                  account,
                                  ref.watch(appDataModeProvider),
                                ),
                                style: Theme.of(context).textTheme.bodyMedium,
                              ),
                            ],
                          ),
                  ),
                ),
              ),
            ),
            if (account.isBusy) ...[
              const SizedBox(height: 12),
              LinearProgressIndicator(
                semanticsLabel: accountStatusTitle(account),
              ),
            ],
            if (account.issue != null) ...[
              const SizedBox(height: 12),
              Semantics(
                liveRegion: true,
                child: Text(
                  accountFailureMessage(account),
                  style: TextStyle(color: colors.error),
                ),
              ),
            ],
            if (canRetry)
              TextButton(
                onPressed: controller.retry,
                child: Text(accountRetryLabel(account.issue!)),
              ),
            if (canAuthorize) ...[
              const SizedBox(height: 12),
              FilledButton(
                onPressed: account.selectedAccountId == null
                    ? controller.signIn
                    : () => controller.reauthorize(account.selectedAccountId!),
                child: Text(
                  account.phase == AuthPhase.requiresLogin
                      ? strings.artworkLoginMessageChild
                      : strings.artistFailureMessageChild,
                ),
              ),
            ],
            if (account.canCancelAuthorization)
              TextButton(
                onPressed: controller.cancelSignIn,
                child: Text(strings.accountPageChild),
              ),
            if (account.accounts.isNotEmpty || canClear)
              AccountSection(
                title: strings.accountLoginSection,
                children: [
                  if (account.accounts.isNotEmpty)
                    AccountRow(
                      key: const ValueKey('account-switch'),
                      title: strings.accountSwitcherChild,
                      subtitle: strings.accountSavedCount(
                        account.accounts.length,
                      ),
                      value: strings.accountCount(account.accounts.length),
                      glyph: AppGlyph.users,
                      tone: AppIconTone.accent,
                      onTap: canManage
                          ? () => showAccountSwitcher(context)
                          : null,
                    ),
                  if (account.hasSession && account.authorizationAvailable)
                    AccountRow(
                      key: const ValueKey('account-reauthorize'),
                      title: strings.accountPageRetryLabel4,
                      subtitle: strings.accountAuthorizeDescription,
                      value: strings.accountAuthorizationValid,
                      glyph: AppGlyph.refresh,
                      tone: AppIconTone.green,
                      trailing: AppGlyphIcon(
                        AppGlyph.externalLink,
                        size: 16,
                        color: colors.outline.withValues(alpha: .55),
                      ),
                      onTap: account.isBusy
                          ? null
                          : () => controller.reauthorize(
                              account.selectedAccountId!,
                            ),
                    ),
                  if (canClear)
                    AccountRow(
                      key: const ValueKey('account-sign-out'),
                      title: account.hasSession
                          ? strings.accountPageChild3
                          : strings.accountPageChild4,
                      subtitle: strings.accountLogoutHint,
                      glyph: AppGlyph.logout,
                      tone: AppIconTone.danger,
                      danger: true,
                      onTap: canManage
                          ? () => confirmSignOut(context, ref)
                          : null,
                    ),
                ],
              ),
            if (ref.watch(demoInteractionsProvider))
              const DemoLockSection()
            else if (account.hasSession || account.accounts.isNotEmpty)
              AccountSection(
                title: strings.accountSecuritySection,
                children: [
                  for (final item in [
                    (
                      title: strings.accountAppLock,
                      glyph: AppGlyph.lock,
                      tone: AppIconTone.sage,
                    ),
                    (
                      title: strings.accountBiometrics,
                      glyph: AppGlyph.key,
                      tone: AppIconTone.violet,
                    ),
                  ])
                    AccountRow(
                      title: item.title,
                      subtitle: strings.accountDeviceUnlockPending,
                      glyph: item.glyph,
                      tone: item.tone,
                      trailing: AppSwitch(
                        value: false,
                        onChanged: null,
                        disabledOpacity: .65,
                        inactiveBorder: colors.brightness == Brightness.dark
                            ? colors.outline
                            : null,
                        semanticLabel: item.title,
                      ),
                    ),
                  if (account.issue != AuthIssue.restore)
                    AccountRow(
                      key: const ValueKey('account-clear-all'),
                      title: strings.accountPageChild4,
                      semanticLabel: strings.accountPageChild5,
                      subtitle: strings.accountClearHint,
                      glyph: AppGlyph.trash,
                      tone: AppIconTone.danger,
                      danger: true,
                      onTap: account.isBusy
                          ? null
                          : () => confirmClearAllAccounts(context, ref),
                    ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}

class _AccountBackButton extends StatelessWidget {
  const _AccountBackButton();

  @override
  Widget build(BuildContext context) {
    final router = GoRouter.maybeOf(context);
    Widget button() => IconButton(
      tooltip: MaterialLocalizations.of(context).backButtonTooltip,
      onPressed: () => Navigator.of(context).maybePop(),
      icon: const AppGlyphIcon(AppGlyph.chevronLeft, size: 22),
    );
    if (router == null) {
      return Navigator.of(context).canPop()
          ? button()
          : const SizedBox.shrink();
    }
    return ListenableBuilder(
      listenable: router.routerDelegate,
      builder: (context, _) =>
          router.canPop() ? button() : const SizedBox.shrink(),
    );
  }
}

Future<void> confirmSignOut(BuildContext context, WidgetRef ref) async {
  final account = ref.read(authStateProvider);
  final result = await showAppDialog<AccountConfirmationResult>(
    context: context,
    useSafeArea: false,
    builder: (_) => const AccountConfirmation(clearAll: false),
  );
  if (result != null && context.mounted) {
    final current = ref.read(authStateProvider);
    if (current.accountEpoch == account.accountEpoch &&
        current.accountScope == account.accountScope) {
      await ref.read(authStateProvider.notifier).signOut();
    }
  }
}

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../../core/errors/app_failure.dart';
import '../../../core/config/app_data_mode.dart';
import '../application/auth_providers.dart';
import '../application/auth_state.dart';
import 'account_switcher.dart';
import '../../settings/presentation/settings_sections.dart';

class AccountPage extends ConsumerWidget {
  const AccountPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final account = ref.watch(authStateProvider);
    final dataMode = ref.watch(appDataModeProvider);
    final controller = ref.read(authStateProvider.notifier);
    final theme = Theme.of(context);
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

    return Scaffold(
      appBar: AppBar(actions: const [BrowseHomeAction(alwaysShow: true)]),
      body: SafeArea(
        top: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
          children: [
            Text(
              context.l10n.accountPageChildren,
              style: theme.textTheme.headlineMedium,
            ),
            const SizedBox(height: 24),
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: theme.colorScheme.surfaceContainerLowest,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    account.hasSession
                        ? Icons.verified_user_outlined
                        : Icons.person_outline,
                    color: theme.colorScheme.primary,
                    size: 32,
                  ),
                  const SizedBox(height: 16),
                  Semantics(
                    liveRegion: true,
                    child: Text(
                      _statusTitle(account),
                      style: theme.textTheme.titleLarge,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    _statusDescription(account, dataMode),
                    style: theme.textTheme.bodyMedium,
                  ),
                  if (account.selectedAccountId != null && !account.isBusy) ...[
                    const SizedBox(height: 12),
                    Text(
                      'Pixiv ID ${account.selectedAccountId}',
                      style: theme.textTheme.labelLarge,
                    ),
                  ],
                  if (account.isBusy) ...[
                    const SizedBox(height: 20),
                    LinearProgressIndicator(
                      semanticsLabel: _statusTitle(account),
                    ),
                  ],
                  if (account.issue != null) ...[
                    const SizedBox(height: 16),
                    Semantics(
                      liveRegion: true,
                      child: Text(
                        _failureMessage(account),
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: theme.colorScheme.error,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 24),
            if (canRetry) ...[
              FilledButton(
                onPressed: controller.retry,
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(52),
                ),
                child: Text(_retryLabel(account.issue!)),
              ),
              const SizedBox(height: 12),
            ],
            if (canAuthorize) ...[
              FilledButton(
                onPressed: account.selectedAccountId == null
                    ? controller.signIn
                    : () => controller.reauthorize(account.selectedAccountId!),
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(52),
                ),
                child: Text(
                  account.phase == AuthPhase.requiresLogin
                      ? context.l10n.artworkLoginMessageChild
                      : context.l10n.artistFailureMessageChild,
                ),
              ),
              const SizedBox(height: 12),
            ],
            if (account.canCancelAuthorization)
              TextButton(
                onPressed: controller.cancelSignIn,
                style: TextButton.styleFrom(
                  minimumSize: const Size.fromHeight(50),
                ),
                child: Text(context.l10n.accountPageChild),
              ),
            if (account.accounts.isNotEmpty) ...[
              OutlinedButton.icon(
                onPressed:
                    account.isBusy && account.phase != AuthPhase.refreshing
                    ? null
                    : () => showAccountSwitcher(context),
                icon: const Icon(Icons.switch_account_outlined),
                label: Text(
                  context.l10n.accountPageLabel(
                    (account.accounts.length).toString(),
                  ),
                ),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size.fromHeight(52),
                ),
              ),
              if (account.hasSession && account.authorizationAvailable)
                TextButton(
                  onPressed: account.isBusy
                      ? null
                      : () =>
                            controller.reauthorize(account.selectedAccountId!),
                  child: Text(context.l10n.accountPageChild2),
                ),
              const SizedBox(height: 8),
            ],
            if (canClear)
              TextButton(
                onPressed:
                    account.isBusy && account.phase != AuthPhase.refreshing
                    ? null
                    : () => _confirmSignOut(context, ref),
                style: TextButton.styleFrom(
                  foregroundColor: theme.colorScheme.error,
                  minimumSize: const Size.fromHeight(50),
                ),
                child: Text(
                  account.hasSession
                      ? context.l10n.accountPageChild3
                      : context.l10n.accountPageChild4,
                ),
              ),
            if (account.accounts.isNotEmpty &&
                account.issue != AuthIssue.restore)
              TextButton(
                onPressed: account.isBusy
                    ? null
                    : () => confirmClearAllAccounts(context, ref),
                child: Text(context.l10n.accountPageChild5),
              ),
          ],
        ),
      ),
    );
  }
}

Future<void> _confirmSignOut(BuildContext context, WidgetRef ref) async {
  final account = ref.read(authStateProvider);
  final title = account.hasSession
      ? context.l10n.accountPageChild3
      : context.l10n.accountPageChild4;
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(title),
      content: Text(
        account.issue == AuthIssue.restore
            ? context.l10n.accountPageContent
            : context.l10n.accountPageContent2,
      ),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(26)),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          style: TextButton.styleFrom(minimumSize: const Size(64, 50)),
          child: Text(context.l10n.cancel),
        ),
        TextButton(
          onPressed: () => Navigator.of(context).pop(true),
          style: TextButton.styleFrom(
            foregroundColor: Theme.of(context).colorScheme.error,
            minimumSize: const Size(64, 50),
          ),
          child: Text(context.l10n.accountPageChild6),
        ),
      ],
    ),
  );
  if (confirmed == true && context.mounted) {
    final current = ref.read(authStateProvider);
    // A dialog opened for an earlier account must not sign out a newer one.
    if (current.accountEpoch == account.accountEpoch &&
        current.accountScope == account.accountScope) {
      await ref.read(authStateProvider.notifier).signOut();
    }
  }
}

String _statusTitle(AuthState account) => switch (account.phase) {
  AuthPhase.initializing => defaultAppStrings.accountPageStatusTitle,
  AuthPhase.signedOut when !account.authorizationAvailable =>
    defaultAppStrings.accountPageStatusTitle2,
  AuthPhase.signedOut => defaultAppStrings.accountPageStatusTitle3,
  AuthPhase.authorizing => defaultAppStrings.accountPageStatusTitle4,
  AuthPhase.signedIn => defaultAppStrings.accountPageStatusTitle5,
  AuthPhase.refreshing => defaultAppStrings.accountPageStatusTitle6,
  AuthPhase.signingOut => defaultAppStrings.accountPageStatusTitle7,
  AuthPhase.switching => defaultAppStrings.accountPageStatusTitle8,
  AuthPhase.requiresLogin => defaultAppStrings.accountPageStatusTitle9,
};

String _statusDescription(AuthState account, AppDataMode dataMode) =>
    switch (account.phase) {
      AuthPhase.initializing => defaultAppStrings.accountPageStatusDescription,
      AuthPhase.signedOut when !account.authorizationAvailable =>
        dataMode == AppDataMode.online
            ? defaultAppStrings.accountPageStatusDescription2
            : defaultAppStrings.accountPageStatusDescription3,
      AuthPhase.signedOut => defaultAppStrings.accountPageStatusDescription4,
      AuthPhase.authorizing => defaultAppStrings.accountPageStatusDescription5,
      AuthPhase.signedIn => defaultAppStrings.accountPageStatusDescription6,
      AuthPhase.refreshing => defaultAppStrings.accountPageStatusDescription7,
      AuthPhase.signingOut => defaultAppStrings.accountPageStatusDescription8,
      AuthPhase.switching => defaultAppStrings.accountPageStatusDescription9,
      AuthPhase.requiresLogin =>
        defaultAppStrings.accountPageStatusDescription10,
    };

String _failureMessage(AuthState account) {
  switch (account.issue) {
    case AuthIssue.restore:
      return defaultAppStrings.accountPageFailureMessage;
    case AuthIssue.persist:
      return defaultAppStrings.accountPageFailureMessage2;
    case AuthIssue.clear:
      return defaultAppStrings.accountPageFailureMessage3;
    case AuthIssue.select:
      return defaultAppStrings.accountPageFailureMessage4;
    case AuthIssue.identity:
      return defaultAppStrings.accountPageFailureMessage5;
    case AuthIssue.authorize:
    case AuthIssue.refresh:
      return switch (account.failure?.kind) {
        AppFailureKind.network => defaultAppStrings.accountPageFailureMessage6,
        AppFailureKind.timeout => defaultAppStrings.accountPageFailureMessage7,
        AppFailureKind.authenticationRequired =>
          defaultAppStrings.accountPageFailureMessage8,
        AppFailureKind.permissionDenied =>
          defaultAppStrings.accountPageFailureMessage9,
        AppFailureKind.rateLimited =>
          defaultAppStrings.accountPageFailureMessage10,
        AppFailureKind.serviceUnavailable =>
          defaultAppStrings.accountPageFailureMessage11,
        _ => defaultAppStrings.accountPageFailureMessage12,
      };
    case null:
      return '';
  }
}

String _retryLabel(AuthIssue issue) => switch (issue) {
  AuthIssue.restore => defaultAppStrings.reload,
  AuthIssue.persist => defaultAppStrings.accountPageRetryLabel,
  AuthIssue.clear => defaultAppStrings.accountPageRetryLabel2,
  AuthIssue.select => defaultAppStrings.accountPageRetryLabel3,
  AuthIssue.identity => defaultAppStrings.accountPageRetryLabel4,
  AuthIssue.authorize || AuthIssue.refresh => defaultAppStrings.retry,
};

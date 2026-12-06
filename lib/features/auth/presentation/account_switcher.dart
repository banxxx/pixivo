import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../application/auth_providers.dart';
import '../application/auth_state.dart';

Future<void> showAccountSwitcher(BuildContext context) =>
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (_) => const AccountSwitcher(),
    );

class AccountSwitcher extends ConsumerWidget {
  const AccountSwitcher({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(authStateProvider);
    final controller = ref.read(authStateProvider.notifier);
    final theme = Theme.of(context);
    final enabled =
        (!state.isBusy || state.phase == AuthPhase.refreshing) &&
        state.issue != AuthIssue.clear &&
        state.issue != AuthIssue.restore;
    Future<void> select(String? id) async {
      if (id == null) {
        await controller.useGuest();
      } else {
        await controller.switchAccount(id);
      }
      if (context.mounted &&
          ModalRoute.of(context)?.isCurrent == true &&
          ref.read(authStateProvider).selectedAccountId == id &&
          ref.read(authStateProvider).issue != AuthIssue.select) {
        Navigator.of(context).pop();
      }
    }

    return ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * .85,
      ),
      child: ListView(
        shrinkWrap: true,
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  context.l10n.accountSwitcherChild,
                  style: theme.textTheme.headlineSmall,
                ),
              ),
              IconButton(
                tooltip: context.l10n.close,
                onPressed: () => Navigator.of(context).pop(),
                icon: const Icon(Icons.close),
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (state.accounts.isEmpty)
            Padding(
              padding: EdgeInsets.symmetric(vertical: 24),
              child: Text(context.l10n.accountSwitcherChild2),
            ),
          for (final account in state.accounts) ...[
            Material(
              color: account.id == state.selectedAccountId
                  ? theme.colorScheme.primaryContainer
                  : theme.colorScheme.surfaceContainerLow,
              borderRadius: BorderRadius.circular(16),
              child: ListTile(
                key: ValueKey('account-${account.id}'),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
                leading: Icon(
                  account.id == state.selectedAccountId
                      ? Icons.check_circle_outline
                      : Icons.person_outline,
                ),
                title: Text('Pixiv ID ${account.id}'),
                subtitle: Text(
                  account.requiresLogin
                      ? context.l10n.accountSwitcherSubtitle
                      : account.id == state.selectedAccountId
                      ? context.l10n.accountSwitcherSubtitle2
                      : context.l10n.accountSwitcherSubtitle3,
                ),
                onTap: enabled ? () => select(account.id) : null,
                trailing: PopupMenuButton<String>(
                  tooltip: context.l10n.accountSwitcherTooltip,
                  enabled: enabled,
                  onSelected: (value) async {
                    if (value == 'authorize') {
                      Navigator.of(context).pop();
                      await controller.reauthorize(account.id);
                    } else {
                      await _confirmRemove(context, ref, account);
                    }
                  },
                  itemBuilder: (_) => [
                    if (state.authorizationAvailable)
                      PopupMenuItem(
                        value: 'authorize',
                        child: Text(context.l10n.accountPageRetryLabel4),
                      ),
                    PopupMenuItem(
                      value: 'remove',
                      child: Text(context.l10n.accountSwitcherChild3),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 10),
          ],
          if (state.issue == AuthIssue.clear || state.issue == AuthIssue.select)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: TextButton(
                onPressed: state.isBusy ? null : controller.retry,
                child: Text(context.l10n.accountSwitcherChild4),
              ),
            ),
          if (state.isBusy) const LinearProgressIndicator(),
          const SizedBox(height: 8),
          ListTile(
            leading: const Icon(Icons.person_add_alt),
            title: Text(context.l10n.accountSwitcherTitle),
            onTap: enabled && state.authorizationAvailable
                ? () {
                    Navigator.of(context).pop();
                    controller.signIn();
                  }
                : null,
          ),
          ListTile(
            leading: const Icon(Icons.explore_outlined),
            title: Text(context.l10n.accountSwitcherTitle2),
            subtitle: Text(context.l10n.accountSwitcherSubtitle4),
            onTap: enabled ? () => select(null) : null,
          ),
        ],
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
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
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
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(context.l10n.accountPageChild5),
      content: Text(context.l10n.accountSwitcherContent2),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: Text(context.l10n.cancel),
        ),
        TextButton(
          onPressed: () => Navigator.pop(context, true),
          child: Text(context.l10n.accountSwitcherChild6),
        ),
      ],
    ),
  );
  if (confirmed == true &&
      context.mounted &&
      ref.read(authStateProvider).accountEpoch == epoch) {
    await ref.read(authStateProvider.notifier).clearAllAccounts();
  }
}

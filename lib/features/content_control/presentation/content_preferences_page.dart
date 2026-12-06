import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../auth/application/auth_providers.dart';
import '../application/content_control_providers.dart';

class ContentPreferencesPage extends ConsumerWidget {
  const ContentPreferencesPage({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final local = ref.watch(contentControlsProvider);
    final account = ref.watch(accountContentProvider);
    final hasRemote = ref.watch(accountContentRepositoryProvider) != null;
    final signedIn = ref.watch(currentUserIdProvider) != null;
    final restricted = account.value?.restrictedMode == true;
    final remoteEnabled =
        account.value != null &&
        !account.isLoading &&
        !account.isSaving &&
        !account.needsVerification;
    final localEnabled =
        !local.isRestoring && !local.isSaving && !local.restoreFailed;
    return Scaffold(
      appBar: AppBar(title: Text(context.l10n.contentPreferencesPageTitle)),
      body: ListView(
        padding: const EdgeInsets.symmetric(vertical: 8),
        children: [
          _SectionTitle(context.l10n.contentPreferencesPageChildren),
          if (!hasRemote)
            ListTile(
              title: Text(context.l10n.contentPreferencesPageTitle2),
              subtitle: Text(context.l10n.contentPreferencesPageSubtitle),
            )
          else if (!signedIn)
            ListTile(
              title: Text(context.l10n.contentPreferencesPageTitle3),
              trailing: TextButton(
                onPressed: () => context.push('/settings/account'),
                child: Text(context.l10n.commentsPageChild10),
              ),
            )
          else ...[
            if (account.isLoading || account.isSaving)
              LinearProgressIndicator(
                semanticsLabel:
                    context.l10n.contentPreferencesPageSemanticsLabel,
              ),
            SwitchListTile(
              key: const ValueKey('account-show-ai'),
              title: Text(context.l10n.contentPreferencesPageTitle4),
              subtitle: Text(
                account.value == null
                    ? context.l10n.contentPreferencesPageSubtitle2
                    : context.l10n.contentPreferencesPageSubtitle3,
              ),
              value: account.value?.showAi ?? false,
              onChanged: remoteEnabled
                  ? ref.read(accountContentProvider.notifier).setShowAi
                  : null,
            ),
            SwitchListTile(
              key: const ValueKey('account-restricted-mode'),
              title: Text(context.l10n.contentPreferencesPageTitle5),
              subtitle: Text(context.l10n.contentPreferencesPageSubtitle4),
              value: restricted,
              onChanged: remoteEnabled
                  ? ref.read(accountContentProvider.notifier).setRestrictedMode
                  : null,
            ),
            if (account.failure != null)
              ListTile(
                title: Text(
                  account.needsVerification
                      ? context.l10n.contentPreferencesPageTitle6
                      : context.l10n.contentPreferencesPageTitle7,
                ),
                subtitle: Text(context.l10n.contentPreferencesPageSubtitle5),
                trailing: TextButton(
                  onPressed: account.isLoading || account.isSaving
                      ? null
                      : ref.read(accountContentProvider.notifier).refresh,
                  child: Text(context.l10n.reload),
                ),
              ),
          ],
          const Divider(),
          _SectionTitle(context.l10n.contentPreferencesPageChildren2),
          if (local.isRestoring || local.isSaving)
            LinearProgressIndicator(
              semanticsLabel:
                  context.l10n.contentPreferencesPageSemanticsLabel2,
            ),
          SwitchListTile(
            key: const ValueKey('local-hide-ai'),
            title: Text(context.l10n.contentPreferencesPageTitle8),
            subtitle: Text(context.l10n.contentPreferencesPageSubtitle6),
            value: local.value.hideAi,
            onChanged: localEnabled
                ? (value) => ref
                      .read(contentControlsProvider.notifier)
                      .setPreferences(hideAi: value)
                : null,
          ),
          SwitchListTile(
            key: const ValueKey('local-reduce-sensitive'),
            title: Text(context.l10n.contentPreferencesPageTitle9),
            subtitle: Text(
              restricted
                  ? context.l10n.contentPreferencesPageSubtitle7
                  : context.l10n.contentPreferencesPageSubtitle8,
            ),
            value: local.value.reduceSensitive,
            onChanged: localEnabled && !restricted
                ? (value) => ref
                      .read(contentControlsProvider.notifier)
                      .setPreferences(reduceSensitive: value)
                : null,
          ),
          SwitchListTile(
            key: const ValueKey('local-confirm-sensitive'),
            title: Text(context.l10n.contentPreferencesPageTitle10),
            subtitle: Text(
              restricted
                  ? context.l10n.contentPreferencesPageSubtitle7
                  : context.l10n.contentPreferencesPageSubtitle9,
            ),
            value: local.value.confirmSensitive,
            onChanged: localEnabled && !restricted
                ? (value) => ref
                      .read(contentControlsProvider.notifier)
                      .setPreferences(confirmSensitive: value)
                : null,
          ),
          if (local.failure != null)
            ListTile(
              title: Text(
                local.restoreFailed
                    ? context.l10n.contentPreferencesPageTitle11
                    : context.l10n.contentPreferencesPageTitle12,
              ),
              subtitle: Text(context.l10n.contentPreferencesPageSubtitle10),
              trailing: local.restoreFailed
                  ? TextButton(
                      onPressed: () => ref.invalidate(contentControlsProvider),
                      child: Text(context.l10n.reload),
                    )
                  : null,
            ),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.visibility_off_outlined),
            title: Text(context.l10n.blockingManagementPageTitle),
            subtitle: Text(
              context.l10n.contentPreferencesPageSubtitle11(
                (local.value.rules.length).toString(),
              ),
            ),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => context.push('/settings/content/hidden'),
          ),
          Padding(
            padding: EdgeInsets.fromLTRB(20, 12, 20, 24),
            child: Text(context.l10n.contentPreferencesPageChild),
          ),
        ],
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);
  final String text;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(20, 12, 20, 4),
    child: Text(text, style: Theme.of(context).textTheme.titleSmall),
  );
}

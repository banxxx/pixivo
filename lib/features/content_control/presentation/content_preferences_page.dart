import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../../shared/theme/app_layout.dart';
import '../../auth/application/auth_providers.dart';
import '../../settings/presentation/settings_row.dart';
import '../../settings/presentation/settings_scaffold.dart';
import '../application/content_control_providers.dart';
import 'content_settings_components.dart';

class ContentPreferencesPage extends ConsumerWidget {
  const ContentPreferencesPage({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = context.l10n;
    final local = ref.watch(contentControlsProvider);
    final account = ref.watch(accountContentProvider);
    final hasRemote = ref.watch(accountContentRepositoryProvider) != null;
    final signedIn = ref.watch(currentUserIdProvider) != null;
    final restricted = account.value?.restrictedMode == true;
    final remoteEnabled =
        hasRemote &&
        signedIn &&
        account.value != null &&
        !account.isLoading &&
        !account.isSaving &&
        !account.needsVerification;
    final localEnabled =
        !local.isRestoring && !local.isSaving && !local.restoreFailed;
    final controller = ref.read(contentControlsProvider.notifier);
    final remote = ref.read(accountContentProvider.notifier);
    final remoteSubtitle = !hasRemote
        ? strings.contentPreferencesPageSubtitle
        : !signedIn
        ? strings.contentPreferencesPageTitle3
        : account.value == null
        ? strings.contentPreferencesPageSubtitle2
        : strings.contentOfficialSync;
    return SettingsScaffold(
      title: strings.contentPreferencesPageTitle,
      subtitle: strings.contentDesignSubtitle,
      children: [
        if (!hasRemote)
          ListTile(
            title: Text(strings.contentPreferencesPageTitle2),
            subtitle: Text(strings.contentPreferencesPageSubtitle),
          )
        else if (!signedIn)
          ListTile(
            title: Text(strings.contentPreferencesPageTitle3),
            trailing: TextButton(
              onPressed: () => context.push('/settings/account'),
              child: Text(strings.commentsPageChild10),
            ),
          ),
        if (account.isLoading || account.isSaving)
          LinearProgressIndicator(
            semanticsLabel: strings.contentPreferencesPageSemanticsLabel,
          ),
        if (account.failure != null)
          ListTile(
            title: Text(
              account.needsVerification
                  ? strings.contentPreferencesPageTitle6
                  : strings.contentPreferencesPageTitle7,
            ),
            subtitle: Text(strings.contentPreferencesPageSubtitle5),
            trailing: TextButton(
              onPressed: account.isLoading || account.isSaving
                  ? null
                  : remote.refresh,
              child: Text(strings.reload),
            ),
          ),
        const LocalContentStatus(),
        Padding(
          padding: EdgeInsets.fromLTRB(
            AppLayout.of(context).panelInset,
            5,
            AppLayout.of(context).panelInset,
            0,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ContentSettingsGroup(
                title: strings.contentRecommendations,
                children: [
                  ContentSettingsRow(
                    key: const ValueKey('account-show-ai'),
                    title: strings.contentPreferencesPageTitle4,
                    subtitle: remoteSubtitle,
                    hint: strings.contentPreferencesPageSubtitle3,
                    glyph: AppGlyph.sparkles,
                    tone: AppIconTone.violet,
                    official: true,
                    value: account.value?.showAi ?? false,
                    onChanged: remoteEnabled ? remote.setShowAi : null,
                  ),
                  ContentSettingsRow(
                    key: const ValueKey('local-hide-bookmarked'),
                    title: strings.contentHideBookmarked,
                    subtitle: strings.contentHideBookmarkedDescription,
                    glyph: AppGlyph.eyeOff,
                    tone: AppIconTone.coral,
                    value: local.value.hideBookmarked,
                    onChanged: localEnabled
                        ? (v) => controller.setPreferences(hideBookmarked: v)
                        : null,
                  ),
                  ContentSettingsRow(
                    key: const ValueKey('local-reduce-sensitive'),
                    title: strings.contentPreferencesPageTitle9,
                    subtitle: restricted
                        ? strings.contentPreferencesPageSubtitle7
                        : strings.contentReduceSensitiveDescription,
                    hint: strings.contentPreferencesPageSubtitle8,
                    glyph: AppGlyph.shieldHalf,
                    tone: AppIconTone.amber,
                    value: local.value.reduceSensitive,
                    onChanged: localEnabled && !restricted
                        ? (v) => controller.setPreferences(reduceSensitive: v)
                        : null,
                  ),
                  ContentSettingsRow(
                    key: const ValueKey('local-confirm-sensitive'),
                    title: strings.contentPreferencesPageTitle10,
                    subtitle: restricted
                        ? strings.contentPreferencesPageSubtitle7
                        : strings.contentConfirmSensitiveDescription,
                    hint: strings.contentPreferencesPageSubtitle9,
                    glyph: AppGlyph.triangleAlert,
                    tone: AppIconTone.amber,
                    value: local.value.confirmSensitive,
                    onChanged: localEnabled && !restricted
                        ? (v) => controller.setPreferences(confirmSensitive: v)
                        : null,
                  ),
                ],
              ),
              const SizedBox(height: 14),
              ContentSettingsGroup(
                title: strings.contentFiltering,
                children: [
                  ContentSettingsRow(
                    key: const ValueKey('account-restricted-mode'),
                    title: strings.contentPreferencesPageTitle5,
                    subtitle: account.value == null
                        ? remoteSubtitle
                        : strings.contentRestrictedDescription,
                    hint: strings.contentPreferencesPageSubtitle4,
                    glyph: AppGlyph.lock,
                    tone: AppIconTone.sky,
                    official: true,
                    value: restricted,
                    onChanged: remoteEnabled ? remote.setRestrictedMode : null,
                  ),
                  ContentSettingsRow(
                    key: const ValueKey('content-blocking-management'),
                    title: strings.blockingManagementPageTitle,
                    subtitle: strings.contentBlockingDescription,
                    glyph: AppGlyph.shieldBan,
                    tone: AppIconTone.coral,
                    onTap: () => context.push('/settings/content/hidden'),
                    // Official blacklist totals are unavailable; count local
                    // rules accurately instead of claiming a people total.
                    hint: local.isRestoring || local.restoreFailed
                        ? strings.contentPreferencesPageSubtitle2
                        : strings.contentPreferencesPageSubtitle11(
                            '${local.value.rules.length}',
                          ),
                    summary: local.isRestoring || local.restoreFailed
                        ? '—'
                        : strings.contentRuleCount(local.value.rules.length),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}

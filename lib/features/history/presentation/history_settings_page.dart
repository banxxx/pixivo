import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../../shared/theme/app_layout.dart';
import '../../../shared/widgets/app_modal.dart';
import '../../artworks/application/artwork_account_scope.dart';
import '../../settings/application/app_preferences_provider.dart';
import '../../settings/application/background_privacy_provider.dart';
import '../../settings/domain/app_preferences.dart';
import '../../settings/presentation/privacy_settings_components.dart';
import '../../settings/presentation/settings_row.dart';
import '../../settings/presentation/settings_scaffold.dart';
import '../../settings/presentation/settings_sections.dart';
import '../application/history_controller.dart';
import 'history_confirmation.dart';
import 'storage_cleanup_issue.dart';

class HistorySettingsPage extends ConsumerStatefulWidget {
  const HistorySettingsPage({super.key});
  @override
  ConsumerState<HistorySettingsPage> createState() => _PrivacyState();
}

class _PrivacyState extends ConsumerState<HistorySettingsPage> {
  AppPreferences Function(AppPreferences)? _retryPreference;
  bool _confirming = false;

  Future<void> _save(AppPreferences Function(AppPreferences) change) async {
    final saved = await ref
        .read(appPreferencesProvider.notifier)
        .update(change(ref.read(appPreferencesProvider).value));
    if (mounted) setState(() => _retryPreference = saved ? null : change);
  }

  Future<void> _clear(bool browsing) async {
    if (_confirming) return;
    final scope = ref.read(artworkAccountScopeProvider);
    setState(() => _confirming = true);
    try {
      final accepted = await showAppDialog<bool>(
        context: context,
        useSafeArea: false,
        builder: (_) =>
            HistoryConfirmation(browsing: browsing, fromSettings: true),
      );
      if (!mounted ||
          accepted != true ||
          scope != ref.read(artworkAccountScopeProvider)) {
        return;
      }
      final controller = ref.read(historyControllerProvider.notifier);
      if (browsing) {
        await controller.clearBrowsing();
      } else {
        await controller.clearSearches();
      }
      if (!mounted || scope != ref.read(artworkAccountScopeProvider)) return;
      if (ref.read(historyControllerProvider).error == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(context.l10n.historySettingsPageContent)),
        );
      }
    } finally {
      if (mounted) setState(() => _confirming = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = context.l10n;
    final settings = ref.watch(appPreferencesProvider);
    final history = ref.watch(historyControllerProvider);
    final platformFailed = ref.watch(backgroundPrivacyProvider);
    final controller = ref.read(historyControllerProvider.notifier);
    final privacy = settings.value.privacyMode;
    final settingBusy = settings.busy || settings.restoreFailed;
    final busy = history.isLoading || history.isSaving || _confirming;
    final recordingBusy = busy || settingBusy || privacy;
    String pausedLabel(bool wasOn) =>
        wasOn ? strings.privacyPausedOn : strings.privacyPausedOff;
    return SettingsScaffold(
      title: strings.privacyTitle,
      subtitle: privacy
          ? strings.privacyActiveSubtitle
          : strings.privacySubtitle,
      children: [
        const PreferenceStatus(),
        if (settings.error == AppPreferencesError.write &&
            _retryPreference != null)
          TextButton(
            onPressed: settings.busy ? null : () => _save(_retryPreference!),
            child: Text(strings.privacySaveRetry),
          ),
        const StorageCleanupIssue(),
        const HistoryOperationStatus(),
        if (platformFailed)
          ListTile(
            title: Text(strings.privacyPlatformFailure),
            trailing: TextButton(
              onPressed: ref.read(backgroundPrivacyProvider.notifier).retry,
              child: Text(strings.reload),
            ),
          ),
        Padding(
          padding: EdgeInsets.fromLTRB(
            AppLayout.of(context).panelInset,
            12,
            AppLayout.of(context).panelInset,
            10,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              PrivacySettingsGroup(
                title: strings.privacyProtection,
                children: [
                  PrivacySettingsRow(
                    key: const ValueKey('background-privacy'),
                    title: strings.privacyBackground,
                    subtitle: strings.privacyBackgroundDescription,
                    glyph: AppGlyph.eyeOff,
                    tone: AppIconTone.sky,
                    value: settings.value.backgroundPrivacy,
                    onChanged: settingBusy
                        ? null
                        : (v) => _save((p) => p.copyWith(backgroundPrivacy: v)),
                  ),
                  PrivacySettingsRow(
                    key: const ValueKey('privacy-mode'),
                    title: strings.privacyMode,
                    subtitle: strings.privacyModeDescription,
                    glyph: AppGlyph.lock,
                    tone: AppIconTone.sage,
                    value: privacy,
                    onChanged: settingBusy
                        ? null
                        : (v) => _save((p) => p.copyWith(privacyMode: v)),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              Text(
                privacy
                    ? strings.privacyActiveExplanation
                    : strings.privacyExplanation,
                style: TextStyle(
                  fontSize: 12,
                  height: 1.6,
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 20),
              PrivacySettingsGroup(
                title: strings.privacyRecording,
                children: [
                  PrivacySettingsRow(
                    key: const ValueKey('record-browsing'),
                    title: strings.historySettingsPageTitle3,
                    subtitle: privacy
                        ? pausedLabel(history.preferences.browsingEnabled)
                        : strings.privacyBrowseLimit,
                    glyph: AppGlyph.history,
                    tone: AppIconTone.sky,
                    paused: privacy,
                    value: !privacy && history.preferences.browsingEnabled,
                    onChanged: recordingBusy
                        ? null
                        : (v) => controller.setRecording(browsing: v),
                  ),
                  PrivacySettingsRow(
                    key: const ValueKey('record-searches'),
                    title: strings.historySettingsPageTitle4,
                    subtitle: privacy
                        ? pausedLabel(history.preferences.searchEnabled)
                        : strings.privacySearchLimit,
                    glyph: AppGlyph.search,
                    tone: AppIconTone.violet,
                    paused: privacy,
                    value: !privacy && history.preferences.searchEnabled,
                    onChanged: recordingBusy
                        ? null
                        : (v) => controller.setRecording(search: v),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              PrivacySettingsGroup(
                title: strings.privacyManage,
                children: [
                  PrivacySettingsRow(
                    title: strings.historyPageTitle2,
                    subtitle: strings.privacyHistoryDescription,
                    glyph: AppGlyph.history,
                    tone: AppIconTone.accent,
                    chevron: true,
                    onTap: () => context.push('/history'),
                  ),
                  PrivacySettingsRow(
                    key: const ValueKey('clear-browsing'),
                    title: strings.historySettingsPageTitle5,
                    subtitle: strings.privacyClearBrowsingDescription,
                    glyph: AppGlyph.trash,
                    tone: AppIconTone.danger,
                    onTap: busy ? null : () => _clear(true),
                  ),
                  PrivacySettingsRow(
                    key: const ValueKey('clear-searches'),
                    title: strings.historySettingsPageTitle7,
                    subtitle: strings.privacyClearSearchDescription,
                    glyph: AppGlyph.trash,
                    tone: AppIconTone.danger,
                    onTap: busy ? null : () => _clear(false),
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

class HistoryOperationStatus extends ConsumerWidget {
  const HistoryOperationStatus({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(historyControllerProvider);
    final busy = state.isLoading || state.isSaving;
    return Column(
      children: [
        if (busy)
          LinearProgressIndicator(
            semanticsLabel: context.l10n.historySettingsPageSemanticsLabel,
          ),
        if (state.error != null)
          ListTile(
            title: Text(context.l10n.historySettingsPageTitle2),
            subtitle: Text(context.l10n.historyPageSubtitle),
            trailing: TextButton(
              onPressed: busy
                  ? null
                  : ref.read(historyControllerProvider.notifier).reload,
              child: Text(context.l10n.reload),
            ),
          ),
      ],
    );
  }
}

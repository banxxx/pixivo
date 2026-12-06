import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../../core/errors/app_failure.dart';
import '../../../core/storage/local_storage_service.dart';
import '../../artworks/application/artwork_account_scope.dart';
import '../application/history_controller.dart';
import '../application/local_storage_providers.dart';

class HistorySettingsPage extends ConsumerWidget {
  const HistorySettingsPage({super.key});

  Future<void> _clear(
    BuildContext context,
    WidgetRef ref, {
    required String title,
    required String message,
    required Future<void> Function() action,
  }) async {
    final scope = ref.read(artworkAccountScopeProvider);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(context.l10n.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(context.l10n.historySettingsPageChild),
          ),
        ],
      ),
    );
    if (!context.mounted ||
        confirmed != true ||
        scope != ref.read(artworkAccountScopeProvider)) {
      return;
    }
    await action();
    if (!context.mounted || scope != ref.read(artworkAccountScopeProvider)) {
      return;
    }
    if (ref.read(historyControllerProvider).error == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.l10n.historySettingsPageContent)),
      );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(historyControllerProvider);
    final controller = ref.read(historyControllerProvider.notifier);
    final busy = state.isLoading || state.isSaving;
    return Scaffold(
      appBar: AppBar(
        title: Text(context.l10n.historySettingsPageTitle),
        leading: BackButton(
          onPressed: () {
            if (context.canPop()) {
              context.pop();
            } else {
              context.go('/settings');
            }
          },
        ),
      ),
      body: SafeArea(
        top: false,
        child: ListView(
          children: [
            const _StorageCleanupIssue(),
            if (busy)
              LinearProgressIndicator(
                semanticsLabel: context.l10n.historySettingsPageSemanticsLabel,
              ),
            if (state.error != null)
              ListTile(
                title: Text(context.l10n.historySettingsPageTitle2),
                subtitle: Text(context.l10n.historyPageSubtitle),
                trailing: TextButton(
                  onPressed: busy ? null : controller.reload,
                  child: Text(context.l10n.reload),
                ),
              ),
            SwitchListTile(
              key: const ValueKey('record-browsing'),
              title: Text(context.l10n.historySettingsPageTitle3),
              subtitle: Text(context.l10n.historySettingsPageSubtitle),
              value: state.preferences.browsingEnabled,
              onChanged: busy
                  ? null
                  : (enabled) => controller.setRecording(browsing: enabled),
            ),
            SwitchListTile(
              key: const ValueKey('record-searches'),
              title: Text(context.l10n.historySettingsPageTitle4),
              subtitle: Text(context.l10n.historySettingsPageSubtitle2),
              value: state.preferences.searchEnabled,
              onChanged: busy
                  ? null
                  : (enabled) => controller.setRecording(search: enabled),
            ),
            Padding(
              padding: EdgeInsets.fromLTRB(16, 4, 16, 16),
              child: Text(context.l10n.historySettingsPageChild2),
            ),
            ListTile(
              key: const ValueKey('clear-browsing'),
              leading: const Icon(Icons.history),
              title: Text(context.l10n.historySettingsPageTitle5),
              enabled: !busy && state.browsing.isNotEmpty,
              onTap: () => _clear(
                context,
                ref,
                title: context.l10n.historySettingsPageTitle6,
                message: context.l10n.historySettingsPageMessage,
                action: controller.clearBrowsing,
              ),
            ),
            ListTile(
              key: const ValueKey('clear-searches'),
              leading: const Icon(Icons.search),
              title: Text(context.l10n.historySettingsPageTitle7),
              enabled: !busy && state.searches.isNotEmpty,
              onTap: () => _clear(
                context,
                ref,
                title: context.l10n.historySettingsPageTitle8,
                message: context.l10n.historySettingsPageMessage2,
                action: controller.clearSearches,
              ),
            ),
            ListTile(
              key: const ValueKey('clear-snapshots'),
              leading: const Icon(Icons.offline_bolt_outlined),
              title: Text(context.l10n.historySettingsPageTitle9),
              subtitle: Text(context.l10n.historySettingsPageSubtitle3),
              enabled: !busy,
              onTap: () => _clear(
                context,
                ref,
                title: context.l10n.historySettingsPageTitle10,
                message: context.l10n.historySettingsPageMessage3,
                action: controller.clearSnapshots,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StorageCleanupIssue extends ConsumerStatefulWidget {
  const _StorageCleanupIssue();

  @override
  ConsumerState<_StorageCleanupIssue> createState() =>
      _StorageCleanupIssueState();
}

class _StorageCleanupIssueState extends ConsumerState<_StorageCleanupIssue> {
  bool _retrying = false;

  Future<void> _retry() async {
    setState(() => _retrying = true);
    try {
      await ref.read(localStorageServiceProvider).retryCleanup();
    } on AppFailure {
      // The service keeps the safe error visible until cleanup succeeds.
    } finally {
      if (mounted) setState(() => _retrying = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final issue = ref.watch(localStorageIssueProvider).asData?.value;
    if (issue == null) return const SizedBox.shrink();
    if (issue.kind == LocalStorageIssueKind.operation) {
      return ListTile(
        title: Text(context.l10n.historySettingsPageTitle11),
        subtitle: Text(context.l10n.historySettingsPageSubtitle4),
        trailing: TextButton(
          onPressed: ref.read(localStorageServiceProvider).acknowledgeIssue,
          child: Text(context.l10n.hiddenRulesPageChild2),
        ),
      );
    }
    return ListTile(
      title: Text(context.l10n.historySettingsPageTitle12),
      subtitle: Text(context.l10n.historySettingsPageSubtitle5),
      trailing: TextButton(
        onPressed: _retrying ? null : _retry,
        child: Text(
          _retrying
              ? context.l10n.historySettingsPageChild3
              : context.l10n.historySettingsPageChild4,
        ),
      ),
    );
  }
}

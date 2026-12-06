import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../../core/errors/app_failure.dart';
import '../../../core/storage/local_storage_service.dart';
import '../application/local_storage_providers.dart';

class StorageCleanupIssue extends ConsumerStatefulWidget {
  const StorageCleanupIssue({super.key});

  @override
  ConsumerState<StorageCleanupIssue> createState() =>
      StorageCleanupIssueState();
}

class StorageCleanupIssueState extends ConsumerState<StorageCleanupIssue> {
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

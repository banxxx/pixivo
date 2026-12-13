import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../../shared/widgets/app_modal.dart';
import '../../../shared/widgets/app_button.dart';
import '../../artworks/application/artwork_account_scope.dart';
import '../../history/application/history_controller.dart';
import '../../history/presentation/history_settings_page.dart';
import '../../history/presentation/storage_cleanup_issue.dart';

/// Separate metadata cleanup; image cache confirmation is the R2 dialog.
class StorageCacheSheet extends ConsumerStatefulWidget {
  const StorageCacheSheet({super.key});
  @override
  ConsumerState<StorageCacheSheet> createState() => _CacheState();
}

class _CacheState extends ConsumerState<StorageCacheSheet>
    with WidgetsBindingObserver {
  bool _busy = false;
  String? _message;
  Object? _operation;
  Object _session = Object();
  bool _resumed = true;
  bool get _active =>
      mounted && _resumed && ModalRoute.of(context)?.isCurrent == true;

  @override
  void initState() {
    super.initState();
    _resumed =
        WidgetsBinding.instance.lifecycleState == null ||
        WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed;
    WidgetsBinding.instance.addObserver(this);
  }

  void _invalidate() {
    if (!mounted) return;
    setState(() {
      _operation = null;
      _session = Object();
      _busy = false;
      _message = null;
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _resumed = state == AppLifecycleState.resumed;
    if (!_resumed) _invalidate();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _operation = null;
    super.dispose();
  }

  Future<void> _clear() async {
    if (!_active || _operation != null) return;
    final scope = ref.read(artworkAccountScopeProvider);
    final repository = ref.read(historyRepositoryProvider);
    final controller = ref.read(historyControllerProvider.notifier);
    final generation = controller.generation;
    final history = ref.read(historyControllerProvider);
    if (history.isLoading || history.isSaving) return;
    final operation = Object();
    setState(() {
      _session = Object();
      _operation = operation;
      _message = null;
    });
    bool current() =>
        mounted &&
        _resumed &&
        identical(_operation, operation) &&
        scope == ref.read(artworkAccountScopeProvider) &&
        identical(repository, ref.read(historyRepositoryProvider)) &&
        identical(controller, ref.read(historyControllerProvider.notifier)) &&
        generation == controller.generation;
    final s = context.l10n;
    final accepted = await showAppDialog<bool>(
      context: context,
      builder: (dialogContext) => Consumer(
        builder: (context, dialogRef, _) {
          dialogRef.watch(artworkAccountScopeProvider);
          dialogRef.watch(historyRepositoryProvider);
          final history = dialogRef.watch(historyControllerProvider);
          final valid = current() && !history.isLoading && !history.isSaving;
          void close(bool accepted) {
            if (!dialogContext.mounted ||
                ModalRoute.of(dialogContext)?.isCurrent != true) {
              return;
            }
            final now = dialogRef.read(historyControllerProvider);
            if (!accepted ||
                (valid && current() && !now.isLoading && !now.isSaving)) {
              Navigator.pop(dialogContext, accepted);
            }
          }

          return AlertDialog(
            scrollable: true,
            title: Text(s.historySettingsPageTitle10),
            content: Text(
              valid ? s.historySettingsPageMessage3 : s.cacheScopeExpired,
            ),
            actions: [
              AppButton(
                variant: AppButtonVariant.text,
                onPressed: () => close(false),
                child: Text(s.cancel),
              ),
              AppButton(
                key: const ValueKey('snapshot-confirm'),
                variant: AppButtonVariant.danger,
                onPressed: valid ? () => close(true) : null,
                child: Text(s.clear),
              ),
            ],
          );
        },
      ),
    );
    if (!current()) return;
    if (accepted != true || !_active) {
      _invalidate();
      return;
    }
    setState(() {
      _busy = true;
      _message = null;
    });
    String? result;
    try {
      final success = await controller.clearSnapshotsWithResult();
      if (!current()) return;
      result = success
          ? s.historySettingsPageContent
          : s.storageSettingsPageClear2;
    } catch (_) {
      result = s.storageSettingsPageClear2;
    }
    if (!current()) return;
    setState(() {
      _operation = null;
      _session = Object();
      _busy = false;
      _message = result;
    });
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(artworkAccountScopeProvider, (_, _) => _invalidate());
    ref.listen(historyRepositoryProvider, (_, _) => _invalidate());
    final s = context.l10n;
    final history = ref.watch(historyControllerProvider);
    final controller = ref.read(historyControllerProvider.notifier);
    final generation = controller.generation;
    final operation = _operation;
    final session = _session;
    ref.listen(historyControllerProvider, (_, _) {
      final next = ref.read(historyControllerProvider.notifier);
      if (!identical(controller, next) || generation != next.generation) {
        _invalidate();
      }
    });
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        20,
        8,
        20,
        24 + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            s.historySettingsPageTitle9,
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          const SizedBox(height: 12),
          const StorageCleanupIssue(),
          const HistoryOperationStatus(),
          if (_busy) const LinearProgressIndicator(),
          if (_message != null)
            Semantics(liveRegion: true, child: Text(_message!)),
          ListTile(
            key: const ValueKey('clear-snapshots'),
            title: Text(s.historySettingsPageTitle9),
            subtitle: Text(s.historySettingsPageSubtitle3),
            leading: const Icon(Icons.offline_bolt_outlined),
            onTap: _operation != null || history.isLoading || history.isSaving
                ? null
                : () {
                    if (_active &&
                        identical(operation, _operation) &&
                        identical(session, _session) &&
                        identical(
                          controller,
                          ref.read(historyControllerProvider.notifier),
                        ) &&
                        generation == controller.generation) {
                      _clear();
                    }
                  },
          ),
        ],
      ),
    );
  }
}

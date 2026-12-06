import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../../core/images/image_cache_service_provider.dart';
import '../../../shared/widgets/app_modal.dart';
import '../../artworks/application/artwork_account_scope.dart';
import '../../history/application/history_controller.dart';
import '../../history/presentation/history_settings_page.dart';
import '../../history/presentation/storage_cleanup_issue.dart';
import '../application/storage_usage_provider.dart';

/// Keeps image cleanup and metadata snapshots separate and explicitly confirmed.
class StorageCacheSheet extends ConsumerStatefulWidget {
  const StorageCacheSheet({super.key});
  @override
  ConsumerState<StorageCacheSheet> createState() => _CacheState();
}

class _CacheState extends ConsumerState<StorageCacheSheet> {
  bool _busy = false;
  String? _message;

  Future<void> _clear(bool snapshots) async {
    if (_busy) return;
    final scope = ref.read(artworkAccountScopeProvider);
    final s = context.l10n;
    final accepted = await showAppConfirmation(
      context: context,
      title: snapshots
          ? s.historySettingsPageTitle10
          : s.storageSettingsPageTitle,
      message: snapshots
          ? s.historySettingsPageMessage3
          : s.storageSettingsPageContent,
      confirmLabel: s.clear,
      cancelLabel: s.cancel,
      destructive: true,
    );
    if (!mounted ||
        accepted != true ||
        scope != ref.read(artworkAccountScopeProvider)) {
      return;
    }
    setState(() {
      _busy = true;
      _message = null;
    });
    String? result;
    try {
      if (snapshots) {
        await ref.read(historyControllerProvider.notifier).clearSnapshots();
        if (!mounted || scope != ref.read(artworkAccountScopeProvider)) {
          return;
        }
        if (ref.read(historyControllerProvider).error == null) {
          result = s.historySettingsPageContent;
        }
      } else {
        await ref.read(clearImageCacheProvider)();
        result = s.storageSettingsPageClear;
      }
    } catch (_) {
      result = s.storageSettingsPageClear2;
    }
    if (!mounted || scope != ref.read(artworkAccountScopeProvider)) return;
    ref.invalidate(imageCacheUsageProvider);
    setState(() {
      _busy = false;
      _message = result;
    });
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(artworkAccountScopeProvider, (_, _) {
      if (mounted) {
        setState(() {
          _busy = false;
          _message = null;
        });
      }
    });
    final s = context.l10n;
    final history = ref.watch(historyControllerProvider);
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
            s.storageCacheManage,
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          const SizedBox(height: 12),
          const StorageCleanupIssue(),
          const HistoryOperationStatus(),
          if (_busy) const LinearProgressIndicator(),
          if (_message != null)
            Semantics(liveRegion: true, child: Text(_message!)),
          ListTile(
            key: const ValueKey('clear-image-cache'),
            title: Text(s.storageSettingsPageTitle5),
            subtitle: Text(s.storageSettingsPageSubtitle4),
            leading: const Icon(Icons.cleaning_services_outlined),
            onTap: _busy ? null : () => _clear(false),
          ),
          ListTile(
            key: const ValueKey('clear-snapshots'),
            title: Text(s.historySettingsPageTitle9),
            subtitle: Text(s.historySettingsPageSubtitle3),
            leading: const Icon(Icons.offline_bolt_outlined),
            onTap: _busy || history.isLoading || history.isSaving
                ? null
                : () => _clear(true),
          ),
        ],
      ),
    );
  }
}

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../../core/images/image_cache_service_provider.dart';
import '../../../shared/widgets/app_modal.dart';
import '../../artworks/application/artwork_account_scope.dart';
import 'settings_sections.dart';

class StorageSettingsPage extends ConsumerStatefulWidget {
  const StorageSettingsPage({super.key});
  @override
  ConsumerState<StorageSettingsPage> createState() => _StorageState();
}

class _StorageState extends ConsumerState<StorageSettingsPage> {
  bool _busy = false;
  String? _message;
  Future<void> _clear() async {
    final scope = ref.read(artworkAccountScopeProvider);
    final accepted = await showAppConfirmation(
      context: context,
      title: context.l10n.storageSettingsPageTitle,
      message: context.l10n.storageSettingsPageContent,
      confirmLabel: context.l10n.clear,
      cancelLabel: context.l10n.cancel,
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
    String result;
    final strings = context.l10n;
    try {
      await ref.read(clearImageCacheProvider)();
      result = strings.storageSettingsPageClear;
    } catch (_) {
      result = strings.storageSettingsPageClear2;
    }
    if (mounted) {
      setState(() {
        _busy = false;
        _message = scope == ref.read(artworkAccountScopeProvider)
            ? result
            : null;
      });
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(context.l10n.settingsPageChildren)),
    body: ListView(
      children: [
        SettingsSection(
          title: context.l10n.storageSettingsPageTitle2,
          children: [
            SettingsLink(
              context.l10n.downloadSettingsPageTitle,
              '/settings/downloads',
              subtitle: context.l10n.storageSettingsPageSubtitle,
            ),
            SettingsLink(
              context.l10n.storageSettingsPageChildren,
              '/downloads',
            ),
          ],
        ),
        SettingsSection(
          title: context.l10n.storageSettingsPageTitle3,
          children: [
            SettingsLink(
              context.l10n.historySettingsPageTitle,
              '/settings/history',
              subtitle: context.l10n.storageSettingsPageSubtitle2,
            ),
          ],
        ),
        SettingsSection(
          title: context.l10n.storageSettingsPageTitle4,
          children: [
            ListTile(
              title: Text(context.l10n.downloadSettingsPageTitle3),
              subtitle: Text(context.l10n.storageSettingsPageSubtitle3),
            ),
            ListTile(
              title: Text(context.l10n.storageSettingsPageTitle5),
              subtitle: Text(
                _message ?? context.l10n.storageSettingsPageSubtitle4,
              ),
              trailing: _busy
                  ? const SizedBox.square(
                      dimension: 20,
                      child: CircularProgressIndicator(),
                    )
                  : const Icon(Icons.cleaning_services_outlined),
              onTap: _busy ? null : _clear,
            ),
          ],
        ),
        const SizedBox(height: 24),
      ],
    ),
  );
}

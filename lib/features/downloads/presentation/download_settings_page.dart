import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../application/download_controller.dart';
import '../domain/download_models.dart';
import 'download_labels.dart';

Future<void> showDownloadSettings(BuildContext context) =>
    showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (_) =>
          const SingleChildScrollView(child: DownloadSettingsContent()),
    );

class DownloadSettingsPage extends StatelessWidget {
  const DownloadSettingsPage({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(context.l10n.downloadSettingsPageTitle),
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
    body: const SafeArea(
      top: false,
      child: SingleChildScrollView(
        child: DownloadSettingsContent(showTitle: false),
      ),
    ),
  );
}

class DownloadSettingsContent extends ConsumerWidget {
  const DownloadSettingsContent({this.showTitle = true, super.key});

  final bool showTitle;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(downloadControllerProvider);
    final controller = ref.read(downloadControllerProvider.notifier);
    final preferences = state.preferences;
    final enabled = state.isReady && !state.isLoading && !state.isBusy;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (showTitle) ...[
            Text(
              context.l10n.downloadSettingsPageTitle,
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 12),
          ],
          if (state.isLoading || state.isBusy) const LinearProgressIndicator(),
          if (state.error case final error?)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Text(
                downloadFailureLabel(error),
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ),
          SwitchListTile(
            key: const ValueKey('downloads-wifi-only'),
            contentPadding: EdgeInsets.zero,
            title: Text(context.l10n.downloadSettingsPageTitle2),
            subtitle: Text(context.l10n.downloadSettingsPageSubtitle),
            value: preferences.wifiOnly,
            onChanged: enabled
                ? (value) => controller.setPreferences(
                    preferences.copyWith(wifiOnly: value),
                  )
                : null,
          ),
          const SizedBox(height: 16),
          Text(
            context.l10n.downloadSettingsPageChildren,
            style: Theme.of(context).textTheme.titleSmall,
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            children: [
              for (var count = 1; count <= 4; count++)
                ChoiceChip(
                  label: Text('$count'),
                  selected: preferences.maxConcurrent == count,
                  onSelected: enabled
                      ? (_) => controller.setPreferences(
                          preferences.copyWith(maxConcurrent: count),
                        )
                      : null,
                ),
            ],
          ),
          const SizedBox(height: 20),
          Text(
            context.l10n.downloadSettingsPageChildren2,
            style: Theme.of(context).textTheme.titleSmall,
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            children: [
              for (final quality in DownloadQuality.values)
                ChoiceChip(
                  label: Text(downloadQualityLabel(quality)),
                  selected: preferences.quality == quality,
                  onSelected: enabled
                      ? (_) => controller.setPreferences(
                          preferences.copyWith(quality: quality),
                        )
                      : null,
                ),
            ],
          ),
          const SizedBox(height: 20),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: Icon(Icons.folder_outlined),
            title: Text(context.l10n.downloadSettingsPageTitle3),
            subtitle: Text(context.l10n.downloadSettingsPageSubtitle2),
          ),
        ],
      ),
    );
  }
}

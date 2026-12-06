import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../../shared/widgets/app_segmented_control.dart';
import '../domain/app_preferences.dart';
import '../application/app_preferences_provider.dart';
import 'settings_sections.dart';
import 'settings_scaffold.dart';
import 'settings_row.dart';

class NetworkSettingsPage extends ConsumerWidget {
  const NetworkSettingsPage({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    listenPreferenceErrors(context, ref);
    final state = ref.watch(appPreferencesProvider), p = state.value;
    final enabled = !state.busy && !state.restoreFailed;
    final controller = ref.read(appPreferencesProvider.notifier);
    return SettingsScaffold(
      title: context.l10n.networkSettingsPageTitle,
      subtitle: context.l10n.networkOverviewDescription,
      children: [
        const PreferenceStatus(),
        SettingsSection(
          title: context.l10n.networkSettingsPageTitle2,
          children: [
            SettingsRow(
              title: context.l10n.networkSettingsPageTitle3,
              subtitle: context.l10n.networkSettingsPageSubtitle,
              leading: const SettingsIcon(
                glyph: AppGlyph.globe,
                tone: AppIconTone.sky,
              ),
            ),
          ],
        ),
        SettingsSection(
          title: context.l10n.networkSettingsPageTitle4,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
              child: AppSegmentedControl<ListImageQuality>(
                options: {
                  ListImageQuality.medium:
                      context.l10n.networkSettingsPageTitle5,
                  ListImageQuality.large:
                      context.l10n.networkSettingsPageTitle6,
                },
                value: p.listQuality,
                onChanged: enabled
                    ? (v) => controller.update(p.copyWith(listQuality: v))
                    : null,
              ),
            ),
            _Explanation(
              p.listQuality == ListImageQuality.medium
                  ? context.l10n.networkSettingsPageSubtitle2
                  : context.l10n.networkSettingsPageSubtitle3,
            ),
          ],
        ),
        SettingsSection(
          title: context.l10n.networkSettingsPageTitle7,
          children: [
            SettingsSwitch(
              key: const ValueKey('cellular-preload-setting'),
              title: context.l10n.networkSettingsPageTitle8,
              subtitle: context.l10n.networkSettingsPageSubtitle4,
              leading: const SettingsIcon(
                glyph: AppGlyph.images,
                tone: AppIconTone.amber,
              ),
              value: p.cellularPreload,
              onChanged: enabled
                  ? (v) => controller.update(p.copyWith(cellularPreload: v))
                  : null,
            ),
            _Explanation(context.l10n.networkSettingsPageSubtitle5),
          ],
        ),
        SettingsSection(
          title: context.l10n.networkSettingsPageTitle9,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
              child: AppSegmentedControl<AnimationAutoplay>(
                options: {
                  AnimationAutoplay.never: context.l10n.close,
                  AnimationAutoplay.wifi:
                      context.l10n.networkSettingsPageTitle10,
                  AnimationAutoplay.always:
                      context.l10n.networkSettingsPageTitle11,
                },
                value: p.autoplay,
                onChanged: enabled
                    ? (v) => controller.update(p.copyWith(autoplay: v))
                    : null,
              ),
            ),
            _Explanation(context.l10n.networkSettingsPageSubtitle6),
          ],
        ),
      ],
    );
  }
}

class _Explanation extends StatelessWidget {
  const _Explanation(this.text);
  final String text;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
    child: Text(text, style: Theme.of(context).textTheme.bodySmall),
  );
}

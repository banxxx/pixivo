import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../application/app_preferences_provider.dart';
import '../../translation/application/translation_controller.dart';
import '../domain/app_preferences.dart';
import 'settings_row.dart';
import 'settings_scaffold.dart';
import 'settings_sections.dart';

class SettingsPage extends ConsumerWidget {
  const SettingsPage({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(appPreferencesProvider);
    final translation = ref.watch(translationControllerProvider);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (context.mounted) {
        ref.read(translationControllerProvider.notifier).load();
      }
    });
    final appearance = state.busy || state.restoreFailed
        ? null
        : switch (state.value.appearance) {
            AppAppearance.system => context.l10n.followSystem,
            AppAppearance.light => context.l10n.lightAppearance,
            AppAppearance.dark => context.l10n.darkAppearance,
          };
    return SettingsScaffold(
      title: context.l10n.settings,
      subtitle: context.l10n.settingsOverviewDescription,
      children: [
        SettingsSection(
          title: context.l10n.settingsPageTitle,
          children: [
            SettingsLink(
              context.l10n.accountPageChildren,
              '/settings/account',
              leading: const SettingsIcon(
                icon: Icons.verified_user_outlined,
                tone: AppIconTone.sage,
              ),
            ),
            SettingsLink(
              context.l10n.privacyTitle,
              '/settings/history',
              leading: const SettingsIcon(
                glyph: AppGlyph.eyeOff,
                tone: AppIconTone.sky,
              ),
            ),
          ],
        ),
        SettingsSection(
          title: context.l10n.settingsPageTitle2,
          children: [
            SettingsLink(
              context.l10n.contentPreferencesPageTitle,
              '/settings/content',
              leading: const SettingsIcon(
                glyph: AppGlyph.sliders,
                tone: AppIconTone.violet,
              ),
            ),
            SettingsLink(
              context.l10n.displayTitle,
              '/settings/display',
              leading: const SettingsIcon(
                glyph: AppGlyph.images,
                tone: AppIconTone.sky,
              ),
            ),
            SettingsLink(
              context.l10n.interactionTitle,
              '/settings/interaction',
              leading: const SettingsIcon(
                glyph: AppGlyph.pointerClick,
                tone: AppIconTone.sky,
              ),
            ),
          ],
        ),
        SettingsSection(
          title: context.l10n.aboutPageTitle2,
          children: [
            SettingsLink(
              context.l10n.settingsPageChildren,
              '/settings/storage',
              leading: const SettingsIcon(
                glyph: AppGlyph.download,
                tone: AppIconTone.green,
              ),
            ),
            SettingsLink(
              context.l10n.appearanceAndLanguage,
              '/settings/appearance',
              value: appearance,
              leading: const SettingsIcon(
                glyph: AppGlyph.appearance,
                tone: AppIconTone.sky,
              ),
            ),
            SettingsLink(
              context.l10n.networkSettingsPageTitle,
              '/settings/network',
              leading: const SettingsIcon(
                glyph: AppGlyph.globe,
                tone: AppIconTone.sky,
              ),
            ),
            SettingsLink(
              context.l10n.translationTitle,
              '/settings/translation',
              value: translation.loading || translation.mustReload
                  ? null
                  : translation.directory.active?.selectedModel ??
                        (translation.directory.vendors.isEmpty
                            ? context.l10n.translationUnconfigured
                            : context.l10n.translationPending),
              leading: const SettingsIcon(
                glyph: AppGlyph.sparkles,
                tone: AppIconTone.violet,
              ),
            ),
            SettingsLink(
              context.l10n.feedbackTitle,
              '/settings/feedback',
              leading: const SettingsIcon(
                glyph: AppGlyph.feedbackCheck,
                tone: AppIconTone.sky,
              ),
            ),
            SettingsLink(
              context.l10n.aboutPageTitle,
              '/settings/about',
              leading: const SettingsIcon(
                glyph: AppGlyph.info,
                tone: AppIconTone.accent,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

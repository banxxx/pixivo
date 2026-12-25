import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../auth/application/auth_providers.dart';
import '../../translation/application/translation_controller.dart';
import '../application/app_preferences_provider.dart';
import '../domain/app_preferences.dart';
import '../domain/interaction_preferences.dart';
import 'settings_row.dart';
import 'settings_scaffold.dart';
import 'settings_sections.dart';

class SettingsPage extends ConsumerWidget {
  const SettingsPage({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final signedIn = ref.watch(authStateProvider.select((s) => s.hasSession));
    final state = ref.watch(appPreferencesProvider);
    final translation = ref.watch(translationControllerProvider);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (context.mounted) {
        ref.read(translationControllerProvider.notifier).load();
      }
    });
    final preferencesReady = !state.busy && !state.restoreFailed;
    final appearance = state.busy || state.restoreFailed
        ? null
        : switch (state.value.appearance) {
            AppAppearance.system => context.l10n.followSystem,
            AppAppearance.light => context.l10n.lightAppearance,
            AppAppearance.dark => context.l10n.darkAppearance,
          };
    final backgroundPrivacy = preferencesReady
        ? state.value.backgroundPrivacy
              ? context.l10n.settingsEnabled
              : context.l10n.settingsDisabled
        : null;
    final display = state.value.artworkDisplay;
    final displaySummary = !preferencesReady
        ? null
        : display.pureImages
        ? context.l10n.displayPure
        : [
            context.l10n.displayColumnCount(
              display.preferredColumns(MediaQuery.sizeOf(context).width),
            ),
            if (display.showTitle) context.l10n.displayArtworkTitle,
            if (!display.showTitle && display.showAuthor)
              context.l10n.displayAuthor,
          ].join(' · ');
    final interaction = state.value.interaction;
    final interactionSummary = preferencesReady
        ? '${_startupLabel(context, interaction.startup)} · ${_bookmarkRangeLabel(context, interaction.bookmarkRange)}'
        : null;
    return SettingsScaffold(
      overview: true,
      title: context.l10n.settings,
      subtitle: context.l10n.settingsOverviewDescription,
      children: [
        SettingsSection(
          overview: true,
          title: context.l10n.settingsGroupAccountPrivacy,
          children: [
            SettingsLink(
              context.l10n.accountPageChildren,
              '/settings/account',
              value: signedIn ? context.l10n.signedIn : null,
              leading: const SettingsIcon(
                glyph: AppGlyph.shieldCheck,
                tone: AppIconTone.sage,
              ),
            ),
            SettingsLink(
              context.l10n.privacyTitle,
              '/settings/history',
              value: backgroundPrivacy,
              leading: const SettingsIcon(
                glyph: AppGlyph.eyeOff,
                tone: AppIconTone.sky,
              ),
            ),
          ],
        ),
        SettingsSection(
          overview: true,
          title: context.l10n.settingsGroupBrowsingContent,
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
              value: displaySummary,
              leading: const SettingsIcon(
                glyph: AppGlyph.imageFilled,
                tone: AppIconTone.accent,
              ),
            ),
            SettingsLink(
              context.l10n.interactionTitle,
              '/settings/interaction',
              value: interactionSummary,
              leading: const SettingsIcon(
                glyph: AppGlyph.sliders,
                tone: AppIconTone.accent,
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
                glyph: AppGlyph.language,
                tone: AppIconTone.accent,
              ),
            ),
          ],
        ),
        SettingsSection(
          overview: true,
          title: context.l10n.settingsGroupApplication,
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
              context.l10n.feedbackTitle,
              '/settings/feedback',
              leading: const SettingsIcon(
                glyph: AppGlyph.messageSquare,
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

String _startupLabel(BuildContext context, StartupDestination destination) =>
    switch (destination) {
      StartupDestination.recommended => context.l10n.startupRecommended,
      StartupDestination.lastHome => context.l10n.startupLast,
      StartupDestination.illustration => context.l10n.startupIllustration,
      StartupDestination.manga => context.l10n.startupManga,
      StartupDestination.animation => context.l10n.startupAnimation,
      StartupDestination.novel => context.l10n.startupNovel,
      StartupDestination.discover => context.l10n.startupDiscover,
      StartupDestination.profile => context.l10n.startupProfile,
    };

String _bookmarkRangeLabel(BuildContext context, DefaultBookmarkRange range) =>
    switch (range) {
      DefaultBookmarkRange.public => context.l10n.publicVisibility,
      DefaultBookmarkRange.private => context.l10n.privateVisibility,
      DefaultBookmarkRange.lastUsed => context.l10n.interactionLastRange,
    };

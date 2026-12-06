import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../../shared/widgets/app_segmented_control.dart';
import '../application/app_preferences_provider.dart';
import '../domain/app_preferences.dart';
import '../application/viewing_preferences.dart';
import 'settings_sections.dart';
import 'settings_scaffold.dart';
import 'settings_row.dart';
import 'theme_preview.dart';
import '../../artworks/application/artwork_account_scope.dart';
import '../../novels/application/novel_reading_providers.dart';
import '../../novels/domain/novel_reading.dart';

class AppearancePage extends ConsumerWidget {
  const AppearancePage({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    listenPreferenceErrors(context, ref);
    final state = ref.watch(appPreferencesProvider), p = state.value;
    final controller = ref.read(appPreferencesProvider.notifier);
    final enabled = !state.busy && !state.restoreFailed;
    final viewing = ref.watch(viewingPreferencesProvider);
    return SettingsScaffold(
      title: context.l10n.appearanceAndLanguage,
      subtitle: context.l10n.appearanceOverviewDescription,
      children: [
        const PreferenceStatus(),
        const ThemePreview(),
        SettingsSection(
          title: context.l10n.appearancePageTitle,
          children: [
            SettingsRow(
              title: context.l10n.themeSettingLabel,
              leading: const SettingsIcon(
                glyph: AppGlyph.appearance,
                tone: AppIconTone.amber,
              ),
              control: AppSegmentedControl<AppAppearance>(
                options: {
                  AppAppearance.system: context.l10n.systemAppearanceShort,
                  AppAppearance.light: context.l10n.lightAppearance,
                  AppAppearance.dark: context.l10n.darkAppearance,
                },
                value: p.appearance,
                onChanged: enabled
                    ? (v) => controller.update(p.copyWith(appearance: v))
                    : null,
              ),
            ),
            SettingsSwitch(
              key: const ValueKey('viewing-immersive-setting'),
              title: context.l10n.appearancePageTitle8,
              subtitle: context.l10n.appearancePageSubtitle3,
              leading: const SettingsIcon(
                icon: Icons.fullscreen,
                tone: AppIconTone.sky,
              ),
              value: viewing.immersiveArtwork,
              onChanged: viewing.isRestoring || viewing.isSaving
                  ? null
                  : ref.read(immersiveArtworkProvider.notifier).setEnabled,
            ),
            if (viewing.isSaving) const LinearProgressIndicator(),
            if (viewing.failure != null)
              ListTile(
                title: Text(context.l10n.appearancePageTitle9),
                trailing: TextButton(
                  onPressed: () => ref.invalidate(viewingPreferencesProvider),
                  child: Text(context.l10n.reload),
                ),
              ),
          ],
        ),
        SettingsSection(
          title: context.l10n.appearancePageTitle2,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
              child: AppSegmentedControl<MotionPreference>(
                options: {
                  MotionPreference.system: context.l10n.followSystem,
                  MotionPreference.reduce: context.l10n.appearancePageTitle4,
                  MotionPreference.full: context.l10n.appearancePageTitle5,
                },
                value: p.motion,
                onChanged: enabled
                    ? (v) => controller.update(p.copyWith(motion: v))
                    : null,
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
              child: Text(switch (p.motion) {
                MotionPreference.system => context.l10n.appearancePageTitle3,
                MotionPreference.reduce => context.l10n.appearancePageSubtitle,
                MotionPreference.full => context.l10n.appearancePageTitle5,
              }, style: Theme.of(context).textTheme.bodySmall),
            ),
          ],
        ),
        SettingsSection(
          title: context.l10n.appearancePageTitle7,
          children: [
            _NovelPreferences(
              key: ValueKey(ref.watch(artworkAccountScopeProvider)),
            ),
          ],
        ),
        SettingsSection(
          title: context.l10n.appearancePageTitle6,
          children: [
            SettingsLink(
              context.l10n.languageSettings,
              '/settings/language',
              leading: const SettingsIcon(
                glyph: AppGlyph.language,
                tone: AppIconTone.sky,
              ),
              subtitle: p.followSystemLanguage
                  ? context.l10n.appearancePageSubtitle2
                  : context.l10n.simplifiedChinese,
            ),
          ],
        ),
      ],
    );
  }
}

class _NovelPreferences extends ConsumerStatefulWidget {
  const _NovelPreferences({super.key});
  @override
  ConsumerState<_NovelPreferences> createState() => _NovelPreferencesState();
}

class _NovelPreferencesState extends ConsumerState<_NovelPreferences> {
  bool _saving = false;

  Future<void> _save(NovelReadingPreferences value) async {
    if (_saving) return;
    setState(() => _saving = true);
    await ref.read(novelReadingProvider.notifier).savePreferences(value);
    if (mounted) setState(() => _saving = false);
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(novelReadingProvider);
    final p = state.library?.preferences;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (state.isLoading || _saving) const LinearProgressIndicator(),
        if (state.failure != null)
          TextButton(
            onPressed: _saving
                ? null
                : () => ref.invalidate(novelReadingProvider),
            child: Text(context.l10n.appearancePageChild),
          ),
        if (p != null) ...[
          SettingsRow(
            title: context.l10n.novelFontSizeLabel,
            leading: const SettingsIcon(
              icon: Icons.text_fields,
              tone: AppIconTone.violet,
            ),
            control: Row(
              children: [
                IconButton(
                  tooltip: context.l10n.appearancePageTooltip,
                  onPressed: _saving || p.fontSize <= 14
                      ? null
                      : () => _save(
                          NovelReadingPreferences(
                            fontSize: (p.fontSize - 1).clamp(14, 32),
                            theme: p.theme,
                          ),
                        ),
                  icon: const Icon(Icons.remove, size: 18),
                ),
                Expanded(
                  child: Text(
                    context.l10n.appearancePageChildren3(
                      p.fontSize.round().toString(),
                    ),
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ),
                IconButton(
                  tooltip: context.l10n.appearancePageTooltip2,
                  onPressed: _saving || p.fontSize >= 32
                      ? null
                      : () => _save(
                          NovelReadingPreferences(
                            fontSize: (p.fontSize + 1).clamp(14, 32),
                            theme: p.theme,
                          ),
                        ),
                  icon: const Icon(Icons.add, size: 18),
                ),
              ],
            ),
          ),
          SettingsRow(
            title: context.l10n.novelBackgroundLabel,
            leading: const SettingsIcon(
              glyph: AppGlyph.book,
              tone: AppIconTone.amber,
            ),
            control: AppSegmentedControl<NovelTheme>(
              options: {
                NovelTheme.paper: context.l10n.paperTheme,
                NovelTheme.sepia: context.l10n.sepiaTheme,
                NovelTheme.night: context.l10n.nightTheme,
              },
              value: p.theme,
              onChanged: _saving
                  ? null
                  : (theme) => _save(
                      NovelReadingPreferences(
                        fontSize: p.fontSize,
                        theme: theme,
                      ),
                    ),
            ),
          ),
        ],
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
          child: Text(
            context.l10n.appearancePageChildren2,
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ),
      ],
    );
  }
}

class LanguageSettingsPage extends ConsumerStatefulWidget {
  const LanguageSettingsPage({super.key});
  @override
  ConsumerState<LanguageSettingsPage> createState() => _LanguageState();
}

class _LanguageState extends ConsumerState<LanguageSettingsPage> {
  bool? _system;
  ContentLanguage? _content;
  @override
  Widget build(BuildContext context) {
    listenPreferenceErrors(context, ref);
    final state = ref.watch(appPreferencesProvider), p = state.value;
    final enabled = !state.busy && !state.restoreFailed;
    return Scaffold(
      appBar: AppBar(
        title: Text(context.l10n.languageSettings),
        actions: [
          TextButton(
            onPressed: enabled
                ? () async {
                    final ok = await ref
                        .read(appPreferencesProvider.notifier)
                        .update(
                          p.copyWith(
                            followSystemLanguage: _system,
                            contentLanguage: _content,
                          ),
                        );
                    if (context.mounted && ok) Navigator.of(context).pop();
                  }
                : null,
            child: Text(context.l10n.done),
          ),
        ],
      ),
      body: ListView(
        children: [
          const PreferenceStatus(),
          SettingsSection(
            title: context.l10n.appearancePageTitle10,
            children: [
              for (final system in [true, false])
                SettingsChoice(
                  title: Text(
                    system
                        ? context.l10n.followSystem
                        : context.l10n.simplifiedChinese,
                  ),
                  selected: (_system ?? p.followSystemLanguage) == system,
                  onTap: enabled
                      ? () => setState(() => _system = system)
                      : null,
                ),
              ListTile(subtitle: Text(context.l10n.appearancePageSubtitle4)),
            ],
          ),
          SettingsSection(
            title: context.l10n.appearancePageTitle11,
            children: [
              for (final language in ContentLanguage.values)
                SettingsChoice(
                  title: Text(switch (language) {
                    ContentLanguage.simplifiedChinese =>
                      context.l10n.simplifiedChinese,
                    ContentLanguage.japanese => context.l10n.japanese,
                    ContentLanguage.english => context.l10n.english,
                  }),
                  selected: (_content ?? p.contentLanguage) == language,
                  onTap: enabled
                      ? () => setState(() => _content = language)
                      : null,
                ),
              ListTile(subtitle: Text(context.l10n.appearancePageSubtitle5)),
            ],
          ),
        ],
      ),
    );
  }
}

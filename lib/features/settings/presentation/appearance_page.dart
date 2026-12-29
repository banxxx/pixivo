import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../../shared/widgets/app_button.dart';
import '../../../shared/widgets/app_modal.dart';
import '../../../shared/widgets/app_notice.dart';
import '../../../shared/widgets/app_segmented_control.dart';
import '../../../shared/widgets/app_switch.dart';
import '../../../shared/widgets/app_glyph.dart';
import '../../artworks/application/artwork_account_scope.dart';
import '../application/app_preferences_provider.dart';
import '../application/viewing_preferences.dart';
import '../domain/app_preferences.dart';
import 'appearance_components.dart';
import 'appearance_language_sheet.dart';
import 'appearance_reading_controls.dart';
import 'privacy_settings_components.dart';
import 'settings_sections.dart';
import 'settings_scaffold.dart';
import 'settings_row.dart';
import 'theme_preview.dart';

class AppearancePage extends ConsumerStatefulWidget {
  const AppearancePage({super.key});
  @override
  ConsumerState<AppearancePage> createState() => _AppearanceState();
}

class _AppearanceState extends ConsumerState<AppearancePage> {
  AppPreferences Function(AppPreferences)? _retry;
  bool? _viewingRetry;

  Future<void> _save(AppPreferences Function(AppPreferences) change) async {
    final state = ref.read(appPreferencesProvider);
    if (state.busy || state.restoreFailed) return;
    setState(() => _retry = null);
    final ok = await ref
        .read(appPreferencesProvider.notifier)
        .update(change(state.value));
    if (mounted && !ok) setState(() => _retry = change);
  }

  Future<void> _immersive(bool value) async {
    final state = ref.read(viewingPreferencesProvider);
    if (state.isRestoring ||
        state.isSaving ||
        state.failure == ViewingPreferencesFailure.restore) {
      return;
    }
    setState(() => _viewingRetry = null);
    await ref.read(viewingPreferencesProvider.notifier).setEnabled(value);
    if (mounted &&
        ref.read(viewingPreferencesProvider).failure ==
            ViewingPreferencesFailure.save) {
      setState(() => _viewingRetry = value);
    }
  }

  Future<void> _language(bool content) => showAppBottomSheet<void>(
    context: context,
    showDragHandle: false,
    backgroundColor: Colors.transparent,
    builder: (_) => AppearanceLanguageSheet(content: content),
  );

  @override
  Widget build(BuildContext context) {
    final s = context.l10n;
    final state = ref.watch(appPreferencesProvider), p = state.value;
    final enabled = !state.busy && !state.restoreFailed;
    final viewing = ref.watch(viewingPreferencesProvider);
    final colors = Theme.of(context).colorScheme;
    final stackLanguage =
        MediaQuery.sizeOf(context).width < 360 ||
        MediaQuery.textScalerOf(context).scale(13) > 16;
    Widget languageRow({
      required String key,
      required String title,
      required String subtitle,
      required AppGlyph glyph,
      required String value,
      required bool content,
    }) => PrivacySettingsRow(
      key: ValueKey(key),
      title: title,
      subtitle: stackLanguage ? '$subtitle\n$value' : subtitle,
      glyph: glyph,
      tone: AppIconTone.sky,
      onTap: enabled ? () => _language(content) : null,
      chevron: stackLanguage,
      trailing: stackLanguage
          ? null
          : Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 72),
                  child: Text(
                    value,
                    textAlign: TextAlign.end,
                    style: TextStyle(
                      fontSize: 13,
                      height: 19 / 13,
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                AppGlyphIcon(
                  AppGlyph.chevronRight,
                  size: 18,
                  color: colors.brightness == Brightness.dark
                      ? colors.outline
                      : const Color(0xFFA7ADB7),
                ),
              ],
            ),
    );
    return Stack(
      children: [
        SettingsScaffold(
          title: s.appearanceAndLanguage,
          subtitle: s.appearanceOverviewDescription,
          children: [
            const ThemePreview(),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 10, 20, 0),
              child: Column(
                children: [
                  AppearanceGroup(
                    title: s.appearanceGroupTitle,
                    children: [
                      AppearanceControlRow(
                        key: const ValueKey('appearance-theme-row'),
                        title: s.themeSettingLabel,
                        subtitle: s.appearanceDisplayMode,
                        glyph: AppGlyph.appearance,
                        tone: AppIconTone.amber,
                        control: AppSegmentedControl<AppAppearance>(
                          compact: true,
                          outlinedSelection: true,
                          options: {
                            AppAppearance.system: s.systemAppearanceShort,
                            AppAppearance.light: s.lightAppearance,
                            AppAppearance.dark: s.darkAppearance,
                          },
                          value: p.appearance,
                          onChanged: enabled
                              ? (v) => _save(
                                  (latest) => latest.copyWith(appearance: v),
                                )
                              : null,
                        ),
                      ),
                      const SizedBox(height: 1),
                      AppearanceReadingControls(
                        key: ValueKey(ref.watch(artworkAccountScopeProvider)),
                      ),
                      const SizedBox(height: 1),
                      AppearanceControlRow(
                        key: const ValueKey('appearance-motion-row'),
                        title: s.appearancePageTitle4,
                        subtitle: s.appearanceReduceMotionNote,
                        glyph: AppGlyph.activity,
                        tone: AppIconTone.accent,
                        width: 48,
                        onLabelTap: enabled
                            ? () => showAppBottomSheet<void>(
                                context: context,
                                showDragHandle: false,
                                backgroundColor: Colors.transparent,
                                builder: (_) => const _MotionSheet(),
                              )
                            : null,
                        control: Semantics(
                          label: s.appearancePageTitle4,
                          child: AppSwitch(
                            inactiveBorder: colors.brightness == Brightness.dark
                                ? colors.outline
                                : null,
                            value: MediaQuery.disableAnimationsOf(context),
                            onChanged: enabled
                                ? (value) => _save(
                                    (latest) => latest.copyWith(
                                      motion: value
                                          ? MotionPreference.reduce
                                          : MotionPreference.full,
                                    ),
                                  )
                                : null,
                          ),
                        ),
                      ),
                      PrivacySettingsRow(
                        key: const ValueKey('viewing-immersive-setting'),
                        title: s.appearanceImmersive,
                        subtitle: s.appearanceImmersiveNote,
                        glyph: AppGlyph.scan,
                        tone: AppIconTone.sky,
                        value: viewing.immersiveArtwork,
                        onChanged:
                            viewing.isRestoring ||
                                viewing.isSaving ||
                                viewing.failure ==
                                    ViewingPreferencesFailure.restore
                            ? null
                            : _immersive,
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  AppearanceGroup(
                    title: s.appearancePageTitle6,
                    children: [
                      languageRow(
                        key: 'appearance-interface-language',
                        title: s.appearancePageTitle10,
                        subtitle: s.appearanceInterfaceLanguageSubtitle,
                        glyph: AppGlyph.language,
                        value: p.followSystemLanguage
                            ? s.followSystem
                            : s.simplifiedChinese,
                        content: false,
                      ),
                      const SizedBox(height: 1),
                      languageRow(
                        key: 'appearance-content-language',
                        title: s.appearanceContentLanguage,
                        subtitle: s.appearanceContentLanguageSubtitle,
                        glyph: AppGlyph.globe,
                        value: switch (p.contentLanguage) {
                          ContentLanguage.original =>
                            s.appearanceOriginalLanguage,
                          ContentLanguage.simplifiedChinese =>
                            s.simplifiedChinese,
                          ContentLanguage.japanese => s.japanese,
                          ContentLanguage.english => s.english,
                        },
                        content: true,
                      ),
                    ],
                  ),
                  if (state.restoreFailed) const PreferenceStatus(),
                  if (state.busy || viewing.isSaving || viewing.isRestoring)
                    const LinearProgressIndicator(),
                  if (viewing.failure != null) ...[
                    const SizedBox(height: 10),
                    AppNotice(
                      message: s.appearancePageTitle9,
                      action: _viewingRetry != null ? s.retry : s.reload,
                      onAction: viewing.isSaving
                          ? null
                          : () {
                              final retry = _viewingRetry;
                              if (retry != null) {
                                _immersive(retry);
                              } else {
                                ref.invalidate(viewingPreferencesProvider);
                              }
                            },
                    ),
                  ],
                  if (_retry != null) const SizedBox(height: 80),
                ],
              ),
            ),
          ],
        ),
        if (_retry != null)
          Positioned(
            left: 16,
            right: 16,
            bottom: MediaQuery.paddingOf(context).bottom + 16,
            child: AppNotice(
              message: s.appearancePreferenceSaveFailed,
              action: s.retry,
              onAction: enabled ? () => _save(_retry!) : null,
            ),
          ),
      ],
    );
  }
}

class _MotionSheet extends ConsumerStatefulWidget {
  const _MotionSheet();
  @override
  ConsumerState<_MotionSheet> createState() => _MotionSheetState();
}

class _MotionSheetState extends ConsumerState<_MotionSheet> {
  MotionPreference? _retry;
  Future<void> _save(MotionPreference motion) async {
    final state = ref.read(appPreferencesProvider);
    if (state.busy || state.restoreFailed) return;
    setState(() => _retry = null);
    final ok = await ref
        .read(appPreferencesProvider.notifier)
        .update(state.value.copyWith(motion: motion));
    if (mounted && !ok) setState(() => _retry = motion);
  }

  @override
  Widget build(BuildContext context) {
    final s = context.l10n;
    final state = ref.watch(appPreferencesProvider);
    return AppearanceSheetFrame(
      title: s.appearancePageTitle2,
      busy: state.busy,
      footer: AppButton(
        onPressed: state.busy ? null : () => Navigator.pop(context),
        child: Text(s.done),
      ),
      children: [
        for (final entry in {
          MotionPreference.system: s.followSystem,
          MotionPreference.reduce: s.appearancePageTitle4,
          MotionPreference.full: s.appearancePageTitle5,
        }.entries)
          AppearanceChoice(
            label: entry.value,
            selected: state.value.motion == entry.key,
            onTap: state.busy || state.restoreFailed
                ? null
                : () => _save(entry.key),
          ),
        const SizedBox(height: 8),
        Text(
          s.appearancePageTitle3,
          style: Theme.of(context).textTheme.bodySmall,
        ),
        if (state.restoreFailed) const PreferenceStatus(),
        if (_retry != null)
          AppNotice(
            message: s.appearancePreferenceSaveFailed,
            action: s.retry,
            onAction: state.busy || state.restoreFailed
                ? null
                : () => _save(_retry!),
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
                    ContentLanguage.original =>
                      context.l10n.appearanceOriginalLanguage,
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

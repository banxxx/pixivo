import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../../shared/widgets/app_button.dart';
import '../../../shared/widgets/app_notice.dart';
import '../../../shared/widgets/app_surface.dart';
import '../application/app_preferences_provider.dart';
import '../domain/app_preferences.dart';
import 'appearance_components.dart';
import 'settings_sections.dart';

String contentLanguageLabel(BuildContext context, ContentLanguage value) =>
    switch (value) {
      ContentLanguage.original => context.l10n.appearanceOriginalLanguage,
      ContentLanguage.simplifiedChinese =>
        context.l10n.appearanceContentChinese,
      ContentLanguage.japanese => context.l10n.appearanceContentJapanese,
      ContentLanguage.english => context.l10n.appearanceContentEnglish,
    };

/// Each opening owns one draft and commits only its own preference field.
class AppearanceLanguageSheet extends ConsumerStatefulWidget {
  const AppearanceLanguageSheet({this.content = false, super.key});
  final bool content;
  @override
  ConsumerState<AppearanceLanguageSheet> createState() => _LanguageSheetState();
}

class _LanguageSheetState extends ConsumerState<AppearanceLanguageSheet> {
  late bool _system;
  late ContentLanguage _content;
  bool _saving = false, _failed = false;

  @override
  void initState() {
    super.initState();
    final value = ref.read(appPreferencesProvider).value;
    _system = value.followSystemLanguage;
    _content = value.contentLanguage;
  }

  Future<void> _save() async {
    final state = ref.read(appPreferencesProvider);
    if (_saving || state.busy || state.restoreFailed) return;
    setState(() {
      _saving = true;
      _failed = false;
    });
    final ok = await ref
        .read(appPreferencesProvider.notifier)
        .update(
          widget.content
              ? state.value.copyWith(contentLanguage: _content)
              : state.value.copyWith(followSystemLanguage: _system),
        );
    if (!mounted) return;
    setState(() {
      _saving = false;
      _failed = !ok;
    });
    if (ok) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final s = context.l10n;
    final state = ref.watch(appPreferencesProvider);
    final enabled = !_saving && !state.busy && !state.restoreFailed;
    final title = widget.content
        ? s.appearanceContentLanguage
        : s.appearancePageTitle10;
    return AppearanceSheetFrame(
      key: ValueKey(
        widget.content ? 'content-language-sheet' : 'interface-language-sheet',
      ),
      title: title,
      busy: _saving,
      footer: AppButton(onPressed: enabled ? _save : null, child: Text(s.done)),
      children: [
        Text(
          widget.content
              ? s.appearanceContentLanguageNote
              : s.appearanceInterfaceLanguageNote,
          style: TextStyle(
            fontSize: 11,
            height: 16 / 11,
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 12),
        AppSurface.frosted(
          showBorder: false,
          child: Padding(
            padding: const EdgeInsets.all(4),
            child: Column(
              children: [
                if (widget.content)
                  for (final value in [
                    ContentLanguage.original,
                    ContentLanguage.simplifiedChinese,
                    ContentLanguage.english,
                    ContentLanguage.japanese,
                  ])
                    AppearanceChoice(
                      key: ValueKey('content-language-${value.name}'),
                      label: contentLanguageLabel(context, value),
                      selected: _content == value,
                      onTap: enabled
                          ? () => setState(() {
                              _content = value;
                              _failed = false;
                            })
                          : null,
                    )
                else ...[
                  for (final system in [true, false])
                    AppearanceChoice(
                      key: ValueKey('interface-language-$system'),
                      label: system ? s.followSystem : s.simplifiedChinese,
                      selected: _system == system,
                      onTap: enabled
                          ? () => setState(() {
                              _system = system;
                              _failed = false;
                            })
                          : null,
                    ),
                  for (final label in [
                    s.appearanceTraditionalChinese,
                    s.japanese,
                    s.english,
                  ])
                    AppearanceChoice(
                      label: label,
                      selected: false,
                      unavailable: true,
                    ),
                ],
              ],
            ),
          ),
        ),
        SizedBox(height: widget.content ? 6 : 14),
        if (!widget.content) ...[
          Text(
            s.appearancePageSubtitle4,
            style: TextStyle(
              fontSize: 11,
              height: 16 / 11,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 8),
        ],
        if (_saving || state.busy) const LinearProgressIndicator(),
        if (state.restoreFailed)
          AppNotice(
            message: preferenceErrorText(context, AppPreferencesError.read),
            action: s.reload,
            onAction: () => ref.invalidate(appPreferencesProvider),
          ),
        if (_failed)
          AppNotice(
            message: s.appearanceLanguageSaveFailed,
            action: s.retry,
            onAction: enabled ? _save : null,
          ),
      ],
    );
  }
}

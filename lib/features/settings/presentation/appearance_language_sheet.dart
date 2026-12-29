import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../../shared/widgets/app_button.dart';
import '../../../shared/widgets/app_notice.dart';
import '../../../shared/widgets/app_surface.dart';
import '../../../shared/widgets/app_surface_shadow.dart';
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
  int _attempt = 0;

  @override
  void initState() {
    super.initState();
    _resetDraft(ref.read(appPreferencesProvider).value);
  }

  void _resetDraft(AppPreferences value) {
    _attempt++;
    _system = value.followSystemLanguage;
    _content = value.contentLanguage;
    _saving = false;
    _failed = false;
  }

  Future<void> _save() async {
    final state = ref.read(appPreferencesProvider);
    final route = ModalRoute.of(context);
    if (_saving ||
        state.busy ||
        state.restoreFailed ||
        route?.isCurrent != true) {
      return;
    }
    final repository = ref.read(appPreferencesRepositoryProvider);
    final controller = ref.read(appPreferencesProvider.notifier);
    final attempt = ++_attempt;
    setState(() {
      _saving = true;
      _failed = false;
    });
    final ok = await controller.update(
      widget.content
          ? state.value.copyWith(contentLanguage: _content)
          : state.value.copyWith(followSystemLanguage: _system),
    );
    if (!mounted ||
        attempt != _attempt ||
        !identical(repository, ref.read(appPreferencesRepositoryProvider)) ||
        !identical(controller, ref.read(appPreferencesProvider.notifier))) {
      return;
    }
    setState(() {
      _saving = false;
      _failed = !ok && route!.isCurrent;
    });
    if (ok && route!.isCurrent) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final s = context.l10n;
    ref.listen(appPreferencesRepositoryProvider, (previous, next) {
      if (!identical(previous, next)) {
        setState(() => _resetDraft(ref.read(appPreferencesProvider).value));
      }
    });
    ref.listen(appPreferencesProvider, (previous, next) {
      // A reload invalidates the old draft even when it uses the same repo.
      if (next.restoring || previous?.restoring == true) {
        setState(() => _resetDraft(next.value));
      }
    });
    final state = ref.watch(appPreferencesProvider);
    final enabled = !_saving && !state.busy && !state.restoreFailed;
    final title = widget.content
        ? s.appearanceContentLanguage
        : s.appearancePageTitle10;
    // The route's drag dismissal bypasses PopScope. During a write this inner
    // recognizer consumes the gesture before the outer BottomSheet sees it.
    return GestureDetector(
      onVerticalDragUpdate: _saving ? (_) {} : null,
      child: AbsorbPointer(
        absorbing: _saving,
        child: AppearanceSheetFrame(
          key: ValueKey(
            widget.content
                ? 'content-language-sheet'
                : 'interface-language-sheet',
          ),
          title: title,
          busy: _saving,
          footer: AppButton(
            key: const ValueKey('language-save'),
            onPressed: enabled ? _save : null,
            child: Text(s.done),
          ),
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
              shadow: AppSurfaceShadow.compact(context),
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
                key: const ValueKey('language-restore-error'),
                message: preferenceErrorText(context, AppPreferencesError.read),
                action: s.reload,
                onAction: () => ref.invalidate(appPreferencesProvider),
              ),
            if (_failed)
              AppNotice(
                key: const ValueKey('language-save-error'),
                message: s.appearanceLanguageSaveFailed,
                action: s.retry,
                onAction: enabled ? _save : null,
              ),
          ],
        ),
      ),
    );
  }
}

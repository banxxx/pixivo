import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../../shared/theme/app_press.dart';
import '../../../shared/widgets/app_button.dart';
import '../../../shared/widgets/app_modal.dart';
import '../../../shared/widgets/app_notice.dart';
import '../../../shared/widgets/app_segmented_control.dart';
import '../../artworks/application/artwork_account_scope.dart';
import '../../novels/application/novel_reading_providers.dart';
import '../../novels/domain/novel_reading.dart';
import 'appearance_components.dart';
import 'settings_row.dart';

class AppearanceReadingControls extends ConsumerStatefulWidget {
  const AppearanceReadingControls({super.key});
  @override
  ConsumerState<AppearanceReadingControls> createState() => _ReadingState();
}

class _ReadingState extends ConsumerState<AppearanceReadingControls> {
  bool _saving = false;
  NovelReadingPreferences Function(NovelReadingPreferences)? _retry;

  Future<void> _save(
    NovelReadingPreferences Function(NovelReadingPreferences) change,
  ) async {
    final state = ref.read(novelReadingProvider);
    final scope = ref.read(artworkAccountScopeProvider);
    final repository = ref.read(novelReadingRepositoryProvider);
    if (_saving || state.isLoading || state.library == null) return;
    setState(() {
      _saving = true;
      _retry = null;
    });
    final ok = await ref
        .read(novelReadingProvider.notifier)
        .savePreferences(change(state.library!.preferences));
    if (!mounted ||
        scope != ref.read(artworkAccountScopeProvider) ||
        !identical(repository, ref.read(novelReadingRepositoryProvider))) {
      return;
    }
    setState(() {
      _saving = false;
      _retry = ok ? null : change;
    });
  }

  @override
  Widget build(BuildContext context) {
    final s = context.l10n;
    final state = ref.watch(novelReadingProvider);
    final p = state.library?.preferences;
    final enabled = !_saving && !state.isLoading && p != null;
    final presets = <double, String>{
      16: s.appearanceFontSmall,
      19: s.appearanceFontStandard,
      24: s.appearanceFontLarge,
    };
    final custom = p != null && !presets.containsKey(p.fontSize);
    return Column(
      children: [
        AppearanceControlRow(
          key: const ValueKey('appearance-font-row'),
          title: s.appearanceFontSize,
          subtitle: custom
              ? s.appearancePageChildren3(
                  p.fontSize.toStringAsFixed(
                    p.fontSize == p.fontSize.roundToDouble() ? 0 : 1,
                  ),
                )
              : s.appearanceReadingFont,
          glyph: AppGlyph.type,
          tone: AppIconTone.violet,
          width: 152,
          onLabelTap: enabled
              ? () => showAppBottomSheet<void>(
                  context: context,
                  showDragHandle: false,
                  backgroundColor: Colors.transparent,
                  builder: (_) => _FontSizeSheet(
                    scope: ref.read(artworkAccountScopeProvider),
                    initial: p.fontSize,
                  ),
                )
              : null,
          control: AppSegmentedControl<double>(
            compact: true,
            outlinedSelection: true,
            options: presets,
            value: p?.fontSize ?? -1,
            onChanged: enabled
                ? (size) => _save(
                    (latest) => NovelReadingPreferences(
                      fontSize: size,
                      theme: latest.theme,
                      lineHeight: latest.lineHeight,
                    ),
                  )
                : null,
          ),
        ),
        const SizedBox(height: 1),
        AppearanceControlRow(
          key: const ValueKey('appearance-background-row'),
          title: s.novelBackgroundLabel,
          subtitle: s.appearanceReadingPaper,
          glyph: AppGlyph.book,
          tone: AppIconTone.amber,
          width: NovelTheme.values.length * 48.0,
          control: Wrap(
            alignment: WrapAlignment.end,
            children: [
              for (final theme in NovelTheme.values)
                Semantics(
                  checked: p?.theme == theme,
                  inMutuallyExclusiveGroup: true,
                  child: Tooltip(
                    triggerMode: TooltipTriggerMode.longPress,
                    message: switch (theme) {
                      NovelTheme.paper => s.paperTheme,
                      NovelTheme.sepia => s.sepiaTheme,
                      NovelTheme.night => s.nightTheme,
                      NovelTheme.gray => s.readerGray,
                    },
                    child: TextButton(
                      key: ValueKey('reading-theme-${theme.name}'),
                      onPressed: enabled
                          ? () => _save(
                              (latest) => NovelReadingPreferences(
                                fontSize: latest.fontSize,
                                theme: theme,
                                lineHeight: latest.lineHeight,
                              ),
                            )
                          : null,
                      style: TextButton.styleFrom(
                        padding: EdgeInsets.zero,
                        fixedSize: const Size(48, 48),
                        minimumSize: const Size(48, 48),
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                      child: Container(
                        width: 28,
                        height: 28,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: switch (theme) {
                            NovelTheme.paper => const Color(0xFFFAF9F5),
                            NovelTheme.sepia => const Color(0xFFF3E8D8),
                            NovelTheme.night => const Color(0xFF2A2C30),
                            NovelTheme.gray => const Color(0xFFF6F7F9),
                          },
                          border: Border.all(
                            color: p?.theme == theme
                                ? Theme.of(context).colorScheme.primary
                                : const Color(0xFFEDF0F5),
                            width: p?.theme == theme ? 2 : 1,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
        if (state.isLoading || _saving) const LinearProgressIndicator(),
        if (state.failure != null || _retry != null)
          Padding(
            padding: const EdgeInsets.all(12),
            child: AppNotice(
              message: _retry != null
                  ? s.appearanceReadingSaveFailed
                  : s.appearancePageChild,
              action: _retry != null ? s.retry : s.reload,
              onAction: _saving
                  ? null
                  : () {
                      final retry = _retry;
                      if (retry != null) {
                        _save(retry);
                      } else {
                        ref.invalidate(novelReadingProvider);
                      }
                    },
            ),
          ),
      ],
    );
  }
}

class _FontSizeSheet extends ConsumerStatefulWidget {
  const _FontSizeSheet({required this.scope, required this.initial});
  final ArtworkAccountScope scope;
  final double initial;
  @override
  ConsumerState<_FontSizeSheet> createState() => _FontSheetState();
}

class _FontSheetState extends ConsumerState<_FontSizeSheet> {
  late double _size = widget.initial;
  bool _saving = false, _failed = false;
  Future<void> _save() async {
    final state = ref.read(novelReadingProvider);
    if (_saving ||
        state.isLoading ||
        state.library == null ||
        widget.scope != ref.read(artworkAccountScopeProvider)) {
      return;
    }
    setState(() {
      _saving = true;
      _failed = false;
    });
    final ok = await ref
        .read(novelReadingProvider.notifier)
        .savePreferences(
          NovelReadingPreferences(
            fontSize: _size,
            theme: state.library!.preferences.theme,
            lineHeight: state.library!.preferences.lineHeight,
          ),
        );
    if (!mounted) return;
    setState(() {
      _saving = false;
      _failed = !ok;
    });
    if (ok && widget.scope == ref.read(artworkAccountScopeProvider)) {
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = context.l10n;
    final changedAccount =
        ref.watch(artworkAccountScopeProvider) != widget.scope;
    final state = ref.watch(novelReadingProvider);
    final enabled =
        !_saving &&
        !changedAccount &&
        !state.isLoading &&
        state.library != null;
    return AppearanceSheetFrame(
      title: s.appearanceFontSize,
      busy: _saving,
      footer: AppButton(onPressed: enabled ? _save : null, child: Text(s.done)),
      children: [
        Text(
          s.appearancePageChildren2,
          style: Theme.of(context).textTheme.bodySmall,
        ),
        Row(
          children: [
            IconButton(
              tooltip: s.appearancePageTooltip,
              onPressed: enabled && _size > 14
                  ? () => setState(() => _size = (_size - 1).clamp(14, 32))
                  : null,
              icon: const Icon(Icons.remove),
            ),
            Expanded(
              child: Text(
                s.appearancePageChildren3(
                  _size.toStringAsFixed(_size == _size.roundToDouble() ? 0 : 1),
                ),
                textAlign: TextAlign.center,
              ),
            ),
            IconButton(
              tooltip: s.appearancePageTooltip2,
              onPressed: enabled && _size < 32
                  ? () => setState(() => _size = (_size + 1).clamp(14, 32))
                  : null,
              icon: const Icon(Icons.add),
            ),
          ],
        ),
        Slider(
          overlayColor: appPressOverlay(),
          value: _size.clamp(14, 32),
          min: 14,
          max: 32,
          divisions: 18,
          onChanged: enabled ? (value) => setState(() => _size = value) : null,
        ),
        Text(
          s.appearanceFontPreview,
          style: TextStyle(fontSize: _size, height: 1.6),
        ),
        if (_saving) const LinearProgressIndicator(),
        if (changedAccount) Text(s.appearanceReadingAccountChanged),
        if (_failed && !changedAccount)
          AppNotice(
            message: s.appearanceReadingSaveFailed,
            action: s.retry,
            onAction: enabled ? _save : null,
          ),
      ],
    );
  }
}

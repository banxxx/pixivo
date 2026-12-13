import 'dart:math' as math;
import 'dart:ui' show ImageFilter;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../../shared/widgets/app_glyph.dart';
import '../../../shared/widgets/app_modal.dart';
import '../../../shared/widgets/app_notice.dart';
import '../../../shared/widgets/app_segmented_control.dart';
import '../application/app_preferences_provider.dart';
import '../domain/interaction_preferences.dart';
import 'privacy_settings_components.dart';
import 'settings_row.dart';
import 'settings_scaffold.dart';

String startupLabel(AppLocalizations s, StartupDestination d) => switch (d) {
  StartupDestination.recommended => s.startupRecommended,
  StartupDestination.illustration => s.startupIllustration,
  StartupDestination.manga => s.startupManga,
  StartupDestination.animation => s.startupAnimation,
  StartupDestination.novel => s.startupNovel,
  StartupDestination.discover => s.startupDiscover,
  StartupDestination.profile => s.startupProfile,
  StartupDestination.lastHome => s.startupLast,
};

String _startupHelp(AppLocalizations s, StartupDestination d) => switch (d) {
  StartupDestination.recommended => s.startupRecommendedHelp,
  StartupDestination.illustration => s.startupIllustrationHelp,
  StartupDestination.manga => s.startupMangaHelp,
  StartupDestination.animation => s.startupAnimationHelp,
  StartupDestination.novel => s.startupNovelHelp,
  StartupDestination.discover => s.startupDiscoverHelp,
  StartupDestination.profile => s.startupProfileHelp,
  StartupDestination.lastHome => s.startupLastHelp,
};

class InteractionPage extends ConsumerStatefulWidget {
  const InteractionPage({super.key});
  @override
  ConsumerState<InteractionPage> createState() => _InteractionPageState();
}

class _InteractionPageState extends ConsumerState<InteractionPage> {
  InteractionPreferences Function(InteractionPreferences)? _retry;
  Future<bool> _save(
    InteractionPreferences Function(InteractionPreferences) change, {
    bool showPageFailure = true,
  }) async {
    final state = ref.read(appPreferencesProvider);
    if (state.busy || state.restoreFailed) return false;
    setState(() => _retry = null);
    final saved = await ref
        .read(appPreferencesProvider.notifier)
        .update(
          state.value.copyWith(interaction: change(state.value.interaction)),
        );
    if (mounted && !saved && showPageFailure) setState(() => _retry = change);
    return saved;
  }

  Future<void> _chooseStartup() => showAppBottomSheet<void>(
    context: context,
    showDragHandle: false,
    enableDrag: false,
    backgroundColor: Colors.transparent,
    builder: (context) => StartupChoiceSheet(
      save: (v) => _save((p) => p.copyWith(startup: v), showPageFailure: false),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final s = context.l10n;
    final state = ref.watch(appPreferencesProvider);
    final p = state.value.interaction;
    final enabled = !state.busy && !state.restoreFailed;
    final colors = Theme.of(context).colorScheme;
    final startup = startupLabel(s, p.startup);
    final large =
        MediaQuery.textScalerOf(context).scale(12) > 15 ||
        MediaQuery.sizeOf(context).width < 360;
    return Stack(
      children: [
        SettingsScaffold(
          title: s.interactionTitle,
          subtitle: s.interactionSubtitle,
          children: [
            if (state.restoreFailed)
              ListTile(
                title: Text(s.settingsReadFailed),
                trailing: TextButton(
                  onPressed: () => ref.invalidate(appPreferencesProvider),
                  child: Text(s.reload),
                ),
              ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  PrivacySettingsGroup(
                    title: s.interactionStartup,
                    children: [
                      PrivacySettingsRow(
                        key: const ValueKey('interaction-startup'),
                        title: s.interactionOpen,
                        subtitle: large || startup.length > 4
                            ? '${s.interactionResume}\n$startup'
                            : s.interactionResume,
                        glyph: AppGlyph.homeFilled,
                        tone: AppIconTone.accent,
                        onTap: enabled ? _chooseStartup : null,
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (!large && startup.length <= 4) ...[
                              Text(
                                startup,
                                style: TextStyle(
                                  fontSize: 12,
                                  color: colors.onSurfaceVariant,
                                ),
                              ),
                              const SizedBox(width: 12),
                            ],
                            AppGlyphIcon(
                              AppGlyph.chevronDown,
                              size: 16,
                              color: colors.brightness == Brightness.light
                                  ? const Color(0xFFA7ADB7)
                                  : colors.outline,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  PrivacySettingsGroup(
                    title: s.interactionBookmarkGroup,
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(20, 14, 20, 8),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Wrap(
                              alignment: WrapAlignment.spaceBetween,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              spacing: 8,
                              runSpacing: 4,
                              children: [
                                Text(
                                  s.interactionBookmarkRange,
                                  style: const TextStyle(
                                    fontSize: 15,
                                    height: 22 / 15,
                                  ),
                                ),
                                Text(
                                  s.interactionLocal,
                                  style: TextStyle(
                                    fontSize: 12,
                                    height: 17 / 12,
                                    color: colors.onSurfaceVariant,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            AppSegmentedControl<DefaultBookmarkRange>(
                              key: const ValueKey('interaction-range'),
                              compact: true,
                              options: {
                                DefaultBookmarkRange.public: s.publicVisibility,
                                DefaultBookmarkRange.private:
                                    s.privateVisibility,
                                DefaultBookmarkRange.lastUsed:
                                    s.interactionLastRange,
                              },
                              value: p.bookmarkRange,
                              onChanged: enabled
                                  ? (v) => _save(
                                      (p) => p.copyWith(bookmarkRange: v),
                                    )
                                  : null,
                            ),
                          ],
                        ),
                      ),
                      PrivacySettingsRow(
                        key: const ValueKey('interaction-direct'),
                        title: s.interactionDirect,
                        subtitle: s.interactionDirectHelp,
                        glyph: AppGlyph.pointerClick,
                        tone: AppIconTone.accent,
                        value: p.directBookmark,
                        onChanged: enabled
                            ? (v) => _save((p) => p.copyWith(directBookmark: v))
                            : null,
                      ),
                      PrivacySettingsRow(
                        key: const ValueKey('interaction-notice'),
                        title: s.interactionNotice,
                        subtitle: s.interactionNoticeHelp,
                        glyph: AppGlyph.bell,
                        tone: AppIconTone.accent,
                        value: p.bookmarkNotice,
                        onChanged: enabled
                            ? (v) => _save((p) => p.copyWith(bookmarkNotice: v))
                            : null,
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  PrivacySettingsGroup(
                    title: s.interactionHaptics,
                    children: [
                      PrivacySettingsRow(
                        key: const ValueKey('interaction-like'),
                        title: s.interactionLikeHaptics,
                        subtitle: s.interactionLikeHelp,
                        glyph: AppGlyph.thumbsUp,
                        tone: AppIconTone.accent,
                        value: p.likeHaptics,
                        onChanged: enabled
                            ? (v) => _save((p) => p.copyWith(likeHaptics: v))
                            : null,
                      ),
                      PrivacySettingsRow(
                        key: const ValueKey('interaction-haptic'),
                        title: s.interactionBookmarkHaptics,
                        subtitle: s.interactionBookmarkHelp,
                        glyph: AppGlyph.heartFilled,
                        tone: AppIconTone.rose,
                        value: p.bookmarkHaptics,
                        onChanged: enabled
                            ? (v) =>
                                  _save((p) => p.copyWith(bookmarkHaptics: v))
                            : null,
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  Text(
                    s.interactionExplanation,
                    style: TextStyle(
                      fontSize: 12,
                      height: 1.6,
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                  TextButton(
                    key: const ValueKey('open-bookmark-behavior'),
                    onPressed: () =>
                        context.push('/settings/bookmark-behavior'),
                    child: Text(s.detailBookmarkBehavior),
                  ),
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
              key: const ValueKey('interaction-save-error'),
              message: s.interactionSaveFailed,
              action: s.retry,
              onAction: enabled ? () => _save(_retry!) : null,
            ),
          ),
      ],
    );
  }
}

class StartupChoiceSheet extends ConsumerStatefulWidget {
  const StartupChoiceSheet({required this.save, super.key});
  final Future<bool> Function(StartupDestination) save;
  @override
  ConsumerState<StartupChoiceSheet> createState() => _StartupChoiceSheetState();
}

class _StartupChoiceSheetState extends ConsumerState<StartupChoiceSheet> {
  StartupDestination? _retry;
  bool _saving = false;
  int _attempt = 0;

  Future<void> _choose(StartupDestination value) async {
    final state = ref.read(appPreferencesProvider);
    if (_saving || state.busy || state.restoreFailed) return;
    final attempt = ++_attempt;
    final repository = ref.read(appPreferencesRepositoryProvider);
    final route = ModalRoute.of(context);
    setState(() {
      _saving = true;
      _retry = null;
    });
    final saved = await widget.save(value);
    if (!mounted || attempt != _attempt) return;
    if (!identical(repository, ref.read(appPreferencesRepositoryProvider))) {
      setState(() => _saving = false);
      return;
    }
    setState(() {
      _saving = false;
      if (!saved) _retry = value;
    });
    if (saved && route?.isCurrent == true) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(appPreferencesRepositoryProvider, (_, _) {
      _attempt++;
      _retry = null;
      _saving = false;
    });
    final s = context.l10n;
    final state = ref.watch(appPreferencesProvider);
    final colors = Theme.of(context).colorScheme;
    final light = colors.brightness == Brightness.light;
    final busy = _saving || state.busy;
    final height = math.min(
      700.0,
      MediaQuery.sizeOf(context).height - MediaQuery.paddingOf(context).top,
    );
    return PopScope(
      canPop: !busy,
      child: ClipRRect(
        borderRadius: const BorderRadius.vertical(top: Radius.circular(22)),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
          child: Material(
            color: light ? const Color(0xEBFFFFFF) : colors.surface,
            child: Container(
              key: const ValueKey('startup-sheet'),
              height: height,
              decoration: BoxDecoration(
                gradient: light
                    ? const LinearGradient(
                        begin: Alignment(-.57, -.82),
                        end: Alignment(.57, .82),
                        colors: [
                          Color(0x99FFFFFF),
                          Color(0x26FFFFFF),
                          Color(0x28D5DCE5),
                        ],
                        stops: [0, .5, 1],
                      )
                    : null,
              ),
              child: Column(
                children: [
                  SizedBox(
                    height: 24,
                    child: Center(
                      child: Container(
                        width: 40,
                        height: 4,
                        decoration: BoxDecoration(
                          color: colors.surfaceContainerHighest,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                  ),
                  ConstrainedBox(
                    key: const ValueKey('startup-sheet-header'),
                    constraints: const BoxConstraints(minHeight: 52),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      child: Row(
                        children: [
                          Expanded(
                            child: Semantics(
                              header: true,
                              child: Text(
                                s.startupTitle,
                                style: const TextStyle(
                                  fontSize: 24,
                                  height: 1.45,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                          ),
                          IconButton(
                            tooltip: s.close,
                            onPressed: busy
                                ? null
                                : () => Navigator.pop(context),
                            padding: const EdgeInsets.all(6),
                            icon: Container(
                              width: 36,
                              height: 36,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                gradient: light
                                    ? const LinearGradient(
                                        colors: [
                                          Color(0xADFFFFFF),
                                          Color(0x61F8FAFD),
                                        ],
                                        begin: Alignment(-.57, -.82),
                                        end: Alignment(.57, .82),
                                      )
                                    : null,
                                border: Border.all(
                                  color: light
                                      ? const Color(0xE6FFFFFF)
                                      : colors.outlineVariant,
                                  width: .75,
                                ),
                                boxShadow: const [
                                  BoxShadow(
                                    color: Color(0x17232D41),
                                    offset: Offset(0, 2),
                                    blurRadius: 6,
                                  ),
                                ],
                              ),
                              child: AppGlyphIcon(
                                AppGlyph.close,
                                size: 18,
                                color: colors.onSurfaceVariant,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  Expanded(
                    child: SingleChildScrollView(
                      child: Column(
                        children: [
                          Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 20,
                              vertical: 4,
                            ),
                            child: Column(
                              children: [
                                for (final d in StartupDestination.values)
                                  MergeSemantics(
                                    child: Semantics(
                                      checked:
                                          state.value.interaction.startup == d,
                                      inMutuallyExclusiveGroup: true,
                                      child: InkWell(
                                        key: ValueKey('startup-${d.name}'),
                                        onTap: busy || state.restoreFailed
                                            ? null
                                            : () => _choose(d),
                                        child: ConstrainedBox(
                                          constraints: const BoxConstraints(
                                            minHeight: 64,
                                          ),
                                          child: Padding(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 20,
                                              vertical: 8,
                                            ),
                                            child: Row(
                                              children: [
                                                Expanded(
                                                  child: Column(
                                                    crossAxisAlignment:
                                                        CrossAxisAlignment
                                                            .start,
                                                    children: [
                                                      Text(
                                                        startupLabel(s, d),
                                                        style: const TextStyle(
                                                          fontSize: 15,
                                                          height: 22 / 15,
                                                        ),
                                                      ),
                                                      const SizedBox(height: 2),
                                                      Text(
                                                        _startupHelp(s, d),
                                                        style: TextStyle(
                                                          fontSize: 12,
                                                          height: 17 / 12,
                                                          color: colors
                                                              .onSurfaceVariant,
                                                        ),
                                                      ),
                                                    ],
                                                  ),
                                                ),
                                                const SizedBox(width: 12),
                                                SizedBox.square(
                                                  dimension: 44,
                                                  child: Center(
                                                    child: AppGlyphIcon(
                                                      state
                                                                  .value
                                                                  .interaction
                                                                  .startup ==
                                                              d
                                                          ? AppGlyph
                                                                .radioChecked
                                                          : AppGlyph.radioEmpty,
                                                      size: 22,
                                                      color:
                                                          state
                                                                  .value
                                                                  .interaction
                                                                  .startup ==
                                                              d
                                                          ? colors.primary
                                                          : light
                                                          ? const Color(
                                                              0xFFA7ADB7,
                                                            )
                                                          : colors.outline,
                                                    ),
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                          Padding(
                            padding: EdgeInsets.fromLTRB(
                              20,
                              20,
                              20,
                              math.max(
                                34,
                                MediaQuery.paddingOf(context).bottom,
                              ),
                            ),
                            child: Align(
                              alignment: Alignment.centerLeft,
                              child: Text(
                                s.startupExplanation,
                                style: TextStyle(
                                  fontSize: 12,
                                  height: 17 / 12,
                                  color: colors.onSurfaceVariant,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  if (_retry != null)
                    Padding(
                      padding: EdgeInsets.fromLTRB(
                        16,
                        8,
                        16,
                        MediaQuery.paddingOf(context).bottom + 16,
                      ),
                      child: AppNotice(
                        key: const ValueKey('startup-save-error'),
                        message: s.interactionSaveFailed,
                        action: s.retry,
                        onAction: busy || state.restoreFailed
                            ? null
                            : () => _choose(_retry!),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

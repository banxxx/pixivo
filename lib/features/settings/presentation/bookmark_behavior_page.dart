import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../../shared/widgets/app_glyph.dart';
import '../../../shared/widgets/app_notice.dart';
import '../../../shared/widgets/app_surface.dart';
import '../../../shared/widgets/app_switch.dart';
import '../application/app_preferences_provider.dart';
import '../domain/interaction_preferences.dart';

class BookmarkBehaviorPage extends ConsumerStatefulWidget {
  const BookmarkBehaviorPage({super.key});
  @override
  ConsumerState<BookmarkBehaviorPage> createState() =>
      _BookmarkBehaviorPageState();
}

class _BookmarkBehaviorPageState extends ConsumerState<BookmarkBehaviorPage> {
  InteractionPreferences Function(InteractionPreferences)? _retry;
  Future<void> _save(
    InteractionPreferences Function(InteractionPreferences) change,
  ) async {
    final state = ref.read(appPreferencesProvider),
        repository = ref.read(appPreferencesRepositoryProvider);
    if (state.busy || state.restoreFailed) return;
    setState(() => _retry = null);
    final saved = await ref
        .read(appPreferencesProvider.notifier)
        .update(
          state.value.copyWith(interaction: change(state.value.interaction)),
        );
    if (mounted &&
        repository == ref.read(appPreferencesRepositoryProvider) &&
        !saved) {
      setState(() => _retry = change);
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(appPreferencesProvider),
        l = context.l10n,
        c = Theme.of(context).colorScheme;
    final p = state.value.interaction,
        enabled = !state.busy && !state.restoreFailed;
    ref.listen(
      appPreferencesRepositoryProvider,
      (_, _) => setState(() => _retry = null),
    );
    Widget row(
      String key,
      String title,
      String subtitle,
      AppGlyph glyph,
      Widget trailing, {
      VoidCallback? tap,
      bool? selected,
    }) => Semantics(
      selected: selected,
      child: InkWell(
        key: ValueKey(key),
        onTap: tap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 64),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
            child: Row(
              children: [
                AppGlyphIcon(glyph, size: 16, color: c.onSurfaceVariant),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: const TextStyle(fontSize: 15, height: 22 / 15),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        subtitle,
                        style: TextStyle(
                          fontSize: 12,
                          height: 17 / 12,
                          color: c.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                trailing,
              ],
            ),
          ),
        ),
      ),
    );
    Widget section(String label, Widget group) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 7),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 13,
              height: 18 / 13,
              color: c.onSurfaceVariant,
            ),
          ),
        ),
        AppSurface.frosted(child: group),
      ],
    );
    return Scaffold(
      appBar: AppBar(
        toolbarHeight: 52,
        leadingWidth: 48,
        titleSpacing: 0,
        leading: IconButton(
          tooltip: l.back,
          onPressed: () {
            if (context.canPop()) {
              context.pop();
            } else {
              context.go('/settings');
            }
          },
          icon: const AppGlyphIcon(AppGlyph.chevronLeft, size: 22),
        ),
        title: Text(
          l.detailBookmarkBehavior,
          style: const TextStyle(fontSize: 17, height: 25 / 17),
        ),
      ),
      body: SafeArea(
        top: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
          children: [
            AppSurface.frosted(
              child: ConstrainedBox(
                key: const ValueKey('bookmark-behavior-intro'),
                constraints: const BoxConstraints(minHeight: 88),
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Row(
                    children: [
                      Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          color: c.primaryContainer,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Center(
                          child: AppGlyphIcon(
                            AppGlyph.heartFilled,
                            color: Color(0xFFFF4B5F),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              l.detailBookmarkBehavior,
                              style: const TextStyle(
                                fontSize: 20,
                                height: 29 / 20,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              l.detailBookmarkBehaviorHint,
                              style: TextStyle(
                                fontSize: 12,
                                height: 17 / 12,
                                color: c.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            if (state.restoreFailed)
              AppNotice(
                message: l.settingsReadFailed,
                action: l.reload,
                onAction: () => ref.invalidate(appPreferencesProvider),
              ),
            section(
              l.detailDefaultVisibility,
              Column(
                children: [
                  for (final item in [
                    (
                      DefaultBookmarkRange.public,
                      l.publicVisibility,
                      l.detailPublicHint,
                      AppGlyph.globe,
                    ),
                    (
                      DefaultBookmarkRange.private,
                      l.privateVisibility,
                      l.detailPrivateHint,
                      AppGlyph.lock,
                    ),
                    (
                      DefaultBookmarkRange.lastUsed,
                      l.interactionLastRange,
                      l.detailLastVisibilityHint,
                      AppGlyph.history,
                    ),
                  ]) ...[
                    if (item.$1 != DefaultBookmarkRange.public)
                      const SizedBox(height: 1),
                    row(
                      'bookmark-behavior-${item.$1.name}',
                      item.$2,
                      item.$3,
                      item.$4,
                      AppGlyphIcon(
                        p.bookmarkRange == item.$1
                            ? AppGlyph.circleCheck
                            : AppGlyph.radioEmpty,
                        size: 20,
                        color: p.bookmarkRange == item.$1
                            ? c.primary
                            : c.outline,
                      ),
                      selected: p.bookmarkRange == item.$1,
                      tap: enabled
                          ? () =>
                                _save((p) => p.copyWith(bookmarkRange: item.$1))
                          : null,
                    ),
                  ],
                ],
              ),
            ),
            section(
              l.detailClickAndNotice,
              Column(
                children: [
                  row(
                    'bookmark-behavior-direct',
                    l.interactionDirect,
                    l.interactionDirectHelp,
                    AppGlyph.pointerClick,
                    AppSwitch(
                      value: p.directBookmark,
                      onChanged: enabled
                          ? (v) => _save((p) => p.copyWith(directBookmark: v))
                          : null,
                    ),
                  ),
                  const SizedBox(height: 1),
                  row(
                    'bookmark-behavior-long-press',
                    l.detailLongPress,
                    l.detailLongPressHint,
                    AppGlyph.sliders,
                    Text(
                      l.detailEnabled,
                      style: TextStyle(fontSize: 10, color: c.onSurfaceVariant),
                    ),
                  ),
                  const SizedBox(height: 1),
                  row(
                    'bookmark-behavior-notice',
                    l.interactionNotice,
                    l.detailNoticeHint,
                    AppGlyph.bell,
                    AppSwitch(
                      value: p.bookmarkNotice,
                      onChanged: enabled
                          ? (v) => _save((p) => p.copyWith(bookmarkNotice: v))
                          : null,
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Text(
                l.detailBookmarkBehaviorNote,
                style: TextStyle(
                  fontSize: 11,
                  height: 16 / 11,
                  color: c.onSurfaceVariant,
                ),
              ),
            ),
            if (_retry != null)
              AppNotice(
                key: const ValueKey('bookmark-behavior-save-error'),
                message: l.interactionSaveFailed,
                action: l.retry,
                onAction: enabled ? () => _save(_retry!) : null,
              ),
          ],
        ),
      ),
    );
  }
}

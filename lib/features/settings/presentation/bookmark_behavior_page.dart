import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../../shared/theme/artwork_action_theme.dart';
import '../../../app/theme/app_theme.dart';
import '../../../shared/widgets/app_glyph.dart';
import '../../../shared/widgets/app_notice.dart';
import '../../../shared/widgets/app_surface.dart';
import '../../../shared/widgets/app_switch.dart';
import '../application/app_preferences_provider.dart';
import '../domain/interaction_preferences.dart';

class BookmarkBehaviorPage extends StatelessWidget {
  const BookmarkBehaviorPage({super.key});
  @override
  Widget build(BuildContext context) =>
      const ArtworkActionTheme(child: _BookmarkBehaviorBody());
}

class _BookmarkBehaviorBody extends ConsumerStatefulWidget {
  const _BookmarkBehaviorBody();

  @override
  ConsumerState<_BookmarkBehaviorBody> createState() =>
      _BookmarkBehaviorPageState();
}

typedef _Change = InteractionPreferences Function(InteractionPreferences);

class _BookmarkBehaviorPageState extends ConsumerState<_BookmarkBehaviorBody>
    with WidgetsBindingObserver {
  _Change? _retry;
  int _generation = 0, _version = 0;
  ModalRoute<dynamic>? _route;
  bool get _active =>
      mounted &&
      _route?.isCurrent == true &&
      (WidgetsBinding.instance.lifecycleState == null ||
          WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  void _invalidate() {
    _generation++;
    _retry = null;
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    setState(_invalidate);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  Future<void> _save(_Change change) async {
    final state = ref.read(appPreferencesProvider);
    if (state.busy || state.restoreFailed) return;
    final repository = ref.read(appPreferencesRepositoryProvider);
    final controller = ref.read(appPreferencesProvider.notifier);
    setState(_invalidate);
    final generation = _generation;
    final saved = await controller.update(
      state.value.copyWith(interaction: change(state.value.interaction)),
    );
    if (!saved &&
        _active &&
        generation == _generation &&
        identical(controller, ref.read(appPreferencesProvider.notifier)) &&
        identical(repository, ref.read(appPreferencesRepositoryProvider))) {
      setState(() => _retry = change);
    }
  }

  @override
  Widget build(BuildContext context) {
    _route = ModalRoute.of(context);
    if (!_active) _invalidate();
    ref.listen(
      appPreferencesRepositoryProvider,
      (_, _) => setState(_invalidate),
    );
    final state = ref.watch(appPreferencesProvider),
        l = context.l10n,
        c = Theme.of(context).colorScheme;
    final accent = AppActionColors.of(context).onSoft;
    final p = state.value.interaction,
        enabled = _active && !state.busy && !state.restoreFailed;
    final version = ++_version, generation = _generation, retry = _retry;
    final repository = ref.read(appPreferencesRepositoryProvider);
    bool current() =>
        _active &&
        version == _version &&
        generation == _generation &&
        identical(repository, ref.read(appPreferencesRepositoryProvider));
    void save(_Change change) {
      if (current()) _save(change);
    }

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
            if (!current()) return;
            _invalidate();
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
          style: const TextStyle(
            fontWeight: FontWeight.w600,
            fontSize: 17,
            height: 25 / 17,
          ),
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
                            color: Color(0xFFFF3E3E),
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
                                fontWeight: FontWeight.w600,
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
                onAction: () {
                  if (!current() ||
                      !ref.read(appPreferencesProvider).restoreFailed) {
                    return;
                  }
                  _invalidate();
                  ref.invalidate(appPreferencesProvider);
                },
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
                      AppGlyph.lockOutline,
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
                            ? accent
                            : AppColors.commentMutedIconFor(c.brightness),
                      ),
                      selected: p.bookmarkRange == item.$1,
                      tap: enabled
                          ? () =>
                                save((p) => p.copyWith(bookmarkRange: item.$1))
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
                      trackPadding: const EdgeInsetsDirectional.only(
                        start: 4,
                        top: 2,
                        bottom: 2,
                      ),
                      inactiveBorder: c.brightness == Brightness.dark
                          ? AppColors.commentInputDarkEdge
                          : null,
                      onChanged: enabled
                          ? (v) => save((p) => p.copyWith(directBookmark: v))
                          : null,
                    ),
                  ),
                  const SizedBox(height: 1),
                  row(
                    'bookmark-behavior-long-press',
                    l.detailLongPress,
                    l.detailLongPressHint,
                    AppGlyph.slidersHorizontal,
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
                      trackPadding: const EdgeInsetsDirectional.only(
                        start: 4,
                        top: 2,
                        bottom: 2,
                      ),
                      inactiveBorder: c.brightness == Brightness.dark
                          ? AppColors.commentInputDarkEdge
                          : null,
                      onChanged: enabled
                          ? (v) => save((p) => p.copyWith(bookmarkNotice: v))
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
            if (retry != null)
              AppNotice(
                key: const ValueKey('bookmark-behavior-save-error'),
                message: l.interactionSaveFailed,
                action: l.retry,
                onAction: enabled ? () => save(retry) : null,
              ),
          ],
        ),
      ),
    );
  }
}

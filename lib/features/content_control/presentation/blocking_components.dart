import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../../app/theme/app_theme.dart';
import '../../../shared/theme/app_surfaces.dart';
import '../../artists/presentation/artist_browse_chrome.dart';
import '../../../shared/widgets/app_glyph.dart';
import '../../../shared/widgets/app_surface.dart';
import '../../artists/presentation/artist_avatar.dart';
import '../../artworks/domain/artist.dart';
import '../application/blocking_scope.dart';
import '../application/official_mute_provider.dart';
import 'content_action_scope_guard.dart';

Color blockingScrim(BuildContext context) =>
    Theme.of(context).brightness == Brightness.dark
    ? const Color(0x8F000000)
    : const Color(0x5217181A);

Color blockingWarning(BuildContext context) =>
    Theme.of(context).brightness == Brightness.dark
    ? const Color(0xFFBD3042)
    : const Color(0xFFFF4D4F);

class BlockingTheme extends StatelessWidget {
  const BlockingTheme({required this.child, super.key});
  final Widget child;

  @override
  Widget build(BuildContext context) => ArtistBrowseTheme(
    child: Builder(
      builder: (context) {
        final base = Theme.of(context), actions = AppActionColors.of(context);
        final dark = base.brightness == Brightness.dark;
        return Theme(
          data: base.copyWith(
            colorScheme: base.colorScheme.copyWith(
              primary: actions.onSoft,
              primaryContainer: actions.soft,
              onPrimaryContainer: actions.onSoft,
              error: dark ? const Color(0xFFFF9AA1) : const Color(0xFFC92A2A),
            ),
            dividerTheme: DividerThemeData(
              color: dark
                  ? AppColors.commentDarkBorder
                  : const Color(0xffecebe6),
            ),
            textButtonTheme: TextButtonThemeData(
              style: TextButton.styleFrom(foregroundColor: actions.onSoft),
            ),
            filledButtonTheme: FilledButtonThemeData(
              style: FilledButton.styleFrom(
                backgroundColor: actions.fill,
                foregroundColor: actions.onFill,
                minimumSize: const Size(48, 48),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
            ),
            extensions: [
              ...base.extensions.values,
              AppSurfaces.of(context).copyWith(scrim: blockingScrim(context)),
            ],
          ),
          child: child,
        );
      },
    ),
  );
}

class BlockingScopeGuard extends ConsumerStatefulWidget {
  const BlockingScopeGuard({
    required this.child,
    this.expectedScope,
    super.key,
  });
  final Widget child;
  final Object? expectedScope;
  @override
  ConsumerState<BlockingScopeGuard> createState() => _BlockingScopeGuardState();
}

class _BlockingScopeGuardState extends ConsumerState<BlockingScopeGuard> {
  late final Object _scope =
      widget.expectedScope ?? ref.read(blockingScopeProvider);
  @override
  Widget build(BuildContext context) {
    final current = ref.watch(blockingScopeProvider);
    if (_scope != current) {
      closeContentActionRoute(context);
      return const SizedBox.shrink();
    }
    return widget.child;
  }
}

String blockingSectionLabel(BuildContext context, BlockingSection section) =>
    switch (section) {
      BlockingSection.mute => context.l10n.blockingManagementPageText,
      BlockingSection.block => context.l10n.blockingManagementPageText2,
      BlockingSection.local => context.l10n.blockingManagementPageText3,
    };

class BlockingTabs extends StatefulWidget {
  const BlockingTabs({
    required this.selected,
    required this.counts,
    required this.onChanged,
    super.key,
  });
  final BlockingSection selected;
  final Map<BlockingSection, int?> counts;
  final ValueChanged<BlockingSection> onChanged;
  @override
  State<BlockingTabs> createState() => _BlockingTabsState();
}

class _BlockingTabsState extends State<BlockingTabs> {
  final _scroll = ScrollController();
  final _viewport = GlobalKey(), _selected = GlobalKey();
  Object? _revealIdentity;
  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final selected = widget.selected, counts = widget.counts;
    final identity = (
      selected,
      counts.toString(),
      MediaQuery.sizeOf(context),
      MediaQuery.textScalerOf(context),
    );
    if (_revealIdentity != identity) {
      _revealIdentity = identity;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted ||
            !_scroll.hasClients ||
            ModalRoute.of(context)?.isCurrent == false) {
          return;
        }
        final viewport = _viewport.currentContext?.findRenderObject();
        final item = _selected.currentContext?.findRenderObject();
        if (viewport is! RenderBox ||
            item is! RenderBox ||
            !viewport.hasSize ||
            !item.hasSize) {
          return;
        }
        final x = item.localToGlobal(Offset.zero, ancestor: viewport).dx;
        final delta = x < 0
            ? x
            : x + item.size.width > viewport.size.width
            ? x + item.size.width - viewport.size.width
            : 0.0;
        if (delta != 0) {
          _scroll.jumpTo(
            (_scroll.offset + delta).clamp(
              _scroll.position.minScrollExtent,
              _scroll.position.maxScrollExtent,
            ),
          );
        }
      });
    }
    final colors = Theme.of(context).colorScheme;
    return SingleChildScrollView(
      key: _viewport,
      controller: _scroll,
      scrollDirection: Axis.horizontal,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Row(
          children: [
            for (final section in BlockingSection.values)
              Padding(
                padding: const EdgeInsets.only(right: 20),
                child: Semantics(
                  key: selected == section ? _selected : null,
                  selected: selected == section,
                  button: true,
                  child: InkWell(
                    key: ValueKey('blocking-tab-${section.name}'),
                    onTap: () => widget.onChanged(section),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(
                        minWidth: 48,
                        minHeight: 48,
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                blockingSectionLabel(context, section),
                                style: TextStyle(
                                  fontSize: 13,
                                  height: 19 / 13,
                                  fontWeight: selected == section
                                      ? FontWeight.w500
                                      : FontWeight.w400,
                                  color: selected == section
                                      ? colors.onSurface
                                      : colors.onSurfaceVariant,
                                ),
                              ),
                              if (counts[section] != null) ...[
                                const SizedBox(width: 6),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 6,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: selected == section
                                        ? colors.primaryContainer
                                        : colors.surfaceContainerHighest,
                                    borderRadius: BorderRadius.circular(99),
                                  ),
                                  child: Text(
                                    counts[section].toString(),
                                    style: TextStyle(
                                      fontSize: 10,
                                      color: selected == section
                                          ? colors.primary
                                          : colors.onSurfaceVariant,
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                          const SizedBox(height: 5),
                          Container(
                            width: 20,
                            height: 2,
                            decoration: BoxDecoration(
                              color: selected == section
                                  ? colors.primary
                                  : Colors.transparent,
                              borderRadius: BorderRadius.circular(1),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class BlockingHelpIcon extends StatelessWidget {
  const BlockingHelpIcon({super.key});
  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: Container(
      width: 20,
      height: 20,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: Theme.of(context).colorScheme.outline),
      ),
      child: Text(
        '?',
        textScaler: TextScaler.noScaling,
        style: TextStyle(
          fontFamily: 'Inter',
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: Theme.of(context).colorScheme.onSurfaceVariant,
        ),
      ),
    ),
  );
}

class BlockingLimitCard extends StatelessWidget {
  const BlockingLimitCard({required this.limit, this.onOpen, super.key});
  final int limit;
  final VoidCallback? onOpen;
  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme, strings = context.l10n;
    final large = MediaQuery.textScalerOf(context).scale(12) > 18;
    final description = Row(
      children: [
        AppGlyphIcon(AppGlyph.lockOutline, size: 16, color: colors.primary),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                strings.blockingLimitTitle(limit),
                style: const TextStyle(
                  fontSize: 12,
                  height: 17 / 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                strings.blockingLimitDescription,
                style: TextStyle(
                  fontSize: 10,
                  height: 14 / 10,
                  color: colors.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ],
    );
    final action = TextButton(
      key: const ValueKey('blocking-premium'),
      onPressed: onOpen,
      style: TextButton.styleFrom(
        padding: const EdgeInsets.symmetric(horizontal: 4),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            strings.blockingPremiumTitle,
            style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w500),
          ),
          const SizedBox(width: 2),
          AppGlyphIcon(AppGlyph.chevronRight, size: 14, color: colors.primary),
        ],
      ),
    );
    return Container(
      constraints: const BoxConstraints(minHeight: 60),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: colors.primaryContainer,
        borderRadius: BorderRadius.circular(14),
      ),
      child: large
          ? Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                description,
                Align(alignment: Alignment.centerRight, child: action),
              ],
            )
          : Row(
              children: [
                Expanded(child: description),
                const SizedBox(width: 6),
                action,
              ],
            ),
    );
  }
}

class BlockingSearch extends StatelessWidget {
  const BlockingSearch({
    required this.controller,
    required this.hint,
    required this.onChanged,
    this.onSubmitted,
    this.enabled = true,
    super.key,
  });
  final TextEditingController controller;
  final String hint;
  final ValueChanged<String> onChanged;
  final ValueChanged<String>? onSubmitted;
  final bool enabled;
  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    // Inset only the painted fill. Keep the field and clear action at 48.
    return Stack(
      alignment: Alignment.center,
      children: [
        Positioned.fill(
          top: 6,
          bottom: 6,
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(10),
              color: colors.surfaceContainerLow,
            ),
          ),
        ),
        TextField(
          key: const ValueKey('blocking-search-input'),
          controller: controller,
          enabled: enabled,
          onChanged: onChanged,
          onSubmitted: onSubmitted,
          textInputAction: onSubmitted == null
              ? TextInputAction.done
              : TextInputAction.search,
          style: const TextStyle(fontSize: 12, height: 17 / 12),
          cursorColor: colors.primary,
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: TextStyle(color: colors.onSurfaceVariant, fontSize: 12),
            isDense: true,
            filled: false,
            contentPadding: const EdgeInsets.symmetric(
              vertical: 14,
              horizontal: 10,
            ),
            border: InputBorder.none,
            enabledBorder: InputBorder.none,
            focusedBorder: InputBorder.none,
            disabledBorder: InputBorder.none,
            prefixIconConstraints: const BoxConstraints(
              minHeight: 48,
              minWidth: 31,
            ),
            prefixIcon: Padding(
              padding: const EdgeInsets.only(left: 10, right: 7),
              child: AppGlyphIcon(
                AppGlyph.search,
                size: 14,
                color: colors.outline,
              ),
            ),
            suffixIcon: controller.text.isEmpty
                ? null
                : IconButton(
                    key: const ValueKey('blocking-clear'),
                    tooltip: context.l10n.blockingClearSearch,
                    onPressed: enabled
                        ? () {
                            controller.clear();
                            onChanged('');
                          }
                        : null,
                    icon: AppGlyphIcon(
                      AppGlyph.close,
                      size: 14,
                      color: colors.outline,
                    ),
                  ),
          ),
        ),
      ],
    );
  }
}

class BlockingInfoCard extends StatelessWidget {
  const BlockingInfoCard({
    required this.title,
    required this.description,
    this.action,
    this.tone,
    this.note = false,
    super.key,
  });
  final String title, description;
  final Widget? action;
  final Color? tone;
  final bool note;
  @override
  Widget build(BuildContext context) => AppSurface.frosted(
    cornerRadius: 16,
    child: ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 52),
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: note ? 14 : 12,
          vertical: note ? 12 : 2,
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 6,
                        height: 6,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: tone ?? blockingWarning(context),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          title,
                          style: const TextStyle(
                            fontSize: 11,
                            height: 16 / 11,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: note ? 6 : 2),
                  Text(
                    description,
                    style: TextStyle(
                      fontSize: 10,
                      height: note ? 1.9 : 1.4,
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            if (action != null) ...[
              const SizedBox(width: 8),
              ConstrainedBox(
                constraints: BoxConstraints(
                  maxWidth: MediaQuery.sizeOf(context).width * .34,
                ),
                child: action!,
              ),
            ],
          ],
        ),
      ),
    ),
  );
}

class BlockingPill extends StatelessWidget {
  const BlockingPill({
    required this.label,
    this.onPressed,
    this.primary = false,
    super.key,
  });
  final String label;
  final VoidCallback? onPressed;
  final bool primary;
  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return TextButton(
      onPressed: onPressed,
      style: TextButton.styleFrom(
        minimumSize: const Size(48, 48),
        padding: EdgeInsets.zero,
        tapTargetSize: MaterialTapTargetSize.padded,
      ),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: primary && onPressed != null
              ? colors.primaryContainer
              : primary
              ? colors.surfaceContainerHighest
              : colors.surfaceContainerLow,
          borderRadius: BorderRadius.circular(999),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            height: 16 / 12,
            fontWeight: primary ? FontWeight.w500 : FontWeight.w400,
            color: primary && onPressed != null
                ? colors.primary
                : colors.onSurfaceVariant,
          ),
        ),
      ),
    );
  }
}

class BlockingEntryRow extends StatelessWidget {
  const BlockingEntryRow({
    required this.title,
    required this.subtitle,
    required this.action,
    this.artist,
    this.meta,
    this.onOpen,
    this.compact = false,
    super.key,
  });
  final String title, subtitle;
  final String? meta;
  final Artist? artist;
  final Widget action;
  final VoidCallback? onOpen;
  final bool compact;
  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.onSurfaceVariant;
    final avatar = ArtistAvatar(
      artist: artist ?? const Artist(),
      size: compact ? 44 : 52,
    );
    return ConstrainedBox(
      constraints: BoxConstraints(minHeight: compact ? 68 : 82),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          children: [
            if (onOpen != null)
              Semantics(
                button: true,
                label: title,
                child: InkWell(onTap: onOpen, child: avatar),
              )
            else
              avatar,
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 13,
                      height: 19 / 13,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    subtitle,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 10,
                      height: 14 / 10,
                      color: color,
                    ),
                  ),
                  if (meta != null) ...[
                    const SizedBox(height: 3),
                    Text(
                      meta!,
                      style: TextStyle(
                        fontSize: 10,
                        height: 14 / 10,
                        color: color,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 12),
            action,
          ],
        ),
      ),
    );
  }
}

class BlockingMuteStatus extends ConsumerWidget {
  const BlockingMuteStatus({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(officialMuteProvider);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (state.isLoading || state.isSaving) const LinearProgressIndicator(),
        if (state.failure != null)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Wrap(
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 8,
              children: [
                Text(
                  state.needsVerification
                      ? context.l10n.blockingManagementPageTitle3
                      : context.l10n.blockingManagementPageTitle4,
                ),
                TextButton(
                  key: const ValueKey('blocking-mute-retry'),
                  onPressed: state.isLoading || state.isSaving
                      ? null
                      : ref.read(officialMuteProvider.notifier).refresh,
                  child: Text(context.l10n.reload),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

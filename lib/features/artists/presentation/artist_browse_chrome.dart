import 'package:go_router/go_router.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../../app/theme/app_theme.dart';
import '../../../shared/theme/app_surfaces.dart';
import '../../../shared/widgets/app_glyph.dart';
import '../../../shared/widgets/app_modal.dart';
import '../../artworks/domain/bookmark_visibility.dart';
import '../application/artist_browse_state.dart';

class ArtistBrowseTheme extends StatelessWidget {
  const ArtistBrowseTheme({required this.child, super.key});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final base = Theme.of(context);
    if (base.brightness == Brightness.light) return child;
    final colors = base.colorScheme.copyWith(
      surface: AppColors.darkBackground,
      onSurface: AppColors.commentDarkText,
      onSurfaceVariant: AppColors.commentDarkTextSecondary,
      outline: AppColors.commentDarkTextMuted,
      outlineVariant: AppColors.commentDarkBorder,
      surfaceContainerLow: AppColors.commentDarkSurface,
      surfaceContainerHighest: AppColors.commentDarkRaisedSurface,
    );
    return Theme(
      data: base.copyWith(
        colorScheme: colors,
        scaffoldBackgroundColor: colors.surface,
        textTheme: base.textTheme.apply(
          bodyColor: colors.onSurface,
          displayColor: colors.onSurface,
        ),
        iconTheme: base.iconTheme.copyWith(color: colors.onSurface),
        extensions: [
          ...base.extensions.values,
          AppSurfaces.of(context).copyWith(
            panel: AppSurfaces.darkGlass,
            panelEdge: const Color(0x14FFFFFF),
          ),
        ],
      ),
      child: child,
    );
  }
}

class ArtistVisibilityButton extends ConsumerWidget {
  const ArtistVisibilityButton({
    required this.value,
    required this.onChanged,
    super.key,
  });
  final BookmarkVisibility value;
  final ValueChanged<BookmarkVisibility> onChanged;
  @override
  Widget build(BuildContext context, WidgetRef ref) => TextButton(
    style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
    onPressed: () async {
      final scope = ref.read(artistInteractionScopeProvider);
      final next = await showAppDialog<BookmarkVisibility>(
        context: context,
        builder: (context) => ArtistScopeGuard(
          child: SimpleDialog(
            title: Text(context.l10n.artistFollowingScope),
            children: [
              for (final option in BookmarkVisibility.values)
                SimpleDialogOption(
                  onPressed: () => Navigator.pop(context, option),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 24,
                    vertical: 16,
                  ),
                  child: Text(
                    option == BookmarkVisibility.public
                        ? context.l10n.artistFollowButtonTitle
                        : context.l10n.privateFollowing,
                  ),
                ),
            ],
          ),
        ),
      );
      if (context.mounted &&
          next != null &&
          scope == ref.read(artistInteractionScopeProvider)) {
        onChanged(next);
      }
    },
    child: Text(
      value == BookmarkVisibility.public
          ? context.l10n.artistFollowButtonTitle
          : context.l10n.privateFollowing,
      style: const TextStyle(fontSize: 11),
    ),
  );
}

class ArtistScopeGuard extends ConsumerWidget {
  const ArtistScopeGuard({required this.child, super.key});
  final Widget child;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.listen(
      artistInteractionScopeProvider,
      (_, _) => WidgetsBinding.instance.addPostFrameCallback((_) {
        if (context.mounted && ModalRoute.of(context)?.isCurrent == true) {
          Navigator.of(context).pop();
        }
      }),
    );
    return child;
  }
}

bool artistCanPop(BuildContext context) =>
    GoRouter.maybeOf(context)?.canPop() ?? Navigator.of(context).canPop();
void leaveArtistPage(BuildContext context) {
  final router = GoRouter.maybeOf(context);
  if (router != null) {
    if (router.canPop()) {
      router.pop();
    } else {
      router.go('/home');
    }
  } else if (Navigator.of(context).canPop()) {
    Navigator.pop(context);
  }
}

class ArtistBrowseHeader extends StatelessWidget {
  const ArtistBrowseHeader({
    required this.title,
    this.actions = const [],
    super.key,
  });
  final String title;
  final List<Widget> actions;
  @override
  Widget build(BuildContext context) => ConstrainedBox(
    constraints: const BoxConstraints(minHeight: 52),
    child: Row(
      children: [
        SizedBox(
          width: 48,
          height: 52,
          child: IconButton(
            onPressed: () => leaveArtistPage(context),
            tooltip: artistCanPop(context)
                ? MaterialLocalizations.of(context).backButtonTooltip
                : context.l10n.settingsSectionsChild,
            icon: AppGlyphIcon(
              artistCanPop(context) ? AppGlyph.chevronLeft : AppGlyph.home,
              size: 22,
            ),
          ),
        ),
        Expanded(
          child: Text(
            title,
            style: const TextStyle(
              fontSize: 17,
              height: 25 / 17,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
        ...actions,
        const SizedBox(width: 8),
      ],
    ),
  );
}

class ArtistSectionTabs<T> extends StatefulWidget {
  const ArtistSectionTabs({
    required this.values,
    required this.selected,
    required this.label,
    required this.onChanged,
    required this.keyFor,
    this.distribute = false,
    this.count,
    super.key,
  });
  final List<T> values;
  final T selected;
  final String Function(T) label, keyFor;
  final ValueChanged<T> onChanged;
  final bool distribute;
  final int? Function(T)? count;
  @override
  State<ArtistSectionTabs<T>> createState() => _ArtistSectionTabsState<T>();
}

class _ArtistSectionTabsState<T> extends State<ArtistSectionTabs<T>> {
  final _scroll = ScrollController(),
      _viewport = GlobalKey(),
      _selectedTab = GlobalKey();
  Object? _revealIdentity;
  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final values = widget.values,
        selected = widget.selected,
        label = widget.label,
        keyFor = widget.keyFor,
        onChanged = widget.onChanged,
        distribute = widget.distribute;
    final palette = AppActionColors.of(context);
    final colors = Theme.of(context).colorScheme;
    Widget tab(T value) => Semantics(
      key: value == selected ? _selectedTab : null,
      selected: value == selected,
      button: true,
      child: InkWell(
        key: ValueKey(keyFor(value)),
        onTap: () => onChanged(value),
        child: Container(
          constraints: const BoxConstraints(minHeight: 48, minWidth: 48),
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    label(value),
                    maxLines: 1,
                    style: TextStyle(
                      fontSize: 13,
                      height: 19 / 13,
                      fontWeight: value == selected
                          ? FontWeight.w500
                          : FontWeight.w400,
                      color: value == selected
                          ? colors.onSurface
                          : colors.onSurfaceVariant,
                    ),
                  ),
                  if (widget.count?.call(value) case final count?) ...[
                    const SizedBox(width: 7),
                    DecoratedBox(
                      decoration: ShapeDecoration(
                        color: value == selected
                            ? palette.soft
                            : colors.surfaceContainerLow,
                        shape: const StadiumBorder(),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        child: Text(
                          '$count',
                          style: TextStyle(
                            fontFamily: 'Inter',
                            fontSize: 10,
                            height: 1.4,
                            color: value == selected
                                ? palette.onSoft
                                : colors.onSurfaceVariant,
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 4),
              Container(
                width: 20,
                height: 2,
                decoration: BoxDecoration(
                  color: value == selected
                      ? palette.onSoft
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(1),
                ),
              ),
            ],
          ),
        ),
      ),
    );
    final large = MediaQuery.textScalerOf(context).scale(13) > 19;
    final identity = (
      selected,
      large,
      MediaQuery.sizeOf(context),
      MediaQuery.textScalerOf(context),
    );
    if (_revealIdentity != identity) {
      _revealIdentity = identity;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || !_scroll.hasClients) return;
        if (ModalRoute.of(context)?.isCurrent == false) return;
        if (selected == values.first) {
          if (_scroll.offset != 0) _scroll.jumpTo(0);
          return;
        }
        final viewport = _viewport.currentContext?.findRenderObject(),
            item = _selectedTab.currentContext?.findRenderObject();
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
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: distribute && !large ? 10 : 16),
      child: distribute && !large
          ? Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: values.map(tab).toList(),
            )
          : SingleChildScrollView(
              key: _viewport,
              controller: _scroll,
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  for (final value in values)
                    Padding(
                      padding: const EdgeInsets.only(right: 16),
                      child: tab(value),
                    ),
                ],
              ),
            ),
    );
  }
}

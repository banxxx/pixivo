import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../../shared/theme/app_press.dart';
import '../../../shared/theme/collection_style.dart';
import '../../../shared/widgets/app_glyph.dart';
import '../../../shared/widgets/series_confirmation.dart';
import '../../../shared/widgets/app_modal.dart';
import '../../auth/application/auth_providers.dart';
import '../application/manga_providers.dart';
import '../application/manga_series_scope.dart';
import '../domain/manga_repository.dart';
import 'manga_labels.dart';

class MangaSeriesModalGuard extends ConsumerWidget {
  const MangaSeriesModalGuard({
    required this.scope,
    required this.child,
    this.series,
    super.key,
  });
  final MangaSeriesScope scope;
  final MangaSeries? series;
  final Widget child;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final stale =
        scope != ref.watch(mangaSeriesScopeProvider) ||
        series != null && ref.watch(mangaSeriesGateProvider(series!)) != null;
    if (stale) {
      final route = ModalRoute.of(context);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!context.mounted || route?.isActive != true) return;
        if (route!.isCurrent) {
          Navigator.pop(context);
        } else {
          Navigator.of(context).removeRoute(route);
        }
      });
    }
    return stale ? const SizedBox.shrink() : child;
  }
}

class MangaSeriesConfirmDialog extends StatelessWidget {
  const MangaSeriesConfirmDialog({this.series, this.login = false, super.key});
  final MangaSeries? series;
  final bool login;
  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return SeriesConfirmation(
      keyPrefix: 'series',
      login: login,
      title: login ? l.mangaSeriesLoginTitle : l.mangaSeriesUnfollowTitle,
      description: login
          ? l.mangaSeriesLoginBody
          : l.mangaSeriesUnfollowBody(series?.title ?? l.mangaSeriesPageTitle),
      confirmLabel: login ? l.novelGoLogin : l.mangaSeriesPageChild16,
    );
  }
}

class MangaWatchButton extends ConsumerStatefulWidget {
  const MangaWatchButton({
    required this.seriesId,
    this.series,
    this.compact = false,
    this.onConfirmed,
    super.key,
  });
  final String seriesId;
  final MangaSeries? series;
  final bool compact;
  final ValueChanged<bool>? onConfirmed;
  @override
  ConsumerState<MangaWatchButton> createState() => _MangaWatchButtonState();
}

class _MangaWatchButtonState extends ConsumerState<MangaWatchButton> {
  bool _confirming = false;
  bool current(MangaSeriesScope scope) =>
      mounted &&
      scope == ref.read(mangaSeriesScopeProvider) &&
      (widget.series == null ||
          ref.read(mangaSeriesGateProvider(widget.series!)) == null);

  Future<void> act() async {
    if (_confirming) return;
    final scope = ref.read(mangaSeriesScopeProvider);
    if (!current(scope)) return;
    final l = context.l10n;
    final provider = mangaWatchProvider(widget.seriesId);
    final user = ref.read(currentUserIdProvider);
    var state = ref.read(provider);
    if (user != null && state.isBusy) return;
    if (user != null && (state.needsVerification || state.watching == null)) {
      await ref.read(provider.notifier).verify();
      return;
    }
    final desired = state.watching != true;
    if (user == null || !desired) {
      setState(() => _confirming = true);
      final yes = await showAppDialog<bool>(
        context: context,
        barrierColor: CollectionStyle.dark(context)
            ? const Color(0x8F000000)
            : const Color(0x4D000000),
        useSafeArea: false,
        builder: (_) => MangaSeriesModalGuard(
          scope: scope,
          series: widget.series,
          child: MangaSeriesConfirmDialog(
            series: widget.series,
            login: user == null,
          ),
        ),
      );
      if (!mounted) return;
      setState(() => _confirming = false);
      if (yes != true || !current(scope)) return;
      if (user == null) {
        await context.push(
          Uri(
            path: '/login',
            queryParameters: {
              'next': '/manga/series/${Uri.encodeComponent(widget.seriesId)}',
            },
          ).toString(),
        );
        return;
      }
    }
    if (!current(scope)) return;
    state = ref.read(provider);
    if (state.isBusy ||
        state.needsVerification ||
        state.watching == null ||
        state.watching == desired) {
      return;
    }
    final ok = await ref.read(provider.notifier).setWatching(desired);
    if (!current(scope) || !ok) return;
    if (widget.onConfirmed != null) {
      widget.onConfirmed!(desired);
    } else if (mounted) {
      ScaffoldMessenger.maybeOf(context)?.showSnackBar(
        SnackBar(
          content: Text(
            desired
                ? l.mangaSeriesFollowingAdded
                : l.mangaSeriesFollowingRemoved,
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(currentUserIdProvider);
    final s = user == null
        ? const MangaWatchState()
        : ref.watch(mangaWatchProvider(widget.seriesId));
    final l = context.l10n;
    final shortWatch = widget.compact
        ? l.novelSeriesWatch
        : l.mangaSeriesPageLabel6;
    final label = user == null
        ? shortWatch
        : s.isBusy
        ? l.mangaSeriesPageLabel2
        : s.needsVerification
        ? l.mangaSeriesPageLabel3
        : s.watching == null
        ? l.mangaSeriesPageLabel4
        : s.watching!
        ? l.mangaSeriesPageLabel5
        : shortWatch;
    final blocked =
        widget.series != null &&
        ref.watch(mangaSeriesGateProvider(widget.series!)) != null;
    final disabled = _confirming || s.isBusy || blocked;
    if (widget.compact) {
      final colors = Theme.of(context).colorScheme;
      return TextButton(
        key: ValueKey('manga-watch-${widget.seriesId}'),
        onPressed: disabled ? null : act,
        style: TextButton.styleFrom(
          minimumSize: const Size(58, 48),
          padding: EdgeInsets.zero,
          foregroundColor: colors.onSurface,
        ).withoutPressOverlay(),
        child: Container(
          constraints: const BoxConstraints(minWidth: 58, minHeight: 21),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
          decoration: BoxDecoration(
            color: CollectionStyle.dark(context)
                ? CollectionStyle.panel(context)
                : Colors.white,
            borderRadius: BorderRadius.circular(100),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              AppGlyphIcon(
                s.watching == true ? AppGlyph.check : AppGlyph.plus,
                size: 10,
              ),
              const SizedBox(width: 4),
              Flexible(
                child: Text(
                  label,
                  style: const TextStyle(
                    fontSize: 9,
                    height: 13 / 9,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }
    final button = TextButton.icon(
      key: ValueKey('manga-watch-${widget.seriesId}'),
      onPressed: disabled ? null : act,
      style: TextButton.styleFrom(
        minimumSize: const Size(100, 48),
        padding: const EdgeInsets.symmetric(horizontal: 16),
      ).withoutPressOverlay(),
      icon: Icon(s.watching == true ? Icons.check : Icons.add, size: 18),
      label: Text(label, style: const TextStyle(fontSize: 14)),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        button,
        if (s.needsVerification) Text(l.mangaSeriesPageChildren3),
        if (s.failure != null) Text(mangaFailureLabel(s.failure)),
      ],
    );
  }
}

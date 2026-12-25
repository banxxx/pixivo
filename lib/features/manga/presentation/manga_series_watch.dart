import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../../shared/theme/app_press.dart';
import '../../../shared/widgets/app_frosted_modal_surface.dart';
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
    final safe = MediaQuery.viewPaddingOf(context);
    final large = MediaQuery.textScalerOf(context).scale(14) > 21;
    Widget action(bool yes) => SizedBox(
      width: double.infinity,
      height: large ? 64 : 48,
      child: FilledButton(
        key: ValueKey(yes ? 'series-confirm' : 'series-cancel'),
        onPressed: () => Navigator.pop(context, yes),
        style: FilledButton.styleFrom(
          backgroundColor: yes
              ? login
                    ? const Color(0xFF2F6BFF)
                    : const Color(0xFFFF4F5D)
              : Theme.of(context).colorScheme.surfaceContainerHighest,
          foregroundColor: yes
              ? Colors.white
              : Theme.of(context).colorScheme.onSurface,
        ).withoutPressOverlay(),
        child: Text(
          yes
              ? login
                    ? l.novelGoLogin
                    : l.mangaSeriesPageChild16
              : l.cancel,
        ),
      ),
    );
    final content = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            color: login ? const Color(0xFFEFF1FF) : const Color(0xFFFFEFF1),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Icon(
            login ? Icons.help_outline : Icons.warning_amber_outlined,
            color: login ? const Color(0xFF2F6BFF) : const Color(0xFFFF4F5D),
          ),
        ),
        const SizedBox(height: 16),
        Text(
          login ? l.mangaSeriesLoginTitle : l.mangaSeriesUnfollowTitle,
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontSize: 20,
            height: 1.45,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 16),
        Text(
          login
              ? l.mangaSeriesLoginBody
              : l.mangaSeriesUnfollowBody(
                  series?.title ?? l.mangaSeriesPageTitle,
                ),
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 13, height: 1.6),
        ),
      ],
    );
    final standard = SingleChildScrollView(
      child: ConstrainedBox(
        key: const ValueKey('series-confirm-dialog'),
        constraints: const BoxConstraints(minHeight: 300),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              content,
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(child: action(false)),
                  const SizedBox(width: 12),
                  Expanded(child: action(true)),
                ],
              ),
            ],
          ),
        ),
      ),
    );
    final enlarged = Padding(
      key: const ValueKey('series-confirm-dialog'),
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Flexible(child: SingleChildScrollView(child: content)),
          const SizedBox(height: 16),
          action(false),
          const SizedBox(height: 12),
          action(true),
        ],
      ),
    );
    return Padding(
      padding: EdgeInsets.symmetric(vertical: math.max(safe.top, safe.bottom)),
      child: Dialog(
        backgroundColor: Colors.transparent,
        elevation: 0,
        constraints: const BoxConstraints(maxWidth: 340),
        insetPadding: const EdgeInsets.symmetric(horizontal: 25, vertical: 24),
        child: AppFrostedModalSurface(child: large ? enlarged : standard),
      ),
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
    final label = user == null
        ? l.mangaSeriesPageLabel6
        : s.isBusy
        ? l.mangaSeriesPageLabel2
        : s.needsVerification
        ? l.mangaSeriesPageLabel3
        : s.watching == null
        ? l.mangaSeriesPageLabel4
        : s.watching!
        ? l.mangaSeriesPageLabel5
        : l.mangaSeriesPageLabel6;
    final blocked =
        widget.series != null &&
        ref.watch(mangaSeriesGateProvider(widget.series!)) != null;
    final button = TextButton.icon(
      key: ValueKey('manga-watch-${widget.seriesId}'),
      onPressed: _confirming || s.isBusy || blocked ? null : act,
      style: TextButton.styleFrom(
        backgroundColor: widget.compact ? Colors.white : null,
        foregroundColor: widget.compact ? const Color(0xFF17181A) : null,
        minimumSize: Size(widget.compact ? 58 : 100, 48),
        padding: EdgeInsets.symmetric(horizontal: widget.compact ? 10 : 16),
      ).withoutPressOverlay(),
      icon: Icon(
        s.watching == true ? Icons.check : Icons.add,
        size: widget.compact ? 12 : 18,
      ),
      label: Text(label, style: TextStyle(fontSize: widget.compact ? 10 : 14)),
    );
    if (widget.compact) return button;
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

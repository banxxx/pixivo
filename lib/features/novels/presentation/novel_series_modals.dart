import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../../shared/theme/app_press.dart';
import '../../../shared/widgets/app_frosted_modal_surface.dart';
import '../application/novel_series_detail_providers.dart';
import '../application/novel_action_scope.dart';
import '../domain/novel.dart';

class NovelSeriesModalGuard extends ConsumerWidget {
  const NovelSeriesModalGuard({
    required this.scope,
    required this.child,
    this.series,
    super.key,
  });
  final NovelActionScope scope;
  final NovelSeries? series;
  final Widget child;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final stale =
        scope != ref.watch(novelActionScopeProvider) ||
        series != null && ref.watch(novelSeriesBlockedProvider(series!.id));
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

class NovelSeriesConfirmDialog extends StatelessWidget {
  const NovelSeriesConfirmDialog({this.series, this.login = false, super.key});
  final NovelSeries? series;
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
        key: ValueKey(yes ? 'ns-confirm' : 'ns-cancel'),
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
                    : l.novelSeriesUnfollow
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
          login ? l.novelSeriesLoginTitle : l.novelSeriesUnfollowTitle,
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontSize: 20,
            height: 1.45,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 16),
        Text(
          login ? l.novelSeriesLoginBody : l.novelSeriesUnfollowBody,
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 13, height: 1.6),
        ),
      ],
    );
    final standard = SingleChildScrollView(
      child: ConstrainedBox(
        key: const ValueKey('ns-confirm-dialog'),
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
      key: const ValueKey('ns-confirm-dialog'),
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

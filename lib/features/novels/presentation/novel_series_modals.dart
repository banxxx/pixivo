import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../../shared/widgets/series_confirmation.dart';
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
    return SeriesConfirmation(
      keyPrefix: 'ns',
      login: login,
      title: login ? l.novelSeriesLoginTitle : l.novelSeriesUnfollowTitle,
      description: login ? l.novelSeriesLoginBody : l.novelSeriesUnfollowBody,
      confirmLabel: login ? l.novelGoLogin : l.novelSeriesUnfollow,
    );
  }
}

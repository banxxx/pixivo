import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../shared/widgets/app_action_feedback.dart';
import '../../../shared/widgets/connection_recovery_notice.dart';
import '../application/novel_connection_recovery.dart';
import '../application/novel_providers.dart';
import '../domain/novel.dart';

class NovelConnectionRecoveryNotice extends ConsumerWidget {
  const NovelConnectionRecoveryNotice({
    required this.query,
    required this.buttonKey,
    super.key,
  });

  final NovelQuery query;
  final Key buttonKey;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!ref.watch(novelConnectionRecoveryProvider)) {
      return const SizedBox.shrink();
    }
    final feed = ref.watch(novelFeedProvider(query));
    final controller = ref.read(novelFeedProvider(query).notifier);
    return AppPositionedFeedback(
      bottomObstruction: MediaQuery.paddingOf(context).bottom,
      child: ConnectionRecoveryNotice(
        buttonKey: buttonKey,
        busy: feed.isInitialLoading || feed.isRefreshing,
        onTap: () async {
          ref.read(novelConnectionRecoveryProvider.notifier).dismiss();
          await controller.refresh();
        },
      ),
    );
  }
}

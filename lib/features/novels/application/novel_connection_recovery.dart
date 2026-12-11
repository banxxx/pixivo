import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../settings/application/app_preferences_provider.dart';
import 'novel_action_scope.dart';

final novelConnectionRecoveryProvider =
    NotifierProvider.autoDispose<NovelConnectionRecovery, bool>(
      NovelConnectionRecovery.new,
    );

class NovelConnectionRecovery extends Notifier<bool> {
  @override
  bool build() {
    ref.watch(novelActionScopeProvider);
    ref.listen(networkAccessProvider, (previous, next) {
      final access = next.value;
      if (access == NetworkAccess.offline) {
        state = false;
      } else if (previous?.value == NetworkAccess.offline &&
          (access == NetworkAccess.wifi ||
              access == NetworkAccess.cellular ||
              access == NetworkAccess.other)) {
        state = true;
      }
    });
    return false;
  }

  void dismiss() => state = false;
}

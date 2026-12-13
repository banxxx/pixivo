import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/demo_interactions.dart';
import '../../artworks/application/artwork_account_scope.dart';
import '../../auth/application/auth_providers.dart';

enum SampleAction {
  followTag,
  like,
  translation,
  tagReport,
  commentReport,
  message,
}

typedef SampleTarget = (SampleAction, Object);

// A scope change discards all sample interactions, including open sheets.
final demoSocialOwnerProvider = Provider((ref) {
  if (!ref.watch(demoInteractionsProvider)) {
    return null;
  }
  final viewer = ref.watch(currentUserIdProvider);
  return viewer == null
      ? null
      : (ref.watch(artworkAccountScopeProvider), viewer);
});
final demoSocialProvider = NotifierProvider<DemoSocial, Map<SampleTarget, int>>(
  DemoSocial.new,
);

class DemoSocial extends Notifier<Map<SampleTarget, int>> {
  @override
  Map<SampleTarget, int> build() {
    ref.watch(demoSocialOwnerProvider);
    return const {};
  }

  void toggle(SampleTarget target) {
    if (ref.read(demoSocialOwnerProvider) == null) {
      return;
    }
    state = state.containsKey(target)
        ? ({...state}..remove(target))
        : {...state, target: 0};
  }

  void record(SampleTarget target, int choice) {
    if (ref.read(demoSocialOwnerProvider) != null) {
      state = {...state, target: choice};
    }
  }
}

final sampleChoiceProvider = Provider.autoDispose.family<int?, SampleTarget>(
  (ref, target) => ref.watch(demoSocialProvider.select((s) => s[target])),
);

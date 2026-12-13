import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/demo_interactions.dart';
import '../../artworks/application/artwork_account_scope.dart';

// These orders never enter a remote query, URL or persisted search filter.
enum DemoSearchOrder { combined, popular }

final demoSearchOrderProvider = NotifierProvider.autoDispose
    .family<SampleSortController, DemoSearchOrder?, Object>(
      SampleSortController.new,
    );

class SampleSortController extends Notifier<DemoSearchOrder?> {
  SampleSortController(this.query);
  final Object query;
  @override
  DemoSearchOrder? build() {
    ref.watch(artworkAccountScopeProvider);
    ref.watch(demoInteractionsProvider);
    return null;
  }

  void select(DemoSearchOrder? next) {
    if (ref.read(demoInteractionsProvider)) {
      state = next;
    }
  }
}

List<T> orderSamples<T>(
  List<T> input,
  DemoSearchOrder? order,
  int? Function(T) count,
) {
  if (order == null) {
    return input;
  }
  final values = input.indexed.toList();
  int score((int, T) item) =>
      (count(item.$2) ?? 0) ~/
      (order == DemoSearchOrder.combined ? item.$1 + 1 : 1);
  values.sort((a, b) {
    final delta = score(b).compareTo(score(a));
    return delta == 0 ? a.$1.compareTo(b.$1) : delta;
  });
  return values.map((item) => item.$2).toList();
}

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app_data_mode.dart';

/// Only the demo composition opts into synthetic account interactions.
final enableDemoInteractionsProvider = Provider<bool>((ref) => false);
final demoInteractionsProvider = Provider<bool>(
  (ref) =>
      ref.watch(appDataModeProvider) == AppDataMode.demo &&
      ref.watch(enableDemoInteractionsProvider),
);

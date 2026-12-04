import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/app_data_mode.dart';
import '../../../core/storage/local_data_store.dart';
import '../../../core/storage/local_storage_service.dart';
import '../../../core/storage/memory_local_data_store.dart';
import '../../artworks/application/artwork_account_scope.dart';

/// The normal entry point supplies Drift. Previews and tests stay isolated.
final localDataStoreProvider = Provider<LocalDataStore>(
  (ref) => MemoryLocalDataStore(),
);

final localStorageServiceProvider = Provider<LocalStorageService>((ref) {
  final service = LocalStorageService(ref.watch(localDataStoreProvider));
  ref.onDispose(() => unawaited(service.close().catchError((Object _) {})));
  return service;
});

final localStorageSessionProvider = Provider<LocalStorageSession>((ref) {
  final scope = ref.watch(artworkAccountScopeProvider);
  final mode = ref.watch(appDataModeProvider);
  final service = ref.watch(localStorageServiceProvider);
  final session = service.openSession('${mode.name}:${scope.accountScope}');
  ref.onDispose(session.invalidate);
  return session;
});

final localStorageIssueProvider = StreamProvider<LocalStorageIssue?>((ref) {
  final service = ref.watch(localStorageServiceProvider);
  return Stream<LocalStorageIssue?>.multi((controller) {
    final subscription = service.issues.listen(
      controller.add,
      onError: controller.addError,
      onDone: controller.close,
    );
    controller.add(service.issue);
    controller.onCancel = subscription.cancel;
  });
});

import 'dart:async';
import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';

import '../core/config/app_data_mode.dart';
import '../core/storage/drift_local_data_store.dart';
import '../features/artworks/application/artwork_account_scope.dart';
import '../features/downloads/application/download_controller.dart';
import '../features/downloads/application/download_manager.dart';
import '../features/downloads/data/background_download_transport.dart';
import '../features/downloads/data/drift_download_store.dart';
import '../features/downloads/data/file_download_files.dart';
import '../features/downloads/data/memory_download_store.dart';
import '../features/downloads/data/platform_download_media_actions.dart';
import '../features/downloads/domain/download_models.dart';
import '../features/history/application/local_storage_providers.dart';

final downloadStoreProvider = Provider<DownloadStore>((ref) {
  final local = ref.watch(localDataStoreProvider);
  return local is DriftLocalDataStore
      ? DriftDownloadStore(local.database)
      : MemoryDownloadStore();
});

final downloadLifecycleProvider = Provider<DownloadLifecycle>((ref) {
  final lifecycle = DownloadLifecycle();
  ref.onDispose(() => unawaited(lifecycle.close().catchError((Object _) {})));
  return lifecycle;
});

final downloadAccountScopeProvider = Provider<String>((ref) {
  final account = ref.watch(artworkAccountScopeProvider);
  final mode = ref.watch(appDataModeProvider);
  return sha256
      .convert(utf8.encode('${mode.name}:${account.accountScope}'))
      .toString();
});

final downloadFilesProvider = Provider<DownloadFiles>((ref) {
  final scope = ref.watch(downloadAccountScopeProvider);
  return FileDownloadFiles(
    rootDirectory: getApplicationSupportDirectory,
    scopeDirectory: 'pixivo_downloads/$scope',
  );
});

final downloadTransportProvider = Provider<DownloadTransport>((ref) {
  ref.watch(artworkAccountScopeProvider);
  return BackgroundDownloadTransport(
    scope: ref.watch(downloadAccountScopeProvider),
  );
});

final downloadMediaActionsProvider = Provider<DownloadMediaActions>(
  (ref) => PlatformDownloadMediaActions(
    files: ref.watch(downloadFilesProvider) as FileDownloadFiles,
  ),
);

final nativeDownloadManagerOverride = downloadManagerProvider.overrideWith((
  ref,
) {
  ref.watch(artworkAccountScopeProvider);
  final scope = ref.watch(downloadAccountScopeProvider);
  final lifecycle = ref.watch(downloadLifecycleProvider);
  final store = ref.watch(downloadStoreProvider);
  final transport = ref.watch(downloadTransportProvider);
  final files = ref.watch(downloadFilesProvider);
  final media = ref.watch(downloadMediaActionsProvider);
  final manager = lifecycle.activate(
    (beforeInitialize) => DownloadManager(
      scope: scope,
      store: store,
      transport: transport,
      files: files,
      mediaActions: media,
      beforeInitialize: beforeInitialize,
    ),
  );
  ref.onDispose(() => lifecycle.release(manager));
  return manager;
});

/// A new account waits for the prior queue to persist its suspended state.
final class DownloadLifecycle {
  DownloadManager? _current;
  final List<DownloadManager> _pending = [];

  DownloadManager activate(
    DownloadManager Function(Future<void> Function()) create,
  ) {
    final previous = _current;
    if (previous != null) release(previous);
    final predecessors = List<DownloadManager>.of(_pending);
    final manager = create(() => _closeManagers(predecessors));
    _current = manager;
    return manager;
  }

  void release(DownloadManager manager) {
    if (!identical(manager, _current)) return;
    _current = null;
    manager.deactivate();
    _pending.add(manager);
    unawaited(_closeManagers([manager]).catchError((Object _) {}));
  }

  Future<void> _closeManagers(List<DownloadManager> managers) async {
    for (final manager in managers) {
      await manager.close();
      _pending.remove(manager);
    }
  }

  Future<void> close() {
    final manager = _current;
    if (manager != null) release(manager);
    return _closeManagers(List.of(_pending));
  }
}

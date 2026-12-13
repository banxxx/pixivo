import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../artworks/application/artwork_account_scope.dart';
import '../../artworks/domain/artwork_detail.dart';
import '../domain/download_models.dart';
import 'download_manager.dart';

export 'download_manager.dart' show DownloadState, imageForDownload;

/// The app supplies an account-bound manager. Unconfigured previews stay inert.
final downloadManagerProvider = Provider<DownloadManager?>((ref) => null);

final downloadControllerProvider =
    NotifierProvider<DownloadController, DownloadState>(DownloadController.new);

final class DownloadController extends Notifier<DownloadState> {
  DownloadManager? _manager;
  int _generation = 0;
  int get generation => _generation;

  @override
  DownloadState build() {
    _generation++;
    ref.watch(artworkAccountScopeProvider);
    final manager = ref.watch(downloadManagerProvider);
    _manager = manager;
    if (manager == null) return DownloadState();
    final subscription = manager.changes.listen((value) {
      if (ref.mounted && identical(_manager, manager)) state = value;
    });
    ref.onDispose(() => unawaited(subscription.cancel()));
    scheduleMicrotask(() {
      if (ref.mounted && identical(_manager, manager)) {
        unawaited(manager.initialize());
      }
    });
    return manager.state;
  }

  Future<String?> enqueue(
    ArtworkDetail detail, {
    DownloadQuality? quality,
    DownloadFormat format = DownloadFormat.original,
    int fromPage = 0,
    int? toPage,
  }) =>
      _manager?.enqueue(
        detail,
        quality: quality,
        format: format,
        fromPage: fromPage,
        toPage: toPage,
      ) ??
      Future.value();

  Future<String?> saveOriginal(ArtworkDetail detail, {int currentPage = 0}) =>
      _manager?.saveOriginal(detail, currentPage: currentPage) ??
      Future.value();

  Future<void> pause(String id) => _manager?.pause(id) ?? Future.value();
  Future<void> resume(String id) => _manager?.resume(id) ?? Future.value();
  Future<void> retry(String id) => _manager?.retry(id) ?? Future.value();
  Future<void> cancel(String id) => _manager?.cancel(id) ?? Future.value();
  Future<void> refresh() => _manager?.refresh() ?? Future.value();
  Future<bool> removeMissingRecord(String id) =>
      _manager?.removeMissingRecord(id) ?? Future.value(false);
  Future<bool> setPreferences(DownloadPreferences preferences) =>
      _manager?.setPreferences(preferences) ?? Future.value(false);
  Future<DownloadBatchResult> deleteJobs(Set<String> ids) =>
      _manager?.deleteJobs(ids) ?? Future.value(DownloadBatchResult());
  Future<DownloadBatchResult> exportJobs(Set<String> ids) =>
      _manager?.exportJobs(ids) ?? Future.value(DownloadBatchResult());
  Future<List<LocalDownloadPage>> openJob(String id) =>
      _manager?.openJob(id) ?? Future.value(const []);
  Future<DownloadShareOutcome> shareArtwork(
    ArtworkDetail detail, {
    ShareOrigin? origin,
  }) =>
      _manager?.shareArtwork(detail, origin: origin) ??
      Future.value(DownloadShareOutcome.unavailable);
  void dismissError() => _manager?.dismissError();
}

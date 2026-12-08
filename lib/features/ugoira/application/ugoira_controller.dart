import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/errors/app_failure.dart';
import '../../../core/network/cancellation_signal.dart';
import '../../artworks/application/artwork_account_scope.dart';
import '../../artworks/application/artwork_providers.dart';
import '../../artworks/domain/artwork_detail.dart';
import '../../auth/application/auth_providers.dart';
import '../../downloads/application/download_controller.dart';
import '../../downloads/domain/download_models.dart';
import '../data/demo_ugoira_repository.dart';
import '../data/isolate_ugoira_processor.dart';
import '../domain/ugoira.dart';

final ugoiraRepositoryProvider = Provider<UgoiraRepository>(
  (ref) => DemoUgoiraRepository(),
);
final ugoiraProcessorProvider = Provider<UgoiraProcessor>(
  (ref) => const IsolateUgoiraProcessor(),
);
final ugoiraProvider = NotifierProvider.autoDispose
    .family<UgoiraController, UgoiraState, String>(UgoiraController.new);

final class UgoiraState {
  const UgoiraState({
    this.clip,
    this.progress,
    this.failure,
    this.canceled = false,
    this.savedJobId,
    this.albumSaved = false,
    this.albumDenied = false,
    this.sharing = false,
    this.openingSettings = false,
    this.settingsFailed = false,
    this.shareOutcome,
    this.savedBytes,
    this.frameCount,
  });
  final UgoiraClip? clip;
  final UgoiraProgress? progress;
  final UgoiraFailure? failure;
  final bool canceled;
  final String? savedJobId;
  final bool albumSaved;
  final bool albumDenied, sharing, openingSettings, settingsFailed;
  final DownloadShareOutcome? shareOutcome;
  final int? savedBytes, frameCount;
  bool get isBusy => progress != null || sharing || openingSettings;

  UgoiraState copyWith({
    UgoiraProgress? progress,
    bool clearProgress = false,
    UgoiraFailure? failure,
    bool clearFailure = false,
    bool? albumSaved,
    bool? albumDenied,
    bool? sharing,
    bool? openingSettings,
    bool? settingsFailed,
    DownloadShareOutcome? shareOutcome,
  }) => UgoiraState(
    clip: clip,
    savedJobId: savedJobId,
    savedBytes: savedBytes,
    frameCount: frameCount,
    canceled: canceled,
    progress: clearProgress ? null : progress ?? this.progress,
    failure: clearFailure ? null : failure ?? this.failure,
    albumSaved: albumSaved ?? this.albumSaved,
    albumDenied: albumDenied ?? this.albumDenied,
    sharing: sharing ?? this.sharing,
    openingSettings: openingSettings ?? this.openingSettings,
    settingsFailed: settingsFailed ?? this.settingsFailed,
    shareOutcome: shareOutcome ?? this.shareOutcome,
  );
}

final class UgoiraController extends Notifier<UgoiraState> {
  UgoiraController(this.artworkId);
  final String artworkId;
  CancellationSignal? _operation;
  int _generation = 0;

  @override
  UgoiraState build() {
    ref.watch(artworkAccountScopeProvider);
    ref.watch(currentUserIdProvider);
    ref.watch(artworkRepositoryProvider);
    ref.watch(downloadManagerProvider);
    ref.watch(ugoiraRepositoryProvider);
    ref.watch(ugoiraProcessorProvider);
    final generation = ++_generation;
    _operation?.cancel();
    ref.onDispose(() {
      _generation++;
      _operation?.cancel();
    });
    scheduleMicrotask(() {
      if (_current(generation)) unawaited(load());
    });
    return const UgoiraState(
      progress: UgoiraProgress(UgoiraPhase.metadata, 0, null),
    );
  }

  bool _current(int generation) => ref.mounted && generation == _generation;

  Future<void> load() async {
    _operation?.cancel();
    final generation = ++_generation;
    final cancellation = _operation = CancellationSignal();
    state = const UgoiraState(
      progress: UgoiraProgress(UgoiraPhase.metadata, 0, null),
    );
    final repository = ref.read(ugoiraRepositoryProvider);
    final processor = ref.read(ugoiraProcessorProvider);
    int? frameCount;
    void progress(UgoiraProgress value) {
      if (_current(generation) && !cancellation.isCancelled) {
        state = UgoiraState(progress: value, frameCount: frameCount);
      }
    }

    try {
      final metadata = await repository.fetchMetadata(
        artworkId,
        cancellation: cancellation,
      );
      cancellation.throwIfCancelled();
      frameCount = metadata.frames.length;
      progress(const UgoiraProgress(UgoiraPhase.downloading, 0, null));
      final archive = await repository.fetchArchive(
        metadata.archive,
        cancellation: cancellation,
        onProgress: progress,
      );
      cancellation.throwIfCancelled();
      progress(
        UgoiraProgress(UgoiraPhase.unpacking, 0, metadata.frames.length),
      );
      final clip = await processor.unpack(
        metadata,
        archive,
        cancellation: cancellation,
        onProgress: progress,
      );
      cancellation.throwIfCancelled();
      if (_current(generation)) state = UgoiraState(clip: clip);
    } catch (error) {
      if (_current(generation)) {
        state = UgoiraState(
          canceled: error is RequestCancelled,
          failure: error is RequestCancelled ? null : _failure(error),
        );
      }
    }
  }

  Future<void> exportGif(ArtworkDetail detail) async {
    final clip = state.clip;
    if (clip == null || state.isBusy || detail.artwork.id != artworkId) return;
    final manager = ref.read(downloadManagerProvider);
    if (manager == null) {
      state = UgoiraState(
        clip: clip,
        failure: const UgoiraFailure(UgoiraFailureKind.unsupported),
      );
      return;
    }
    final generation = ++_generation;
    final cancellation = _operation = CancellationSignal();
    final processor = ref.read(ugoiraProcessorProvider);
    state = UgoiraState(
      clip: clip,
      progress: UgoiraProgress(UgoiraPhase.exporting, 0, clip.frames.length),
    );
    try {
      final jobId = await manager.generateGif(
        detail,
        source: clip.metadata.archive,
        cancellation: cancellation,
        encode: (signal, report) => processor.encodeGif(
          clip,
          cancellation: signal,
          onProgress: (value) {
            report(value.completed, value.total ?? clip.frames.length);
            if (_current(generation) && !cancellation.isCancelled) {
              state = UgoiraState(clip: clip, progress: value);
            }
          },
        ),
      );
      if (jobId == null) throw const UgoiraFailure(UgoiraFailureKind.storage);
      if (_current(generation)) {
        state = UgoiraState(
          clip: clip,
          savedJobId: jobId,
          savedBytes: manager.state.jobs
              .where((j) => j.id == jobId)
              .firstOrNull
              ?.byteCount,
        );
      }
    } catch (error) {
      if (_current(generation)) {
        state = UgoiraState(
          clip: clip,
          canceled: error is RequestCancelled,
          failure: error is RequestCancelled ? null : _failure(error),
        );
      }
    }
  }

  Future<void> saveToAlbum() async {
    final previous = state;
    final id = previous.savedJobId;
    if (id == null || previous.isBusy || previous.albumSaved) return;
    final manager = ref.read(downloadManagerProvider);
    if (manager == null) return;
    final generation = ++_generation;
    state = previous.copyWith(
      clearFailure: true,
      progress: const UgoiraProgress(UgoiraPhase.saving, 0, null),
    );
    try {
      final result = await manager.exportJobs({
        id,
      }, isCurrent: () => _current(generation));
      if (_current(generation)) {
        final success = result.succeeded.contains(id);
        final failure = result.failures[id];
        state = previous.copyWith(
          clearProgress: true,
          clearFailure: success,
          albumSaved: success,
          albumDenied:
              !success && failure?.kind == DownloadFailureKind.permissionDenied,
          failure: success
              ? null
              : _failure(
                  failure ?? const DownloadFailure(DownloadFailureKind.storage),
                ),
        );
      }
    } catch (error) {
      if (_current(generation)) {
        state = previous.copyWith(
          clearProgress: true,
          failure: _failure(error),
          albumDenied: false,
        );
      }
    }
  }

  Future<void> shareGif(ShareOrigin origin) async {
    final previous = state, manager = ref.read(downloadManagerProvider);
    final id = previous.savedJobId;
    if (id == null || previous.isBusy || manager == null) return;
    final generation = ++_generation;
    state = previous.copyWith(sharing: true);
    try {
      final outcome = await manager.shareGeneratedGif(
        id,
        origin: origin,
        isCurrent: () => _current(generation),
      );
      if (_current(generation)) {
        state = previous.copyWith(sharing: false, shareOutcome: outcome);
      }
    } catch (_) {
      if (_current(generation)) {
        state = previous.copyWith(
          sharing: false,
          shareOutcome: DownloadShareOutcome.unavailable,
        );
      }
    }
  }

  Future<void> openAlbumSettings() async {
    final previous = state, manager = ref.read(downloadManagerProvider);
    if (!previous.albumDenied || previous.isBusy || manager == null) return;
    final generation = ++_generation;
    state = previous.copyWith(openingSettings: true, settingsFailed: false);
    try {
      final opened = await manager.openAlbumSettings();
      if (_current(generation)) {
        state = previous.copyWith(
          openingSettings: false,
          settingsFailed: !opened,
        );
      }
    } catch (_) {
      if (_current(generation)) {
        state = previous.copyWith(openingSettings: false, settingsFailed: true);
      }
    }
  }

  void cancel() {
    if (state.progress == null || state.progress?.phase == UgoiraPhase.saving) {
      return;
    }
    _generation++;
    _operation?.cancel();
    state = UgoiraState(
      clip: state.clip,
      savedJobId: state.savedJobId,
      canceled: true,
    );
  }

  /// Foreground work has no OS background encoding guarantee.
  void suspend() {
    if (state.progress != null) cancel();
  }
}

UgoiraFailure _failure(Object error) {
  if (error is UgoiraFailure) return error;
  if (error is DownloadFailure) {
    return UgoiraFailure(switch (error.kind) {
      DownloadFailureKind.permissionDenied =>
        UgoiraFailureKind.permissionDenied,
      DownloadFailureKind.unsupported => UgoiraFailureKind.unsupported,
      DownloadFailureKind.network ||
      DownloadFailureKind.timeout => UgoiraFailureKind.network,
      _ => UgoiraFailureKind.storage,
    });
  }
  if (error is AppFailure &&
      error.kind == AppFailureKind.authenticationRequired) {
    return const UgoiraFailure(UgoiraFailureKind.authenticationRequired);
  }
  if (error is AppFailure && error.kind == AppFailureKind.permissionDenied) {
    return const UgoiraFailure(UgoiraFailureKind.permissionDenied);
  }
  if (error is AppFailure &&
      const {
        AppFailureKind.network,
        AppFailureKind.timeout,
        AppFailureKind.serviceUnavailable,
        AppFailureKind.rateLimited,
      }.contains(error.kind)) {
    return const UgoiraFailure(UgoiraFailureKind.network);
  }
  return const UgoiraFailure(UgoiraFailureKind.storage);
}

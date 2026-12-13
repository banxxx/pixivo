import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/cancellation_signal.dart';
import '../domain/app_info.dart';
import '../domain/app_release.dart';

final appInfoReaderProvider = Provider<AppInfoReader>(
  (ref) => throw StateError('An app info reader must be injected.'),
);
final appBuildInfoProvider = FutureProvider<AppBuildInfo>(
  (ref) => ref.watch(appInfoReaderProvider).read(),
  retry: (_, _) => null,
);
final releaseRepositoryProvider = Provider<ReleaseRepository>(
  (ref) => throw StateError('A release repository must be injected.'),
);
final externalLinkLauncherProvider = Provider<Future<bool> Function(Uri)>(
  (ref) => throw StateError('A settings link launcher must be injected.'),
);
final releaseCheckTimeoutProvider = Provider<Duration>(
  (_) => const Duration(seconds: 30),
);
final releaseCheckProvider =
    NotifierProvider.autoDispose<ReleaseCheckController, ReleaseCheckState>(
      ReleaseCheckController.new,
    );

enum ReleaseCheckError { canceled, failed }

class ReleaseCheckState {
  const ReleaseCheckState({
    this.busy = false,
    this.checked = false,
    this.release,
    this.error,
  });
  final bool busy, checked;
  final AppRelease? release;
  final ReleaseCheckError? error;
}

class ReleaseCheckController extends Notifier<ReleaseCheckState> {
  CancellationSignal? _cancel;
  Object _session = Object();
  Object get session => _session;
  @override
  ReleaseCheckState build() {
    _cancel?.cancel();
    _cancel = null;
    _session = Object();
    ref.watch(releaseRepositoryProvider);
    ref.onDispose(() {
      _cancel?.cancel();
      _cancel = null;
      _session = Object();
    });
    return const ReleaseCheckState();
  }

  void cancel() {
    if (!ref.mounted) return;
    _cancel?.cancel();
    _cancel = null;
    _session = Object();
    state = const ReleaseCheckState(error: ReleaseCheckError.canceled);
  }

  Future<AppRelease?> check() async {
    if (!ref.mounted || state.busy) return null;
    final repository = ref.read(releaseRepositoryProvider);
    final session = _session;
    bool current(CancellationSignal signal) =>
        ref.mounted &&
        identical(repository, ref.read(releaseRepositoryProvider)) &&
        identical(session, _session) &&
        identical(signal, _cancel) &&
        !signal.isCancelled;
    final cancel = _cancel = CancellationSignal();
    final canceled = Completer<AppRelease?>();
    final detach = cancel.onCancel(() => canceled.complete(null));
    state = const ReleaseCheckState(busy: true);
    try {
      final release = await Future.any([
        repository.latest(cancel),
        canceled.future,
      ]).timeout(ref.read(releaseCheckTimeoutProvider));
      if (current(cancel)) {
        state = ReleaseCheckState(checked: true, release: release);
        return release;
      }
    } catch (_) {
      if (current(cancel)) {
        state = const ReleaseCheckState(error: ReleaseCheckError.failed);
        cancel.cancel();
      }
    } finally {
      detach();
      if (identical(cancel, _cancel)) _cancel = null;
    }
    return null;
  }
}

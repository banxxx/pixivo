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
  @override
  ReleaseCheckState build() {
    ref.onDispose(() => _cancel?.cancel());
    return const ReleaseCheckState();
  }

  void cancel() {
    _cancel?.cancel();
    _cancel = null;
    state = const ReleaseCheckState(error: ReleaseCheckError.canceled);
  }

  Future<void> check() async {
    if (state.busy) return;
    final cancel = _cancel = CancellationSignal();
    state = const ReleaseCheckState(busy: true);
    try {
      final release = await ref.read(releaseRepositoryProvider).latest(cancel);
      if (ref.mounted && identical(cancel, _cancel) && !cancel.isCancelled) {
        state = ReleaseCheckState(checked: true, release: release);
      }
    } catch (_) {
      if (ref.mounted && identical(cancel, _cancel) && !cancel.isCancelled) {
        state = const ReleaseCheckState(error: ReleaseCheckError.failed);
      }
    }
  }
}

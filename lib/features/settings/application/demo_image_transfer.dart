import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/demo_interactions.dart';
import '../../../core/errors/app_failure.dart';
import '../../../core/images/image_source.dart';
import 'image_source_controller.dart';

enum DemoDownloadPhase { idle, downloading, failed, complete }

final demoImageTransferProvider =
    NotifierProvider.autoDispose<DemoImageTransfer, DemoDownloadPhase>(
      DemoImageTransfer.new,
    );

/// Only calculates a sample result. Never creates a file or queues a task.
class DemoImageTransfer extends Notifier<DemoDownloadPhase> {
  Timer? _pending;
  @override
  DemoDownloadPhase build() {
    ref.watch(demoInteractionsProvider);
    ref.watch(imageSourceScopeProvider);
    ref.watch(
      imageSourceControllerProvider.select(
        (s) => (s.registry, s.selection, s.busy),
      ),
    );
    ref.onDispose(() => _pending?.cancel());
    return DemoDownloadPhase.idle;
  }

  void simulateFailure() {
    final routing = ref.read(imageSourceControllerProvider);
    if (!ref.read(demoInteractionsProvider) || !routing.ready || routing.busy) {
      return;
    }
    final plan = ImageRoutePlan(routing.registry, routing.selection);
    final candidates = plan.candidates(
      RegisteredImageUri(Uri.https('i.pximg.net', '/demo/preview.png'), const {
        'i.pximg.net',
      }),
    );
    if (candidates.isEmpty) return;
    ref
        .read(imageSourceControllerProvider.notifier)
        .report(
          plan,
          ref.read(imageSourceScopeProvider),
          ImageRouteResult(
            attempted: candidates.take(2).map((s) => s.id),
            failures: {candidates.first.id: AppFailureKind.timeout},
            actualId: candidates.elementAtOrNull(1)?.id,
            failed: candidates.length == 1,
          ),
        );
  }

  void download() {
    if (!ref.read(demoInteractionsProvider) ||
        state == DemoDownloadPhase.downloading) {
      return;
    }
    final retry = state == DemoDownloadPhase.failed;
    state = DemoDownloadPhase.downloading;
    _pending = Timer(const Duration(milliseconds: 850), () {
      if (ref.mounted) {
        state = retry ? DemoDownloadPhase.complete : DemoDownloadPhase.failed;
      }
    });
  }

  void cancel() {
    _pending?.cancel();
    state = DemoDownloadPhase.idle;
  }
}

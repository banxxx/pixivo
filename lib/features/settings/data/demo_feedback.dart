import 'package:flutter/services.dart';

import '../../../core/network/cancellation_signal.dart';
import '../domain/feedback.dart';

/// In-memory receipt only. Never serialize or retain the draft or attachments.
final class DemoFeedbackRepository implements FeedbackRepository {
  final _rejected = Expando<bool>();

  @override
  Future<FeedbackReceipt> submit(
    FeedbackSubmission submission,
    CancellationSignal cancellation,
  ) async {
    cancellation.throwIfCancelled();
    await Future<void>.delayed(const Duration(milliseconds: 650));
    cancellation.throwIfCancelled();
    final draft = submission.draft;
    if (draft.category == FeedbackCategory.problem &&
        _rejected[draft] != true) {
      _rejected[draft] = true;
      throw const FeedbackException(FeedbackFailure.rejected);
    }
    return const FeedbackReceipt('demo-local');
  }
}

final class DemoFeedbackEnvironment implements FeedbackEnvironmentReader {
  @override
  Future<FeedbackEnvironment> read() async =>
      const FeedbackEnvironment(appVersion: 'demo', systemVersion: 'sample');
}

/// The caller selects a key in this closed catalog, never a device file path.
final class DemoFeedbackPicker implements FeedbackAttachmentPicker {
  const DemoFeedbackPicker._(this.asset);
  final String asset;
  static final catalog = Map<String, FeedbackAttachmentPicker>.unmodifiable({
    for (final asset in [
      'assets/demo/night.webp',
      'assets/demo/window.webp',
      'assets/demo/lace.webp',
    ])
      asset: DemoFeedbackPicker._(asset),
  });

  @override
  Future<List<FeedbackAttachment>> pick(
    int remaining,
    CancellationSignal cancellation,
  ) async {
    cancellation.throwIfCancelled();
    if (remaining < 1) return const [];
    final data = await rootBundle.load(asset);
    cancellation.throwIfCancelled();
    return [
      FeedbackAttachment(
        id: asset,
        mimeType: 'image/webp',
        bytes: data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes),
      ),
    ];
  }
}

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/demo_interactions.dart';
import '../../../core/network/cancellation_signal.dart';
import '../domain/feedback.dart';

/// No receiver or native attachment workflow is configured until its contract
/// and privacy process are supplied. An unavailable service never reports success.
final feedbackRepositoryProvider = Provider<FeedbackRepository?>((ref) => null);
final feedbackAttachmentPickerProvider = Provider<FeedbackAttachmentPicker?>(
  (ref) => null,
);
final feedbackSamplePickersProvider =
    Provider<Map<String, FeedbackAttachmentPicker>>((ref) => const {});
final feedbackEnvironmentReaderProvider = Provider<FeedbackEnvironmentReader?>(
  (ref) => null,
);
final feedbackTimeoutProvider = Provider<Duration>(
  (ref) => const Duration(seconds: 20),
);
final feedbackControllerProvider =
    NotifierProvider.autoDispose<FeedbackController, FeedbackState>(
      FeedbackController.new,
    );

final class FeedbackState {
  FeedbackState({
    FeedbackDraft? draft,
    this.submitting = false,
    this.picking = false,
    this.failure,
    this.receipt,
  }) : draft = draft ?? FeedbackDraft();
  final FeedbackDraft draft;
  final bool submitting, picking;
  final FeedbackFailure? failure;
  final FeedbackReceipt? receipt;
  bool get busy => submitting || picking;
  bool get uncertain => failure == FeedbackFailure.unknown;
  bool get editable => !busy && !uncertain && receipt == null;
  bool get canSubmit => editable && draft.valid;
}

class FeedbackController extends Notifier<FeedbackState> {
  CancellationSignal? _operation;
  bool _sent = false;
  Object _session = Object();
  Object get session => _session;
  @override
  FeedbackState build() {
    _operation?.cancel();
    _operation = null;
    _sent = false;
    _session = Object();
    ref.watch(demoInteractionsProvider);
    ref.listen(feedbackSamplePickersProvider, (_, _) => _dependenciesChanged());
    ref.listen(feedbackRepositoryProvider, (_, _) => _dependenciesChanged());
    ref.listen(
      feedbackAttachmentPickerProvider,
      (_, _) => _dependenciesChanged(),
    );
    ref.listen(
      feedbackEnvironmentReaderProvider,
      (_, _) => _dependenciesChanged(),
    );
    ref.onDispose(() {
      _operation?.cancel();
      _operation = null;
      _session = Object();
    });
    return FeedbackState();
  }

  void _dependenciesChanged() {
    final previous = state;
    _operation?.cancel();
    _operation = null;
    _session = Object();
    state = FeedbackState(
      draft: previous.draft,
      receipt: previous.receipt,
      failure: previous.busy
          ? (_sent ? FeedbackFailure.unknown : FeedbackFailure.canceled)
          : previous.failure,
    );
    _sent = false;
  }

  void update(FeedbackDraft draft) {
    if (ref.mounted && state.editable) state = FeedbackState(draft: draft);
  }

  bool _current(CancellationSignal token) =>
      ref.mounted && identical(_operation, token) && !token.isCancelled;

  void cancel() {
    if (!ref.mounted || !state.busy) return;
    _operation?.cancel();
    _operation = null;
    state = FeedbackState(
      draft: state.draft,
      failure: _sent ? FeedbackFailure.unknown : FeedbackFailure.canceled,
    );
  }

  void discard() {
    if (!ref.mounted) return;
    _operation?.cancel();
    _operation = null;
    _sent = false;
    _session = Object();
    state = FeedbackState();
  }

  void removeAttachment(String id) {
    if (!ref.mounted) return;
    update(
      state.draft.copyWith(
        attachments: state.draft.attachments.where((a) => a.id != id),
      ),
    );
  }

  Future<void> pickAttachments({String? sample}) async {
    if (!ref.mounted ||
        !state.editable ||
        state.draft.attachments.length >= 3) {
      return;
    }
    final draft = state.draft;
    final picker = ref.read(demoInteractionsProvider)
        ? ref.read(feedbackSamplePickersProvider)[sample]
        : sample == null
        ? ref.read(feedbackAttachmentPickerProvider)
        : null;
    if (picker == null) {
      state = FeedbackState(
        draft: draft,
        failure: FeedbackFailure.attachmentUnavailable,
      );
      return;
    }
    final token = _operation = CancellationSignal();
    _sent = false;
    state = FeedbackState(draft: draft, picking: true);
    try {
      final selected = await picker
          .pick(3 - draft.attachments.length, token)
          .timeout(ref.read(feedbackTimeoutProvider));
      if (!_current(token)) return;
      final merged = draft.copyWith(
        attachments: [...draft.attachments, ...selected],
      );
      if (merged.attachments.length > 3 ||
          merged.attachments.any((a) => !a.isValid) ||
          merged.attachments.map((a) => a.id).toSet().length !=
              merged.attachments.length) {
        throw const FeedbackException(FeedbackFailure.attachmentInvalid);
      }
      state = FeedbackState(draft: merged);
    } catch (error) {
      if (_current(token)) {
        state = FeedbackState(
          draft: draft,
          failure: error is FeedbackException
              ? error.failure
              : FeedbackFailure.attachmentUnavailable,
        );
      }
    } finally {
      token.cancel();
      if (identical(_operation, token)) _operation = null;
    }
  }

  Future<void> submit() async {
    if (!ref.mounted || !state.editable) return;
    final draft = state.draft;
    if (!draft.valid) {
      state = FeedbackState(draft: draft, failure: FeedbackFailure.invalid);
      return;
    }
    final repository = ref.read(feedbackRepositoryProvider);
    if (repository == null) {
      state = FeedbackState(draft: draft, failure: FeedbackFailure.unavailable);
      return;
    }
    final timeout = ref.read(feedbackTimeoutProvider);
    final token = _operation = CancellationSignal();
    _sent = false;
    state = FeedbackState(draft: draft, submitting: true);
    try {
      FeedbackEnvironment? environment;
      if (draft.includeEnvironment) {
        final reader = ref.read(feedbackEnvironmentReaderProvider);
        if (reader == null) {
          throw const FeedbackException(FeedbackFailure.environmentUnavailable);
        }
        try {
          environment = await reader.read().timeout(timeout);
        } catch (_) {
          throw const FeedbackException(FeedbackFailure.environmentUnavailable);
        }
        if (!_current(token)) return;
      }
      _sent = !ref.read(demoInteractionsProvider);
      final receipt = await repository
          .submit(
            FeedbackSubmission(draft: draft, environment: environment),
            token,
          )
          .timeout(timeout);
      if (!_current(token)) return;
      if (receipt.id.trim().isEmpty) {
        throw const FeedbackException(FeedbackFailure.unknown);
      }
      state = FeedbackState(draft: draft, receipt: receipt);
    } catch (error) {
      if (_current(token)) {
        state = FeedbackState(
          draft: draft,
          failure: error is FeedbackException
              ? error.failure
              : FeedbackFailure.unknown,
        );
      }
    } finally {
      token.cancel();
      if (identical(_operation, token)) _operation = null;
    }
  }
}

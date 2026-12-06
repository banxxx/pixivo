import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:pixivo/features/settings/domain/feedback.dart';

import '../../support/feedback_fakes.dart';

void main() {
  FeedbackFixture fixture({
    bool configured = true,
    Duration timeout = const Duration(seconds: 20),
  }) {
    final f = FeedbackFixture(configured: configured, timeout: timeout);
    addTearDown(f.dispose);
    return f;
  }

  test('blank, long and overlong contact drafts never submit', () async {
    final f = fixture();
    for (final draft in [
      FeedbackDraft(),
      FeedbackDraft(description: '  \n'),
      FeedbackDraft(description: 'a' * 1001),
      FeedbackDraft(description: 'ok', contact: 'a' * 255),
    ]) {
      f.controller.update(draft);
      await f.controller.submit();
      expect(f.state.failure, FeedbackFailure.invalid);
    }
    expect(f.repository.calls, 0);
    f.controller.update(FeedbackDraft(description: '😀' * 1000));
    await f.controller.submit();
    expect(f.state.receipt, isNotNull);
  });
  test(
    'environment opt in defaults off and is only read on explicit submit',
    () async {
      final f = fixture();
      f.fill();
      expect(f.state.draft.includeEnvironment, false);
      await f.controller.submit();
      expect(f.environment.calls, 0);
      expect(f.repository.last!.environment, isNull);
      f.controller.discard();
      f.controller.update(
        FeedbackDraft(description: 'ok', includeEnvironment: true),
      );
      expect(f.environment.calls, 0);
      await f.controller.submit();
      expect(f.environment.calls, 1);
      expect(f.repository.last!.environment!.systemVersion, 'Synthetic OS');
    },
  );
  test(
    'unconfigured service preserves draft and does not read environment',
    () async {
      final f = fixture(configured: false);
      f.controller.update(
        FeedbackDraft(description: 'ok', includeEnvironment: true),
      );
      await f.controller.submit();
      expect(f.state.failure, FeedbackFailure.unavailable);
      expect(f.state.draft.description, 'ok');
      expect(f.environment.calls, 0);
      expect(f.state.receipt, isNull);
    },
  );
  test(
    'service confirmation is required; duplicate submits and edits are blocked',
    () async {
      final f = fixture();
      f.fill();
      f.repository.pending = Completer();
      final request = f.controller.submit();
      await f.controller.submit();
      f.controller.update(FeedbackDraft(description: 'changed'));
      await f.controller.pickAttachments();
      expect(f.state.submitting, true);
      expect(f.state.receipt, isNull);
      expect(f.state.draft.description, syntheticFeedback);
      expect(f.repository.calls, 1);
      expect(f.picker.calls, 0);
      f.repository.pending!.complete(const FeedbackReceipt('accepted'));
      await request;
      expect(f.state.receipt!.id, 'accepted');
      await f.controller.submit();
      expect(f.repository.calls, 1);
    },
  );
  test(
    'definite rejection retains all input and permits explicit retry',
    () async {
      final f = fixture();
      final a = syntheticAttachment();
      f.controller.update(
        FeedbackDraft(
          category: FeedbackCategory.suggestion,
          description: 'ok',
          contact: 'test@example.invalid',
          attachments: [a],
        ),
      );
      f.repository.failure = FeedbackFailure.rejected;
      await f.controller.submit();
      expect(f.state.canSubmit, true);
      expect(f.state.draft.attachments.single, a);
      expect(f.state.draft.contact, 'test@example.invalid');
      expect(f.state.draft.category, FeedbackCategory.suggestion);
      f.repository.failure = null;
      await f.controller.submit();
      expect(f.repository.calls, 2);
      expect(f.state.receipt, isNotNull);
    },
  );
  test(
    'missing receipt is uncertain and cannot trigger a second write',
    () async {
      final f = fixture();
      f.fill();
      f.repository.receipt = ' ';
      await f.controller.submit();
      expect(f.state.failure, FeedbackFailure.unknown);
      await f.controller.submit();
      expect(f.repository.calls, 1);
      f.controller.update(FeedbackDraft(description: 'next'));
      expect(f.state.draft.description, syntheticFeedback);
    },
  );
  test('write timeout cancels transport and ignores late success', () async {
    final f = fixture(timeout: const Duration(milliseconds: 5));
    f.fill();
    f.repository.pending = Completer();
    await f.controller.submit();
    expect(f.state.failure, FeedbackFailure.unknown);
    expect(f.repository.cancellation!.isCancelled, true);
    await f.controller.submit();
    expect(f.repository.calls, 1);
    f.repository.pending!.complete(const FeedbackReceipt('late'));
    await Future<void>.delayed(Duration.zero);
    expect(f.state.receipt, isNull);
  });
  test(
    'canceled dispatched writes remain uncertain and ignore late receipts',
    () async {
      final f = fixture();
      f.fill();
      f.repository.pending = Completer();
      final request = f.controller.submit();
      f.controller.cancel();
      expect(f.state.failure, FeedbackFailure.unknown);
      expect(f.repository.cancellation!.isCancelled, true);
      f.repository.pending!.complete(const FeedbackReceipt('late'));
      await request;
      expect(f.state.receipt, isNull);
      expect(f.state.canSubmit, false);
    },
  );
  test('cancel before dispatch prevents write and permits retry', () async {
    final f = fixture();
    f.controller.update(
      FeedbackDraft(description: 'ok', includeEnvironment: true),
    );
    f.environment.pending = Completer();
    final request = f.controller.submit();
    f.controller.cancel();
    f.environment.pending!.complete(
      const FeedbackEnvironment(appVersion: '1', systemVersion: 'synthetic'),
    );
    await request;
    expect(f.repository.calls, 0);
    expect(f.state.failure, FeedbackFailure.canceled);
    expect(f.state.canSubmit, true);
  });
  test('environment failure preserves opt in and blocks dispatch', () async {
    final f = fixture();
    f.environment.fail = true;
    f.controller.update(
      FeedbackDraft(description: 'ok', includeEnvironment: true),
    );
    await f.controller.submit();
    expect(f.repository.calls, 0);
    expect(f.state.failure, FeedbackFailure.environmentUnavailable);
    expect(f.state.draft.includeEnvironment, true);
  });
  test(
    'picker limit and duplicate or oversized selections are atomic',
    () async {
      final f = fixture();
      f.picker.selected = [syntheticAttachment('1'), syntheticAttachment('2')];
      await f.controller.pickAttachments();
      expect(f.picker.remaining, 3);
      f.picker.selected = [syntheticAttachment('3'), syntheticAttachment('4')];
      await f.controller.pickAttachments();
      expect(f.picker.remaining, 1);
      expect(f.state.draft.attachments.length, 2);
      expect(f.state.failure, FeedbackFailure.attachmentInvalid);
      f.picker.selected = [syntheticAttachment('1')];
      await f.controller.pickAttachments();
      expect(f.state.draft.attachments.length, 2);
      f.picker.selected = [
        FeedbackAttachment(
          id: 'big',
          mimeType: 'image/png',
          bytes: List.filled(5 * 1024 * 1024 + 1, 0),
        ),
      ];
      await f.controller.pickAttachments();
      expect(f.state.draft.attachments.length, 2);
      f.picker.selected = [syntheticAttachment('3')];
      await f.controller.pickAttachments();
      final calls = f.picker.calls;
      await f.controller.pickAttachments();
      expect(f.picker.calls, calls);
      f.controller.removeAttachment('2');
      expect(f.state.draft.attachments.map((a) => a.id), ['1', '3']);
    },
  );
  test(
    'picker cancellation and empty selection do not remove prior images',
    () async {
      final f = fixture();
      f.controller.update(FeedbackDraft(attachments: [syntheticAttachment()]));
      await f.controller.pickAttachments();
      expect(f.state.draft.attachments.length, 1);
      f.picker.pending = Completer();
      final request = f.controller.pickAttachments();
      f.controller.cancel();
      f.picker.pending!.complete([syntheticAttachment('late')]);
      await request;
      expect(f.state.draft.attachments.length, 1);
      expect(f.picker.cancellation!.isCancelled, true);
    },
  );
  test(
    'unconfigured picker is explicit and image bytes are immutable',
    () async {
      final f = fixture(configured: false);
      await f.controller.pickAttachments();
      expect(f.state.failure, FeedbackFailure.attachmentUnavailable);
      final bytes = [1, 2, 3],
          a = FeedbackAttachment(id: 'x', mimeType: 'image/png', bytes: bytes);
      bytes[0] = 9;
      expect(a.bytes.first, 1);
      expect(() => a.bytes[0] = 9, throwsUnsupportedError);
      expect(
        FeedbackAttachment(id: 'x', mimeType: 'text/html', bytes: [1]).isValid,
        false,
      );
    },
  );
  test(
    'discard cancels pending work and old operation cannot overwrite new draft',
    () async {
      final f = fixture();
      f.fill();
      f.repository.pending = Completer();
      final request = f.controller.submit();
      f.controller.discard();
      f.controller.update(FeedbackDraft(description: 'new synthetic draft'));
      f.repository.pending!.complete(const FeedbackReceipt('late'));
      await request;
      expect(f.state.draft.description, 'new synthetic draft');
      expect(f.state.receipt, isNull);
    },
  );
  test('dispose cancels pending work without a late state update', () async {
    final f = FeedbackFixture();
    f.fill();
    f.repository.pending = Completer();
    final request = f.controller.submit();
    f.dispose();
    expect(f.repository.cancellation!.isCancelled, true);
    f.repository.pending!.complete(const FeedbackReceipt('late'));
    await request;
  });
}

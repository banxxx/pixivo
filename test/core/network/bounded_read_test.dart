import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:pixivo/core/errors/app_failure.dart';
import 'package:pixivo/core/network/bounded_read.dart';
import 'package:pixivo/core/network/cancellation_signal.dart';

void main() {
  testWidgets('bounded read returns value without retry', (t) async {
    var calls = 0;
    final result = await boundedRead((_) async => ++calls);
    expect(result, 1);
    expect(calls, 1);
  });
  testWidgets('bounded read retains typed failure', (t) async {
    const error = AppFailure(AppFailureKind.permissionDenied);
    await expectLater(
      boundedRead<int>((_) => Future.error(error)),
      throwsA(same(error)),
    );
  });
  testWidgets('bounded read times out and ignores late success', (t) async {
    final gate = Completer<int>();
    CancellationSignal? signal;
    final request = boundedRead((s) {
      signal = s;
      return gate.future;
    });
    final outcome = expectLater(
      request,
      throwsA(
        isA<AppFailure>().having((e) => e.kind, 'kind', AppFailureKind.timeout),
      ),
    );
    await t.pump(const Duration(seconds: 20));
    await outcome;
    expect(signal!.isCancelled, isTrue);
    gate.complete(12);
    await t.pump();
  });
  testWidgets('bounded read consumes late source error after timeout', (
    t,
  ) async {
    final gate = Completer<int>();
    final outcome = expectLater(
      boundedRead((_) => gate.future),
      throwsA(isA<AppFailure>()),
    );
    await t.pump(const Duration(seconds: 20));
    await outcome;
    gate.completeError(StateError('synthetic late failure'));
    await t.pump();
  });
  testWidgets(
    'bounded read cancellation ends timer and ignores uncooperative source',
    (t) async {
      final cancellation = CancellationSignal(), gate = Completer<int>();
      CancellationSignal? inner;
      final outcome = expectLater(
        boundedRead((s) {
          inner = s;
          return gate.future;
        }, cancellation: cancellation),
        throwsA(isA<RequestCancelled>()),
      );
      cancellation.cancel();
      await t.pump();
      await outcome;
      expect(inner!.isCancelled, isTrue);
      gate.complete(1);
      await t.pump();
    },
  );
  testWidgets('already cancelled read never starts repository', (t) async {
    var calls = 0;
    final cancellation = CancellationSignal()..cancel();
    await expectLater(
      boundedRead((_) async => ++calls, cancellation: cancellation),
      throwsA(isA<RequestCancelled>()),
    );
    expect(calls, 0);
  });
}

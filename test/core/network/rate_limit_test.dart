import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:pixivo/core/errors/app_failure.dart';
import 'package:pixivo/core/network/api_retry_policy.dart';
import 'package:pixivo/core/network/rate_limit.dart';

void main() {
  final origin = DateTime.utc(2026, 12, 9);
  const limited = AppFailure(
    AppFailureKind.rateLimited,
    retryAfter: Duration(seconds: 42),
  );
  test(
    'deadline is anchored once and repeated forwarding does not extend it',
    () {
      var now = origin;
      final gate = RateLimitGate(now: () => now);
      final failure = gate.record(limited);
      now = now.add(const Duration(seconds: 12));
      expect(
        gate.record(failure).retryNotBefore,
        origin.add(const Duration(seconds: 42)),
      );
      expect(() => gate.check(), throwsA(same(gate.failure)));
    },
  );
  test('a later response cannot shorten a known active server wait', () {
    final gate = RateLimitGate(now: () => origin);
    final initial = gate.record(limited);
    expect(
      gate.record(const AppFailure(AppFailureKind.rateLimited)),
      same(initial),
    );
    expect(
      gate.record(
        const AppFailure(
          AppFailureKind.rateLimited,
          retryAfter: Duration(seconds: 2),
        ),
      ),
      same(initial),
    );
  });
  test(
    'unknown wait allows a manual probe but never an automatic probe',
    () async {
      final gate = RateLimitGate(now: () => origin);
      gate.record(const AppFailure(AppFailureKind.rateLimited));
      var requests = 0;
      Future<int> request() async => ++requests;
      await expectLater(
        gate.run(request, automatic: true, isCurrent: () => true),
        throwsA(isA<AppFailure>()),
      );
      expect(
        await gate.run(request, automatic: false, isCurrent: () => true),
        1,
      );
      expect(gate.failure, isNull);
    },
  );
  test(
    'deadline only unlocks one manual probe with no scheduled request',
    () async {
      var now = origin;
      final gate = RateLimitGate(now: () => now)..record(limited);
      var requests = 0;
      final pending = Completer<int>();
      Future<int> request() {
        requests++;
        return pending.future;
      }

      now = origin.add(const Duration(seconds: 42));
      await expectLater(
        gate.run(request, automatic: true, isCurrent: () => true),
        throwsA(isA<AppFailure>()),
      );
      expect(requests, 0);
      final attempt = gate.run(
        request,
        automatic: false,
        isCurrent: () => true,
      );
      await expectLater(
        gate.run(request, automatic: false, isCurrent: () => true),
        throwsA(isA<AppFailure>()),
      );
      expect(requests, 1);
      pending.complete(1);
      expect(await attempt, 1);
    },
  );
  test('an older successful request does not clear a newer 429', () async {
    final gate = RateLimitGate(now: () => origin);
    final pending = Completer<void>();
    final first = gate.run(
      () => pending.future,
      automatic: true,
      isCurrent: () => true,
    );
    final failure = gate.record(limited);
    pending.complete();
    await first;
    expect(gate.failure, same(failure));
  });
  test(
    'a stale failure never installs a limit into replacement state',
    () async {
      final gate = RateLimitGate(now: () => origin);
      await expectLater(
        gate.run(
          () => Future<void>.error(limited),
          automatic: false,
          isCurrent: () => false,
        ),
        throwsA(same(limited)),
      );
      expect(gate.failure, isNull);
    },
  );
  test('oversized server waits saturate without overflow or early retry', () {
    final gate = RateLimitGate(now: () => origin);
    final failure = gate.record(
      const AppFailure(
        AppFailureKind.rateLimited,
        retryAfter: unboundedRetryAfter,
      ),
    );
    expect(failure.retryNotBefore!.isAfter(origin), isTrue);
    expect(gate.isWaiting, isTrue);
    expect(() => gate.check(), throwsA(isA<AppFailure>()));
  });
  test('429 never enters automatic retry policy including zero wait', () {
    final policy = ApiRetryPolicy();
    for (final delay in [
      null,
      Duration.zero,
      const Duration(seconds: 42),
      unboundedRetryAfter,
    ]) {
      expect(
        policy.delayFor(
          AppFailure(AppFailureKind.rateLimited, retryAfter: delay),
          0,
        ),
        isNull,
      );
    }
    expect(
      policy.delayFor(const AppFailure(AppFailureKind.network), 0),
      isNotNull,
    );
  });
}

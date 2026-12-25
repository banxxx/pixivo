import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/app/theme/app_theme.dart';
import 'package:pixivo/core/errors/app_failure.dart';
import 'package:pixivo/core/network/cancellation_signal.dart';
import 'package:pixivo/core/network/pixiv_hosts.dart';
import 'package:pixivo/features/auth/application/auth_providers.dart';
import 'package:pixivo/features/auth/application/auth_state.dart';
import 'package:pixivo/features/auth/presentation/login_page.dart';
import 'package:pixivo/features/settings/application/service_probe_providers.dart';
import 'package:pixivo/features/settings/domain/service_probe.dart';
import 'package:pixivo/features/settings/presentation/network_settings_page.dart';
import 'package:pixivo/l10n/app_strings.dart';

import '../../support/image_loading.dart';

void main() {
  final entry = find.byKey(const ValueKey('welcome-network-diagnostics'));
  final retry = find.widgetWithText(TextButton, '重新检查');

  Future<void> mount(
    WidgetTester tester,
    _Probe? probe, {
    bool settings = false,
    bool busy = false,
    bool large = false,
    VoidCallback? onRetry,
  }) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = large
        ? const Size(320, 568)
        : const Size(390, 844);
    tester.platformDispatcher.textScaleFactorTestValue = large ? 2 : 1;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authStateProvider.overrideWith(() => _Auth(busy)),
          if (probe != null) serviceProbeProvider.overrideWithValue(probe),
        ],
        child: MaterialApp(
          theme: AppTheme.light,
          locale: const Locale('zh', 'CN'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: const [
            AppLocalizations.delegate,
            ...GlobalMaterialLocalizations.delegates,
          ],
          home: settings
              ? const NetworkSettingsPage()
              : LoginPage(onRetry: onRetry),
        ),
      ),
    );
    if (busy) {
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
    } else {
      await settleImageWidgets(tester);
    }
  }

  Future<void> open(WidgetTester tester, Finder button) async {
    await tester.ensureVisible(button);
    await tester.pumpAndSettle();
    await tester.tap(button);
    await tester.pumpAndSettle();
  }

  testWidgets(
    'login checks are opt-in, update independently and cancel on close',
    (tester) async {
      final probe = _Probe(PixivConnectionMode.emulatorProxy);
      await mount(tester, probe);
      expect(probe.calls, isEmpty);
      await open(tester, entry);
      expect(find.textContaining('已启用模拟器电脑代理'), findsOneWidget);
      expect(probe.calls, PixivService.values);
      expect(find.text('检测中'), findsNWidgets(3));
      expect(tester.widget<TextButton>(retry).onPressed, isNull);
      probe.pending[PixivService.oauth]!.complete(
        const ServiceProbeResult(
          ServiceProbeStatus.responded,
          httpStatus: 405,
          elapsed: Duration(milliseconds: 23),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.textContaining('HTTP 405'), findsOneWidget);
      expect(find.text('检测中'), findsNWidgets(2));
      expect(tester.widget<TextButton>(retry).onPressed, isNull);
      probe.pending[PixivService.api]!.complete(
        const ServiceProbeResult(ServiceProbeStatus.timeout),
      );
      probe.pending[PixivService.images]!.complete(
        const ServiceProbeResult(
          ServiceProbeStatus.serverUnavailable,
          httpStatus: 503,
        ),
      );
      await tester.pumpAndSettle();
      expect(find.textContaining('检查超时'), findsOneWidget);
      expect(find.textContaining('HTTP 503'), findsOneWidget);
      await tester.tap(retry);
      await tester.pumpAndSettle();
      expect(probe.calls.skip(3), unorderedEquals(PixivService.values));
      expect(find.text('检测中'), findsNWidgets(3));
      expect(find.textContaining('HTTP 405'), findsNothing);
      await tester.tap(find.text('关闭'));
      await tester.pumpAndSettle();
      await tester.pump();
      expect(probe.signals.skip(3).every((s) => s.isCancelled), isTrue);
      probe.finish();
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'network settings share the dialog at narrow width with large text',
    (tester) async {
      final probe = _Probe(PixivConnectionMode.standard);
      await mount(tester, probe, settings: true, large: true);
      expect(probe.calls, isEmpty);
      await open(tester, find.text('检查连接'));
      expect(find.textContaining('应用默认设置'), findsOneWidget);
      probe.finish();
      await tester.pumpAndSettle();
      await open(
        tester,
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.text('关闭'),
        ),
      );
      expect(find.byType(AlertDialog), findsNothing);
      expect(probe.calls, PixivService.values);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'a failed login reveals the retry action and keeps diagnostics usable at 200% text',
    (tester) async {
      tester.view.padding = const FakeViewPadding(top: 24, bottom: 24);
      tester.view.viewPadding = const FakeViewPadding(top: 24, bottom: 24);
      final probe = _Probe(PixivConnectionMode.standard);
      var retries = 0;
      await mount(tester, probe, large: true, onRetry: () => retries++);
      final primary = find.byKey(const ValueKey('welcome-sign-in'));
      // Start with the login action near the lower edge of the viewport.
      await Scrollable.ensureVisible(tester.element(primary), alignment: 0.9);
      await tester.pumpAndSettle();
      await tester.tap(primary);
      await tester.pumpAndSettle();
      final message = find.textContaining('认证服务超时');
      expect(find.text('重试'), findsOneWidget);
      expect(tester.getRect(message).top, greaterThanOrEqualTo(24));
      expect(
        tester.getRect(message).bottom,
        lessThan(tester.getRect(primary).top),
      );
      expect(tester.getRect(primary).bottom, lessThanOrEqualTo(568 - 24));
      await tester.tap(primary);
      expect(retries, 1);
      expect(probe.calls, isEmpty);
      await open(tester, entry);
      expect(probe.calls, PixivService.values);
      probe.finish();
      await tester.pumpAndSettle();
      await open(
        tester,
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.text('关闭'),
        ),
      );
      expect(find.byType(AlertDialog), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('invalid proxy prevents authorization and never probes', (
    tester,
  ) async {
    final probe = _Probe(PixivConnectionMode.invalidProxy);
    await mount(tester, probe);
    final signIn = find.byKey(const ValueKey('welcome-sign-in'));
    expect(tester.widget<FilledButton>(signIn).onPressed, isNull);
    expect(find.textContaining('代理端口无效'), findsOneWidget);
    await open(tester, entry);
    expect(find.byType(AlertDialog), findsOneWidget);
    expect(retry, findsNothing);
    expect(probe.calls, isEmpty);
  });

  testWidgets('no probe is exposed in an offline composition', (tester) async {
    await mount(tester, null);
    expect(entry, findsNothing);
  });

  testWidgets('authorization disables diagnostics', (tester) async {
    final probe = _Probe(PixivConnectionMode.standard);
    await mount(tester, probe, busy: true);
    expect(tester.widget<TextButton>(entry).onPressed, isNull);
    expect(probe.calls, isEmpty);
  });
}

final class _Auth extends AuthController {
  _Auth(this.busy);
  final bool busy;

  @override
  AuthState build() => AuthState(
    phase: busy ? AuthPhase.authorizing : AuthPhase.signedOut,
    authorizationAvailable: true,
  );

  @override
  Future<void> signIn() async {
    state = const AuthState(
      phase: AuthPhase.signedOut,
      authorizationAvailable: true,
      issue: AuthIssue.authorize,
      failure: AppFailure.timeout(TimeoutStage.connect),
    );
  }
}

final class _Probe implements ServiceProbe {
  _Probe(this.mode);
  @override
  final PixivConnectionMode mode;
  final calls = <PixivService>[];
  final signals = <CancellationSignal>[];
  final pending = <PixivService, Completer<ServiceProbeResult>>{};

  @override
  Future<ServiceProbeResult> check(
    PixivService service,
    CancellationSignal cancellation,
  ) {
    calls.add(service);
    signals.add(cancellation);
    return (pending[service] = Completer<ServiceProbeResult>()).future;
  }

  void finish() {
    for (final gate in pending.values) {
      gate.complete(
        const ServiceProbeResult(ServiceProbeStatus.networkFailure),
      );
    }
  }
}

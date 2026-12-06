import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/features/settings/application/app_preferences_provider.dart';
import 'package:pixivo/features/settings/application/background_privacy_provider.dart';
import 'package:pixivo/features/settings/data/platform_background_privacy.dart';
import 'package:pixivo/features/settings/domain/app_preferences.dart';
import 'package:pixivo/features/settings/domain/background_privacy.dart';
import 'package:pixivo/features/settings/presentation/background_privacy_cover.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test(
    'native adapter sends only the enable flag and surfaces failures',
    () async {
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      addTearDown(() => debugDefaultTargetPlatformOverride = null);
      final calls = <MethodCall>[];
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(PlatformBackgroundPrivacy.channel, (
        call,
      ) async {
        calls.add(call);
        return null;
      });
      addTearDown(
        () => messenger.setMockMethodCallHandler(
          PlatformBackgroundPrivacy.channel,
          null,
        ),
      );
      await PlatformBackgroundPrivacy().setEnabled(false);
      expect(calls.single.method, 'setEnabled');
      expect(calls.single.arguments, isFalse);
      messenger.setMockMethodCallHandler(
        PlatformBackgroundPrivacy.channel,
        (_) async => throw PlatformException(code: 'synthetic'),
      );
      await expectLater(
        PlatformBackgroundPrivacy().setEnabled(true),
        throwsA(isA<PlatformException>()),
      );
    },
  );

  test(
    'failed native policy exposes retry and serializes the newest value',
    () async {
      final adapter = _Adapter()..fail = true;
      final c = ProviderContainer(
        overrides: [
          backgroundPrivacyAdapterProvider.overrideWithValue(adapter),
        ],
      );
      addTearDown(c.dispose);
      final sub = c.listen(backgroundPrivacyProvider, (_, _) {});
      addTearDown(sub.close);
      await _flush();
      expect(c.read(backgroundPrivacyProvider), isTrue);
      adapter.fail = false;
      await c.read(backgroundPrivacyProvider.notifier).retry();
      expect(c.read(backgroundPrivacyProvider), isFalse);
      adapter.gate = Completer<void>();
      final first = c.read(backgroundPrivacyProvider.notifier).retry();
      await _flush();
      await c
          .read(appPreferencesProvider.notifier)
          .update(const AppPreferences(backgroundPrivacy: false));
      adapter.gate!.complete();
      await first;
      await _flush();
      expect(adapter.calls.last, isFalse);
      expect(c.read(backgroundPrivacyProvider), isFalse);
    },
  );

  testWidgets(
    'inactive content is covered and excluded from semantics until resume',
    (tester) async {
      final c = ProviderContainer();
      addTearDown(c.dispose);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      addTearDown(
        () => tester.binding.handleAppLifecycleStateChanged(
          AppLifecycleState.resumed,
        ),
      );
      final semantics = tester.ensureSemantics();
      try {
        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: c,
            child: const MaterialApp(
              home: BackgroundPrivacyCover(child: Text('synthetic artwork')),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.byKey(const ValueKey('privacy-cover')), findsNothing);
        tester.binding.handleAppLifecycleStateChanged(
          AppLifecycleState.inactive,
        );
        await tester.pump();
        expect(find.byKey(const ValueKey('privacy-cover')), findsOneWidget);
        expect(
          tester
              .binding
              .renderViews
              .single
              .owner!
              .semanticsOwner!
              .rootSemanticsNode!
              .toStringDeep(),
          isNot(contains('synthetic artwork')),
        );
        tester.binding.handleAppLifecycleStateChanged(
          AppLifecycleState.resumed,
        );
        await tester.pump();
        expect(find.byKey(const ValueKey('privacy-cover')), findsNothing);
        expect(find.bySemanticsLabel('synthetic artwork'), findsOneWidget);
        await c
            .read(appPreferencesProvider.notifier)
            .update(const AppPreferences(backgroundPrivacy: false));
        tester.binding.handleAppLifecycleStateChanged(
          AppLifecycleState.inactive,
        );
        await tester.pump();
        expect(find.byKey(const ValueKey('privacy-cover')), findsNothing);
      } finally {
        semantics.dispose();
      }
    },
  );
}

Future<void> _flush() async {
  for (var i = 0; i < 8; i++) {
    await Future<void>.delayed(Duration.zero);
  }
}

class _Adapter implements BackgroundPrivacyAdapter {
  final calls = <bool>[];
  bool fail = false;
  Completer<void>? gate;
  @override
  Future<void> setEnabled(bool enabled) async {
    calls.add(enabled);
    await gate?.future;
    if (fail) throw StateError('synthetic');
  }
}

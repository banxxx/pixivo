import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/core/pagination/page_result.dart';
import 'package:pixivo/features/spotlights/domain/spotlight.dart';
import 'package:pixivo/features/spotlights/domain/spotlight_link_actions.dart';

import '../../support/image_loading.dart';
import '../../support/spotlight_detail_fakes.dart';

const _opened = '已在浏览器打开，返回后继续浏览';
const _cover = '合成覆盖页';

VoidCallback _press(WidgetTester t, String key) {
  final button = t.widget(spotKey(key));
  return button is IconButton
      ? button.onPressed!
      : (button as ButtonStyleButton).onPressed!;
}

Future<NavigatorState> _coverPage(WidgetTester t, String key) async {
  final navigator = Navigator.of(t.element(spotKey(key)));
  unawaited(
    navigator.push(
      MaterialPageRoute<void>(
        builder: (_) => const Scaffold(body: Text(_cover)),
      ),
    ),
  );
  await settleImageWidgets(t);
  return navigator;
}

Future<void> _background(WidgetTester t) async {
  for (final state in [
    AppLifecycleState.inactive,
    AppLifecycleState.hidden,
    AppLifecycleState.paused,
  ]) {
    t.binding.handleAppLifecycleStateChanged(state);
  }
  await t.pump();
}

Future<void> _resume(WidgetTester t) async {
  for (final state in [
    AppLifecycleState.hidden,
    AppLifecycleState.inactive,
    AppLifecycleState.resumed,
  ]) {
    t.binding.handleAppLifecycleStateChanged(state);
  }
  await settleImageWidgets(t);
}

void main() {
  for (final success in [true, false]) {
    testWidgets(
      'T3 browser result $success waits for the original page to resume',
      (t) async {
        final f = await mountSpot(t);
        final gate = f.links.openGate = Completer<bool>();
        final open = _press(t, 'spot-browser');
        open();
        open();
        await t.pump();
        await _background(t);
        gate.complete(success);
        await t.pump(const Duration(seconds: 6));
        expect(spotKey('spot-notice'), findsNothing);
        await _resume(t);
        expect(find.text(success ? _opened : '暂时无法打开原文'), findsOneWidget);
        expect(f.links.calls, ['open:$spotId']);
        if (success) {
          await t.pump(const Duration(seconds: 5));
          expect(spotKey('spot-notice'), findsNothing);
        }
      },
    );
    testWidgets(
      'T3 cover drops browser $success even after returning and starting again',
      (t) async {
        final f = await mountSpot(t);
        final gate = f.links.openGate = Completer<bool>();
        final share = _press(t, 'spot-more');
        final oldOpen = _press(t, 'spot-original');
        await spotTap(t, 'spot-top-browser');
        final nav = await _coverPage(t, 'spot-browser');
        share();
        oldOpen();
        expect(find.text(_cover), findsOneWidget);
        nav.pop();
        await settleImageWidgets(t);
        share();
        oldOpen();
        expect(f.links.calls, hasLength(1));
        final next = f.links.openGate = Completer<bool>();
        await spotTap(t, 'spot-browser');
        gate.complete(success);
        await settleImageWidgets(t);
        expect(spotKey('spot-notice'), findsNothing);
        expect(
          t.widget<FilledButton>(spotKey('spot-browser')).onPressed,
          isNull,
        );
        next.complete(!success);
        await settleImageWidgets(t);
        expect(find.text(success ? '暂时无法打开原文' : _opened), findsOneWidget);
        expect(f.links.calls, hasLength(2));
      },
    );
  }
  testWidgets(
    'T3 early browser acknowledgement keeps its notice across native launch',
    (t) async {
      await mountSpot(t);
      await spotTap(t, 'spot-original');
      await _background(t);
      await t.pump(const Duration(seconds: 10));
      await _resume(t);
      expect(find.text(_opened), findsOneWidget);
      await t.pump(const Duration(seconds: 5));
      expect(find.text(_opened), findsNothing);
    },
  );
  testWidgets(
    'T3 stale retry cannot retry a later failure or outlive a background change',
    (t) async {
      final f = await mountSpot(t);
      f.links.opened = false;
      await spotTap(t, 'spot-browser');
      final retry = _press(t, 'spot-browser-retry');
      await spotTap(t, 'spot-browser-retry');
      retry();
      final second = _press(t, 'spot-browser-retry');
      await _background(t);
      await _resume(t);
      second();
      expect(f.links.calls, hasLength(2));
      expect(spotKey('spot-browser-retry'), findsNothing);
      f.links.opened = true;
      await spotTap(t, 'spot-browser');
      expect(find.text(_opened), findsOneWidget);
    },
  );
  testWidgets(
    'T3 in-place works invalidates browser result and captured share',
    (t) async {
      final f = await mountSpot(t);
      final gate = f.links.openGate = Completer<bool>();
      await spotTap(t, 'spot-browser');
      final share = _press(t, 'spot-share');
      await spotTap(t, 'spot-works');
      share();
      gate.complete(false);
      await settleImageWidgets(t);
      expect(spotKey('spot-works-heading'), findsOneWidget);
      await t.binding.handlePopRoute();
      await settleImageWidgets(t);
      expect(spotKey('spot-browser-retry'), findsNothing);
      expect(spotKey('spot-browser').hitTestable(), findsOneWidget);
    },
  );
  testWidgets(
    'T3 summary reload expires callbacks even if the same ID returns',
    (t) async {
      final f = await mountSpot(t);
      final gate = f.links.openGate = Completer<bool>();
      await spotTap(t, 'spot-browser');
      final share = _press(t, 'spot-more');
      final refresh = t
          .widget<RefreshIndicator>(find.byType(RefreshIndicator))
          .onRefresh;
      final response = f.remote.gate =
          Completer<PageResult<SpotlightArticle>>();
      var done = false;
      final request = refresh().whenComplete(() => done = true);
      await t.pump();
      await t.pump();
      expect(done, isFalse);
      expect(f.remote.calls, 1);
      response.complete(PageResult(items: [spotArticle()]));
      await request;
      await settleImageWidgets(t);
      share();
      gate.complete(true);
      await settleImageWidgets(t);
      expect(f.remote.calls, 1);
      expect(spotKey('spot-share-sheet'), findsNothing);
      expect(spotKey('spot-notice'), findsNothing);
    },
  );
  testWidgets('T3 covered load failure cannot redirect or reload the source', (
    t,
  ) async {
    final f = await mountSpot(
      t,
      withSeed: false,
      fixture: SpotFixture(remote: SpotRemote()..fail = true),
    );
    final retry = _press(t, 'spot-reload'), leave = _press(t, 'spot-discover');
    final nav = await _coverPage(t, 'spot-discover');
    retry();
    leave();
    await settleImageWidgets(t);
    expect(find.text(_cover), findsOneWidget);
    nav.pop();
    await settleImageWidgets(t);
    retry();
    leave();
    expect(f.remote.calls, 1);
    f.remote.fail = false;
    await spotTap(t, 'spot-reload');
    expect(find.text(spotTitle), findsOneWidget);
  });
  testWidgets('T3 share interrupts pending page launch and cannot open twice', (
    t,
  ) async {
    final f = await mountSpot(t);
    final gate = f.links.openGate = Completer<bool>();
    await spotTap(t, 'spot-browser');
    final open = _press(t, 'spot-more');
    open();
    open();
    await settleImageWidgets(t);
    gate.complete(false);
    await spotTap(t, 'spot-share-copy');
    expect(find.text('链接已复制'), findsOneWidget);
    await spotTap(t, 'spot-share-close');
    open();
    await settleImageWidgets(t);
    expect(spotKey('spot-share-sheet'), findsNothing);
    expect(spotKey('spot-notice'), findsNothing);
    expect(f.links.calls, ['open:$spotId', 'copy:$spotId']);
  });
  for (final action in ['copy', 'system', 'browser']) {
    testWidgets('T3.4 $action and old dismissal never affect a covering page', (
      t,
    ) async {
      final f = await mountSpot(t);
      await spotTap(t, 'spot-share');
      final gate = f.links.copyGate = Completer<void>();
      final browser = f.links.openGate = Completer<bool>();
      final share = f.links.shareGate = Completer<SpotlightLinkResult>();
      final run = _press(t, 'spot-share-$action');
      run();
      run();
      await t.pump();
      final close = _press(t, 'spot-share-close'),
          cancel = _press(t, 'spot-share-cancel');
      final nav = await _coverPage(t, 'spot-share-cancel');
      close();
      cancel();
      run();
      gate.complete();
      browser.complete(false);
      share.complete(SpotlightLinkResult.unavailable);
      await settleImageWidgets(t);
      expect(find.text(_cover), findsOneWidget);
      nav.pop();
      await settleImageWidgets(t);
      expect(spotKey('spot-share-sheet'), findsNothing);
      await spotTap(t, 'spot-share');
      close();
      cancel();
      run();
      expect(spotKey('spot-share-cancel').hitTestable(), findsOneWidget);
      expect(spotKey('spot-share-feedback'), findsNothing);
      expect(f.links.calls, hasLength(1));
    });
  }
  for (final browser in [true, false]) {
    testWidgets(
      'T3.4 external return (browser=$browser) waits and keeps original sheet',
      (t) async {
        final f = await mountSpot(t);
        await spotTap(t, 'spot-more');
        final gate = f.links.shareGate = Completer<SpotlightLinkResult>();
        final launch = f.links.openGate = Completer<bool>();
        await spotTap(t, browser ? 'spot-share-browser' : 'spot-share-system');
        await _background(t);
        launch.complete(true);
        gate.complete(SpotlightLinkResult.unavailable);
        await t.pump();
        expect(spotKey('spot-share-feedback'), findsNothing);
        await _resume(t);
        expect(spotKey('spot-share-feedback').hitTestable(), findsOneWidget);
        expect(find.text(_opened), browser ? findsOneWidget : findsNothing);
        await spotTap(t, 'spot-share-copy');
        expect(find.text('链接已复制'), findsOneWidget);
        expect(f.links.calls, hasLength(2));
      },
    );
  }
  testWidgets('T3.4 local copy cancels the early external handoff window', (
    t,
  ) async {
    final f = await mountSpot(t);
    await spotTap(t, 'spot-share');
    await spotTap(t, 'spot-share-browser');
    final gate = f.links.copyGate = Completer<void>();
    await spotTap(t, 'spot-share-copy');
    await _background(t);
    gate.complete();
    await _resume(t);
    expect(spotKey('spot-share-sheet'), findsNothing);
    await spotTap(t, 'spot-more');
    expect(spotKey('spot-share-feedback'), findsNothing);
  });
  testWidgets('T3.4 stale action cannot replay after a failed copy and retry', (
    t,
  ) async {
    final f = await mountSpot(t);
    await spotTap(t, 'spot-share');
    f.links.fail = true;
    final old = _press(t, 'spot-share-copy');
    await spotTap(t, 'spot-share-copy');
    f.links.fail = false;
    old();
    await spotTap(t, 'spot-share-copy');
    old();
    expect(f.links.calls, hasLength(2));
    expect(find.text('链接已复制'), findsOneWidget);
  });
  testWidgets(
    'T3.4 before a rebuild a new adapter already rejects old actions',
    (t) async {
      final f = await mountSpot(t);
      await spotTap(t, 'spot-share');
      final old = _press(t, 'spot-share-system');
      f.change('links');
      old();
      await settleImageWidgets(t);
      expect(f.links.calls, isEmpty);
      expect(spotKey('spot-share-sheet'), findsNothing);
    },
  );
  testWidgets('T3.4 replacing the source page invalidates a pending share', (
    t,
  ) async {
    final f = await mountSpot(t);
    final gate = f.links.shareGate = Completer<SpotlightLinkResult>();
    await spotTap(t, 'spot-share');
    await spotTap(t, 'spot-share-system');
    f.router.go('/discover');
    await settleImageWidgets(t);
    gate.complete(SpotlightLinkResult.unavailable);
    await settleImageWidgets(t);
    expect(find.text('synthetic discovery'), findsOneWidget);
    expect(spotKey('spot-share-sheet'), findsNothing);
  });
}

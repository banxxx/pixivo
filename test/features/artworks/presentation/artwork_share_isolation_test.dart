import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/app/theme/app_theme.dart';
import 'package:pixivo/features/artworks/application/artwork_actions_provider.dart';
import 'package:pixivo/features/artworks/domain/artwork_detail.dart';
import 'package:pixivo/features/artworks/domain/artwork_share_image_actions.dart';
import 'package:pixivo/features/downloads/domain/download_models.dart';
import 'package:pixivo/features/downloads/presentation/artwork_download_actions.dart';
import 'package:pixivo/l10n/app_strings.dart';
import 'package:pixivo/shared/widgets/app_image_action.dart';

import '../../../support/detail_fakes.dart';
import '../../../support/viewer_fakes.dart';

void main() {
  Future<DetailFixture> mount(
    WidgetTester t, {
    String? route,
    bool immersive = false,
  }) async {
    final f = DetailFixture();
    t.view.devicePixelRatio = 1;
    t.view.physicalSize = const Size(390, 844);
    addTearDown(t.view.reset);
    addTearDown(() async {
      await t.pumpWidget(const SizedBox.shrink());
      await f.close(t);
    });
    await f.mount(t, route: route, immersive: immersive);
    return f;
  }

  Future<NavigatorState> cover(WidgetTester t, String key) async {
    final navigator = Navigator.of(t.element(detailKey(key)));
    unawaited(
      navigator.push(
        MaterialPageRoute<void>(
          builder: (_) => const Scaffold(body: Text('synthetic covering page')),
        ),
      ),
    );
    await settleViewer(t);
    return navigator;
  }

  Future<void> background(WidgetTester t) async {
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await t.pump();
  }

  Future<void> resume(WidgetTester t) async {
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await settleViewer(t);
  }

  Future<void> send(WidgetTester t, DetailFixture f, int count) async {
    await t.ensureVisible(detailKey('artwork-share-image-send'));
    await settleViewer(t);
    await t.tap(detailKey('artwork-share-image-send'));
    await t.pump();
    final sent = await t.runAsync(() async {
      for (var i = 0; i < 100; i++) {
        if (f.imageShares.requests.length >= count) return true;
        await Future<void>.delayed(const Duration(milliseconds: 10));
      }
      return false;
    });
    expect(sent, isTrue);
    await t.pump();
  }

  for (final host in ['detail', 'immersive', 'viewer']) {
    testWidgets('$host share entry rejects covered and duplicate callbacks', (
      t,
    ) async {
      await mount(
        t,
        route: host == 'viewer' ? '/artworks/100000001/view?page=0' : null,
        immersive: host == 'immersive',
      );
      final entry = detailKey('share-artwork-100000001');
      await t.ensureVisible(entry);
      await settleViewer(t);
      final VoidCallback press;
      if (host == 'viewer') {
        press = t.widget<AppImageAction>(entry).onPressed!;
      } else {
        press = t.widget<TextButton>(entry).onPressed!;
      }
      final navigator = await cover(t, 'share-artwork-100000001');
      press();
      await settleViewer(t);
      expect(detailKey('artwork-share-sheet'), findsNothing);
      navigator.pop();
      await settleViewer(t);
      await detailTap(t, 'share-artwork-100000001');
      press();
      await settleViewer(t);
      expect(detailKey('artwork-share-sheet'), findsOneWidget);
      await detailTap(t, 'artwork-share-cancel');
      expect(detailKey('artwork-share-sheet'), findsNothing);
      expect(t.takeException(), isNull);
    });
  }

  for (final preview in [false, true]) {
    final label = preview ? 'preview' : 'sheet';
    final copyKey = preview ? 'artwork-share-image-copy' : 'artwork-share-copy';
    testWidgets(
      '$label late copy never closes a covering route or displays feedback',
      (t) async {
        final f = await mount(t);
        await detailTap(t, 'share-artwork-100000001');
        if (preview) await detailTap(t, 'artwork-share-qr');
        final pending = f.links.pendingCopy = Completer<void>();
        await t.tap(detailKey(copyKey));
        await t.pump();
        final navigator = await cover(t, copyKey);
        pending.complete();
        await settleViewer(t);
        expect(find.text('synthetic covering page'), findsOneWidget);
        expect(find.text('已复制作品链接'), findsNothing);
        navigator.pop();
        await settleViewer(t);
        expect(detailKey('artwork-share-sheet'), findsNothing);
        expect(t.takeException(), isNull);
      },
    );

    testWidgets(
      '$label background expires copy and new interaction survives old completion',
      (t) async {
        final f = await mount(t);
        await detailTap(t, 'share-artwork-100000001');
        if (preview) await detailTap(t, 'artwork-share-qr');
        final pending = f.links.pendingCopy = Completer<void>();
        await t.tap(detailKey(copyKey));
        await t.pump();
        await background(t);
        await resume(t);
        expect(detailKey('artwork-share-sheet'), findsNothing);
        await detailTap(t, 'share-artwork-100000001');
        pending.complete();
        await settleViewer(t);
        expect(detailKey('artwork-share-sheet'), findsOneWidget);
        expect(find.text('已复制作品链接'), findsNothing);
        await detailTap(t, 'artwork-share-cancel');
      },
    );

    testWidgets('$label old close cannot dismiss a cover', (t) async {
      await mount(t);
      await detailTap(t, 'share-artwork-100000001');
      if (preview) await detailTap(t, 'artwork-share-qr');
      final close = t
          .widget<IconButton>(
            find
                .byWidgetPredicate((w) => w is IconButton && w.tooltip == '关闭')
                .hitTestable()
                .last,
          )
          .onPressed!;
      await cover(t, copyKey);
      close();
      await settleViewer(t);
      expect(find.text('synthetic covering page'), findsOneWidget);
      expect(t.takeException(), isNull);
    });

    testWidgets(
      '$label adapter replacement rejects stored callbacks before route removal',
      (t) async {
        final f = await mount(t);
        await detailTap(t, 'share-artwork-100000001');
        if (preview) await detailTap(t, 'artwork-share-qr');
        final callback = preview
            ? t.widget<OutlinedButton>(detailKey(copyKey)).onPressed!
            : t.widget<TextButton>(detailKey(copyKey)).onPressed!;
        f.activeLinks = DetailLinks();
        f.container.invalidate(artworkLinkActionsProvider);
        callback();
        await settleViewer(t);
        expect(f.links.copied, isEmpty);
        expect(f.activeLinks.copied, isEmpty);
        expect(detailKey('artwork-share-sheet'), findsNothing);
      },
    );
  }

  testWidgets('entry callback cannot reuse a replaced account generation', (
    t,
  ) async {
    final f = await mount(t);
    final press = t
        .widget<TextButton>(detailKey('share-artwork-100000001'))
        .onPressed!;
    f.container.read(viewerScopeProvider.notifier).change();
    press();
    await settleViewer(t);
    expect(detailKey('artwork-share-sheet'), findsNothing);
    await detailTap(t, 'share-artwork-100000001');
    expect(detailKey('artwork-share-sheet'), findsOneWidget);
  });

  testWidgets('nested preview closes alone and parent remains usable', (
    t,
  ) async {
    final f = await mount(t);
    await detailTap(t, 'share-artwork-100000001');
    final staleCancel = t
        .widget<TextButton>(detailKey('artwork-share-cancel'))
        .onPressed!;
    await detailTap(t, 'artwork-share-qr');
    staleCancel();
    await settleViewer(t);
    expect(detailKey('artwork-share-image-qr'), findsOneWidget);
    await detailTap(t, 'artwork-share-image-copy');
    expect(detailKey('artwork-share-image-qr'), findsNothing);
    expect(detailKey('artwork-share-sheet'), findsOneWidget);
    await detailTap(t, 'artwork-share-browser');
    expect(f.links.opened, ['100000001']);
  });

  testWidgets(
    'browser launch return preserves session and later unrelated background expires it',
    (t) async {
      final f = await mount(t);
      await detailTap(t, 'share-artwork-100000001');
      await detailTap(t, 'artwork-share-browser');
      expect(f.links.opened, ['100000001']);
      await background(t);
      await resume(t);
      expect(detailKey('artwork-share-sheet'), findsOneWidget);
      await t.pump(const Duration(seconds: 3));
      await background(t);
      await resume(t);
      expect(detailKey('artwork-share-sheet'), findsNothing);
      expect(t.takeException(), isNull);
    },
  );

  testWidgets(
    'old report confirmation cannot reopen a cancelled confirmation',
    (t) async {
      final f = await mount(t);
      await detailTap(t, 'share-artwork-100000001');
      await detailTap(t, 'artwork-share-report');
      final confirm = t
          .widget<FilledButton>(detailKey('artwork-report-confirm'))
          .onPressed!;
      final cancels = find.widgetWithText(TextButton, '取消').hitTestable();
      await t.tap(cancels.first);
      await settleViewer(t);
      confirm();
      await settleViewer(t);
      expect(f.reports.opened, isEmpty);
      expect(detailKey('artwork-report-confirm'), findsNothing);
    },
  );

  testWidgets('system share waits for foreground and can be retried', (
    t,
  ) async {
    final f = await mount(t);
    await detailTap(t, 'share-artwork-100000001');
    final pending = f.media.pending = Completer<DownloadShareOutcome>();
    await t.tap(detailKey('artwork-share-system'));
    await t.pump();
    expect(f.media.shares, hasLength(1));
    await background(t);
    pending.complete(DownloadShareOutcome.unavailable);
    await t.pump();
    expect(find.text('操作未完成，请重试'), findsNothing);
    await resume(t);
    expect(detailKey('artwork-share-sheet'), findsOneWidget);
    expect(find.text('操作未完成，请重试'), findsOneWidget);
    f.media.pending = null;
    await detailTap(t, 'artwork-share-system');
    expect(f.media.shares, hasLength(2));
    expect(find.text('操作未完成，请重试'), findsNothing);
  });

  testWidgets(
    'image share survives native return but rejects an unrelated cover',
    (t) async {
      final f = await mount(t);
      await detailTap(t, 'share-artwork-100000001');
      await detailTap(t, 'artwork-share-qr');
      final pending = f.imageShares.pending =
          Completer<ArtworkImageShareResult>();
      await send(t, f, 1);
      await background(t);
      pending.complete(ArtworkImageShareResult.unavailable);
      await t.pump();
      await resume(t);
      expect(detailKey('artwork-share-image-qr'), findsOneWidget);
      expect(find.text('操作未完成，请重试'), findsOneWidget);
      final second = f.imageShares.pending =
          Completer<ArtworkImageShareResult>();
      await send(t, f, 2);
      await cover(t, 'artwork-share-image-copy');
      second.complete(ArtworkImageShareResult.unavailable);
      await settleViewer(t);
      expect(find.text('synthetic covering page'), findsOneWidget);
      expect(find.text('操作未完成，请重试'), findsNothing);
    },
  );

  testWidgets(
    'source detail replacement closes both routes without affecting cover',
    (t) async {
      final f = DetailFixture();
      final detail = ValueNotifier<ArtworkDetail>(f.work);
      await f.manager.initialize();
      addTearDown(() async {
        await t.pumpWidget(const SizedBox.shrink());
        detail.dispose();
        await f.close(t);
      });
      await t.pumpWidget(
        UncontrolledProviderScope(
          container: f.container,
          child: MaterialApp(
            theme: AppTheme.light,
            locale: const Locale('zh', 'CN'),
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: const [
              AppLocalizations.delegate,
              ...GlobalMaterialLocalizations.delegates,
            ],
            home: Scaffold(
              body: ValueListenableBuilder<ArtworkDetail>(
                valueListenable: detail,
                builder: (_, value, _) => ArtworkShareButton(detail: value),
              ),
            ),
          ),
        ),
      );
      await settleViewer(t);
      await detailTap(t, 'share-artwork-100000001');
      await detailTap(t, 'artwork-share-qr');
      detail.value = detailWork();
      await settleViewer(t);
      expect(detailKey('artwork-share-sheet'), findsNothing);
      expect(detailKey('artwork-share-image-qr'), findsNothing);
      await detailTap(t, 'share-artwork-100000001');
      expect(detailKey('artwork-share-sheet'), findsOneWidget);
      expect(t.takeException(), isNull);
    },
  );
}

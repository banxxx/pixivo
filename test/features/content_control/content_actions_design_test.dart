import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/app/router.dart';
import 'package:pixivo/core/errors/app_failure.dart';
import 'package:pixivo/features/artworks/application/artwork_actions_provider.dart';
import 'package:pixivo/features/content_control/application/content_control_providers.dart';
import 'package:pixivo/features/content_control/application/official_content_actions_provider.dart';
import 'package:pixivo/features/content_control/domain/content_controls.dart';
import 'package:pixivo/shared/widgets/app_switch.dart';

import '../../support/content_actions_fakes.dart';
import '../../support/content_fakes.dart';
import '../../support/detail_fakes.dart';
import '../../support/viewer_fakes.dart';

void main() {
  late ContentActionsFixture f;
  void configure({bool sensitive = false}) =>
      f = ContentActionsFixture(sensitive: sensitive);
  tearDown(() => f.dispose());
  testWidgets('sensitive detail defers images until explicit confirmation', (
    t,
  ) async {
    configure(sensitive: true);
    contentViewport(t);
    await f.mount(t);
    expect(detailKey('sensitive-dialog'), findsOneWidget);
    expect(detailKey('detail-main-image'), findsNothing);
    expect(f.images.requests, isEmpty);
    await detailTap(t, 'sensitive-continue');
    expect(detailKey('sensitive-dialog'), findsNothing);
    expect(detailKey('detail-main-image'), findsOneWidget);
    expect(f.local.writes, 0);
  });
  testWidgets(
    'cancelled session checkbox does not reveal and direct leave goes home',
    (t) async {
      configure(sensitive: true);
      contentViewport(t);
      await f.mount(t);
      await t.tap(find.byType(Checkbox));
      await t.pump();
      await detailTap(t, 'sensitive-leave');
      expect(
        f.container
            .read(appRouterProvider)
            .routeInformationProvider
            .value
            .uri
            .path,
        '/home',
      );
      expect(
        f.container.read(contentControlsProvider).sensitiveConfirmedForSession,
        isFalse,
      );
      expect(f.container.read(contentControlsProvider).revealed, isEmpty);
    },
  );
  testWidgets(
    'session confirmation is memory only and account change revokes it',
    (t) async {
      configure(sensitive: true);
      contentViewport(t);
      await f.mount(t);
      await t.tap(find.byType(Checkbox));
      await t.pump();
      await detailTap(t, 'sensitive-continue');
      expect(
        f.container.read(contentControlsProvider).sensitiveConfirmedForSession,
        isTrue,
      );
      expect(f.local.writes, 0);
      f.container.read(viewerScopeProvider.notifier).change();
      await settleViewer(t);
      expect(
        f.container.read(contentControlsProvider).sensitiveConfirmedForSession,
        isFalse,
      );
      expect(detailKey('detail-main-image'), findsNothing);
    },
  );
  testWidgets('restricted-mode update invalidates an open sensitive prompt', (
    t,
  ) async {
    configure(sensitive: true);
    contentViewport(t);
    await f.mount(t);
    await f.container
        .read(accountContentProvider.notifier)
        .setRestrictedMode(true);
    await settleViewer(t);
    expect(detailKey('sensitive-dialog'), findsNothing);
    expect(detailKey('detail-main-image'), findsNothing);
    expect(f.container.read(contentControlsProvider).revealed, isEmpty);
  });
  for (final kind in [
    AppFailureKind.permissionDenied,
    AppFailureKind.notFound,
  ]) {
    testWidgets('$kind remains on detail with explicit direct destination', (
      t,
    ) async {
      configure();
      contentViewport(t);
      f.repository.detailFailure = kind;
      await f.mount(t);
      expect(detailKey('artwork-unavailable-title'), findsOneWidget);
      expect(detailKey('artwork-state-back'), findsNothing);
      expect(find.text('重试'), findsNothing);
      await detailTap(t, 'artwork-state-leave');
      expect(
        f.container
            .read(appRouterProvider)
            .routeInformationProvider
            .value
            .uri
            .path,
        '/home',
      );
    });
  }
  testWidgets('unavailable pushed detail returns to actual source', (t) async {
    configure();
    contentViewport(t);
    await f.mount(t, route: '/settings/content');
    f.repository.detailFailure = AppFailureKind.notFound;
    f.container.read(appRouterProvider).push('/artworks/100000001');
    await settleViewer(t);
    expect(detailKey('artwork-state-back'), findsOneWidget);
    await detailTap(t, 'artwork-state-leave');
    expect(
      f.container
          .read(appRouterProvider)
          .routeInformationProvider
          .value
          .uri
          .path,
      '/settings/content',
    );
  });
  testWidgets(
    'unavailable browser failure retries with duplicate and late-result protection',
    (t) async {
      configure();
      contentViewport(t);
      f.repository.detailFailure = AppFailureKind.notFound;
      await f.mount(t);
      f.links.opened = false;
      await detailTap(t, 'artwork-unavailable-open');
      expect(find.text('未能打开官方页面，请重试'), findsOneWidget);
      f.links.pending = Completer<bool>();
      await t.tap(detailKey('artwork-unavailable-open'));
      await t.pump();
      expect(
        t
            .widget<OutlinedButton>(detailKey('artwork-unavailable-open'))
            .onPressed,
        isNull,
      );
      expect(f.links.calls, hasLength(2));
      f.activeLinks = ContentLinksRecorder();
      f.container.invalidate(artworkLinkActionsProvider);
      await settleViewer(t);
      f.links.pending!.complete(true);
      await settleViewer(t);
      expect(find.text('已打开官方作品页'), findsNothing);
      expect(
        t
            .widget<OutlinedButton>(detailKey('artwork-unavailable-open'))
            .onPressed,
        isNotNull,
      );
    },
  );
  testWidgets(
    'unavailable explanation closes without changing the original route',
    (t) async {
      configure();
      contentViewport(t);
      f.repository.detailFailure = AppFailureKind.notFound;
      await f.mount(t);
      await detailTap(t, 'artwork-state-info');
      expect(find.textContaining('应用无法确定具体原因'), findsOneWidget);
      await t.tap(find.text('关闭'));
      await settleViewer(t);
      expect(detailKey('artwork-unavailable-title'), findsOneWidget);
    },
  );
  testWidgets(
    'network failure retries same detail while authentication stays separate',
    (t) async {
      configure();
      contentViewport(t);
      f.repository.detailFailure = AppFailureKind.network;
      await f.mount(t);
      expect(detailKey('artwork-unavailable-title'), findsNothing);
      f.repository.detailFailure = null;
      await t.tap(find.text('重试'));
      await settleViewer(t);
      expect(detailKey('detail-main-image'), findsOneWidget);
    },
  );
  testWidgets(
    'artist report entry preserves the page and drafts cancel without writes',
    (t) async {
      configure();
      contentViewport(t);
      await f.mount(t, route: '/artists/100000010');
      await detailTap(t, 'artist-content-menu');
      await detailTap(t, 'content-report-reason-2');
      await detailTap(t, 'content-report-block');
      expect(f.local.writes, 0);
      await detailTap(t, 'content-report-cancel');
      expect(f.local.value.rules, isEmpty);
      expect(f.reports.calls, isEmpty);
      await detailTap(t, 'artist-content-menu');
      expect(
        t.widget<AppSwitch>(detailKey('content-report-block')).value,
        isFalse,
      );
    },
  );
  testWidgets('report opens exact artist without pretending to submit reason', (
    t,
  ) async {
    configure();
    contentViewport(t);
    await f.mount(t, route: '/artists/100000010');
    await f.sheet(t);
    await detailTap(t, 'content-report-reason-3');
    await detailTap(t, 'content-report-open');
    expect(f.reports.calls, [('artist', '100000010')]);
    expect(f.local.writes, 0);
    expect(find.text('已打开官方页面，请在页面中选择原因并完成举报'), findsOneWidget);
  });
  testWidgets(
    'local save failure stops report and later external retry avoids rewriting saved rule',
    (t) async {
      configure();
      contentViewport(t);
      await f.mount(t, route: '/artists/100000010');
      await f.sheet(t);
      await detailTap(t, 'content-report-block');
      f.local.failWrite = true;
      await detailTap(t, 'content-report-open');
      expect(f.reports.calls, isEmpty);
      expect(f.local.writes, 1);
      expect(find.text('本机规则保存失败，请重试'), findsOneWidget);
      f.local.failWrite = false;
      f.reports.opened = false;
      await detailTap(t, 'content-report-open');
      expect(f.local.writes, 2);
      expect(f.local.value.rules.single.kind, HiddenContentKind.artist);
      f.reports.opened = true;
      await detailTap(t, 'content-report-open');
      expect(f.local.writes, 2);
      expect(f.reports.calls, hasLength(2));
    },
  );
  testWidgets('local-only action and undo never launch a browser', (t) async {
    configure();
    contentViewport(t);
    await f.mount(t, route: '/artists/100000010');
    await f.sheet(t);
    await detailTap(t, 'content-report-block');
    await detailTap(t, 'content-report-save-rule');
    expect(f.local.value.rules, hasLength(1));
    expect(f.reports.calls, isEmpty);
    await detailTap(t, 'content-report-undo');
    expect(f.local.value.rules, isEmpty);
    expect(f.reports.calls, isEmpty);
  });
  testWidgets('work and tag rules retain real names and remain reversible', (
    t,
  ) async {
    configure();
    contentViewport(t);
    await f.mount(t);
    await f.sheet(t, artist: false);
    await detailTap(t, 'content-report-hide-artwork');
    expect(f.local.value.rules.single.kind, HiddenContentKind.artwork);
    await detailTap(t, 'content-report-undo');
    await detailTap(t, 'content-report-tags');
    await detailTap(t, 'content-report-tag-奇幻');
    expect(f.local.value.rules.single.value, '奇幻');
    expect(f.local.value.rules.single.kind, HiddenContentKind.tag);
    await detailTap(t, 'content-report-undo');
    expect(f.local.value.rules, isEmpty);
  });
  testWidgets(
    'inflight report prevents duplicates and ignores replaced adapter result',
    (t) async {
      configure();
      contentViewport(t);
      await f.mount(t, route: '/artists/100000010');
      await f.sheet(t);
      f.reports.pending = Completer<bool>();
      await t.tap(detailKey('content-report-open'));
      await t.pump();
      expect(
        t.widget<FilledButton>(detailKey('content-report-open')).onPressed,
        isNull,
      );
      f.activeReports = ContentReportRecorder();
      f.container.invalidate(officialContentActionsProvider);
      await settleViewer(t);
      expect(detailKey('content-report-sheet'), findsNothing);
      f.reports.pending!.complete(true);
      await settleViewer(t);
      expect(find.text('已打开官方页面，请在页面中选择原因并完成举报'), findsNothing);
      expect(f.reports.calls, hasLength(1));
    },
  );
  testWidgets(
    'repository replacement closes pending local edit without launching report',
    (t) async {
      configure();
      contentViewport(t);
      await f.mount(t, route: '/artists/100000010');
      await f.sheet(t);
      final pending = Completer<void>();
      f.local.beforeWrite = () => pending.future;
      await detailTap(t, 'content-report-block');
      await t.tap(detailKey('content-report-open'));
      await t.pump();
      f.activeLocal = SyntheticContentControls();
      f.container.invalidate(contentControlsRepositoryProvider);
      await settleViewer(t);
      pending.complete();
      await settleViewer(t);
      expect(detailKey('content-report-sheet'), findsNothing);
      expect(f.reports.calls, isEmpty);
      expect(f.activeLocal.writes, 0);
    },
  );
  testWidgets('small double-size prompts and state actions remain reachable', (
    t,
  ) async {
    configure(sensitive: true);
    contentViewport(t, size: const Size(320, 640), scale: 2);
    await f.mount(t);
    await detailTap(t, 'sensitive-continue');
    await f.sheet(t);
    await detailTap(t, 'content-report-open');
    expect(f.reports.calls, hasLength(1));
    expect(t.takeException(), isNull);
  });
}

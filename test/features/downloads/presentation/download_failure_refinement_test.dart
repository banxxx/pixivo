import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/features/downloads/application/download_controller.dart';
import 'package:pixivo/features/downloads/domain/download_models.dart';

import '../../../support/download_management_fakes.dart';
import '../../../support/viewer_fakes.dart';

Finder key(String value) => find.byKey(ValueKey(value));

Future<void> reveal(WidgetTester tester, Finder target) async {
  for (var i = 0; i < 8 && target.evaluate().isNotEmpty; i++) {
    if (tester.getRect(target).bottom <= tester.view.physicalSize.height) {
      return;
    }
    await tester.drag(
      find.byType(CustomScrollView).last,
      const Offset(0, -120),
    );
    await tester.pumpAndSettle();
  }
}

Future<void> tap(WidgetTester tester, String value) async {
  await reveal(tester, key(value));
  await tester.tap(key(value));
  await tester.pumpAndSettle();
}

Future<ManagementFixture> mountFailures(
  WidgetTester tester, {
  String id = 'failure-refinement',
  int pages = 9,
}) async {
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1;
  final fixture = ManagementFixture()
    ..seed([managementJob(id, DownloadPageStatus.failed, pages: pages)]);
  await fixture.mount(tester);
  await tap(tester, 'downloads-tab-failed');
  return fixture;
}

void main() {
  testWidgets(
    'failure details stay inline and expand only the remaining pages',
    (tester) async {
      final fixture = await mountFailures(tester);
      addTearDown(() => fixture.dispose(tester));

      await tap(tester, 'download-failures-failure-refinement');
      expect(
        key('download-failure-detail-card-failure-refinement'),
        findsOneWidget,
      );
      expect(
        key('download-failure-detail-failure-refinement-0'),
        findsOneWidget,
      );
      expect(
        key('download-failure-detail-failure-refinement-2'),
        findsOneWidget,
      );
      expect(key('download-failure-detail-failure-refinement-3'), findsNothing);
      expect(find.text('可能的原因'), findsOneWidget);
      expect(find.text('可能与“网络连接失败，请检查网络后重试”有关'), findsOneWidget);
      expect(find.text('失败页面'), findsNothing);

      await tap(tester, 'download-failure-more-failure-refinement');
      expect(
        key('download-failure-detail-failure-refinement-8'),
        findsOneWidget,
      );
      expect(find.text('收起多余失败页'), findsOneWidget);
      await tap(tester, 'download-failure-more-failure-refinement');
      expect(key('download-failure-detail-failure-refinement-8'), findsNothing);
    },
  );

  testWidgets('account scope change collapses expanded failure details', (
    tester,
  ) async {
    final fixture = await mountFailures(tester, id: 'account-scope');
    addTearDown(() => fixture.dispose(tester));

    await tap(tester, 'download-failures-account-scope');
    await tap(tester, 'download-failure-more-account-scope');
    expect(key('download-failure-detail-account-scope-8'), findsOneWidget);
    fixture.container.read(viewerScopeProvider.notifier).change();
    await tester.pumpAndSettle();
    expect(key('download-failure-detail-account-scope-8'), findsNothing);
    expect(key('download-failure-detail-card-account-scope'), findsNothing);
    expect(key('download-failures-account-scope'), findsNothing);
  });

  testWidgets('manager replacement collapses expanded failure details', (
    tester,
  ) async {
    final fixture = await mountFailures(tester, id: 'manager-scope');
    addTearDown(() => fixture.dispose(tester));
    final replacement = ManagementFixture()
      ..seed([
        managementJob('manager-scope', DownloadPageStatus.failed, pages: 9),
      ]);
    await replacement.manager.initialize();
    fixture.extraManagers.add(replacement.manager);

    await tap(tester, 'download-failures-manager-scope');
    await tap(tester, 'download-failure-more-manager-scope');
    expect(key('download-failure-detail-manager-scope-8'), findsOneWidget);
    fixture.currentManager = replacement.manager;
    fixture.container.invalidate(downloadManagerProvider);
    await tester.pumpAndSettle();
    expect(key('download-failure-detail-manager-scope-8'), findsNothing);
    expect(key('download-failure-detail-card-manager-scope'), findsNothing);
    expect(key('download-failures-manager-scope'), findsNothing);
  });
}

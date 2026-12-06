import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/features/settings/application/cache_cleanup_controller.dart';
import 'package:pixivo/features/settings/domain/app_release.dart';
import 'package:pixivo/features/settings/presentation/about_page.dart';
import 'package:pixivo/features/settings/presentation/cache_cleanup_dialog.dart';
import 'package:pixivo/features/settings/presentation/release_update_dialog.dart';
import 'package:pixivo/features/settings/presentation/storage_cache_sheet.dart';
import 'package:pixivo/shared/widgets/app_modal.dart';

import '../../support/system_dialog_fakes.dart';

void main() {
  Future<SystemDialogFixture> mount(
    WidgetTester t, {
    bool update = false,
    bool large = false,
    double? scale,
    AppRelease? release,
  }) async {
    final f = SystemDialogFixture();
    t.view.devicePixelRatio = 1;
    t.view.physicalSize = large ? const Size(320, 568) : const Size(390, 844);
    t.platformDispatcher.textScaleFactorTestValue = scale ?? (large ? 2 : 1);
    addTearDown(t.view.reset);
    addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
    addTearDown(() async {
      await t.pumpWidget(const SizedBox.shrink());
      await t.pump();
      f.dispose();
    });
    await t.pumpWidget(
      f.app(
        dark: large,
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => showAppDialog<void>(
                context: context,
                useSafeArea: false,
                barrierDismissible: update,
                builder: (_) => update
                    ? ReleaseUpdateDialog(release: release ?? dialogRelease())
                    : const CacheCleanupDialog(),
              ),
              child: const Text('打开'),
            ),
          ),
        ),
      ),
    );
    await t.pumpAndSettle();
    return f;
  }

  Future<void> tap(WidgetTester t, String text) async {
    final finder = find.text(text).last;
    await t.ensureVisible(finder);
    await t.tap(finder);
    await t.pumpAndSettle();
  }

  testWidgets(
    'cache cancellation preserves data and reopening resets the option',
    (t) async {
      final f = await mount(t);
      await tap(t, '打开');
      expect(f.cacheCalls, 0);
      expect(find.textContaining('1.2 GB'), findsOneWidget);
      final checkbox = find.byKey(const ValueKey('cache-history-option'));
      expect(t.getSize(checkbox).height, greaterThanOrEqualTo(48));
      await t.tap(checkbox);
      await t.pumpAndSettle();
      expect(f.container.read(cacheCleanupProvider).includeHistory, isTrue);
      await tap(t, '取消');
      await tap(t, '打开');
      expect(f.container.read(cacheCleanupProvider).includeHistory, isFalse);
      expect(f.history.browsing, hasLength(1));
      expect(f.cacheCalls, 0);
    },
  );
  testWidgets(
    'unknown usage is explicit and default cleanup preserves browsing',
    (t) async {
      final f = await mount(t);
      f.cacheBytes = null;
      await tap(t, '打开');
      expect(find.textContaining('大小尚未获取'), findsOneWidget);
      expect(find.textContaining('1.2 GB'), findsNothing);
      await tap(t, '清除缓存');
      expect(find.text('图片缓存已清除'), findsOneWidget);
      expect(f.history.clears, 0);
      expect(f.cacheCalls, 1);
    },
  );
  testWidgets(
    'partial history failure shows retry and does not repeat cleared cache',
    (t) async {
      final f = await mount(t);
      f.history.fail = true;
      await tap(t, '打开');
      await t.tap(find.byKey(const ValueKey('cache-history-option')));
      await t.pumpAndSettle();
      await tap(t, '清除缓存');
      expect(find.text('图片缓存已清除，浏览历史未完成清除，请重试'), findsOneWidget);
      f.history.fail = false;
      await tap(t, '重试');
      expect(find.text('图片缓存与浏览历史已清除'), findsOneWidget);
      expect(f.cacheCalls, 1);
      expect(f.history.searches, hasLength(1));
    },
  );
  testWidgets(
    'pending cleanup blocks back and account change expires confirmation',
    (t) async {
      final f = await mount(t);
      f.cacheGate = Completer();
      await tap(t, '打开');
      await tap(t, '清除缓存');
      await t.binding.handlePopRoute();
      await t.pumpAndSettle();
      expect(find.byType(CacheCleanupDialog), findsOneWidget);
      f.container.read(dialogAccountProvider.notifier).change();
      await t.pumpAndSettle();
      expect(find.text('账号或存储已变化，请关闭后重新确认'), findsOneWidget);
      f.cacheGate!.complete();
      await t.pumpAndSettle();
      expect(find.text('图片缓存已清除'), findsNothing);
      await tap(t, '关闭');
    },
  );
  testWidgets(
    'release opens full notes locally and launcher failure retries once',
    (t) async {
      final f = await mount(
        t,
        update: true,
        release: dialogRelease(notes: '第一行\n第二行\n第三行\n完整第四行'),
      );
      f.launchResult = false;
      await tap(t, '打开');
      expect(
        find.textContaining('Pixivo 0.3.0 · 18.6 MB · 2026.12.01'),
        findsOneWidget,
      );
      await tap(t, '查看完整更新日志');
      expect(find.textContaining('完整第四行'), findsOneWidget);
      expect(f.links, isEmpty);
      await t.tap(find.byTooltip('关闭'));
      await t.pumpAndSettle();
      await tap(t, '立即更新');
      expect(find.text('无法打开页面，请重试'), findsOneWidget);
      expect(f.links.single, dialogRelease().url);
      f.launchResult = true;
      await tap(t, '重试');
      expect(f.links, hasLength(2));
      expect(find.byType(ReleaseUpdateDialog), findsNothing);
    },
  );
  testWidgets(
    'pending launch deduplicates and late return after dismissal is harmless',
    (t) async {
      final f = await mount(t, update: true);
      f.launchGate = Completer();
      await tap(t, '打开');
      await tap(t, '立即更新');
      await tap(t, '立即更新');
      expect(f.links, hasLength(1));
      await tap(t, '稍后再说');
      f.launchGate!.complete(false);
      await t.pumpAndSettle();
      expect(find.byType(ReleaseUpdateDialog), findsNothing);
      expect(t.takeException(), isNull);
    },
  );
  testWidgets(
    'untrusted release never launches and missing metadata stays absent',
    (t) async {
      final f = await mount(
        t,
        update: true,
        release: AppRelease(
          tag: 'v0.3.0',
          version: const ReleaseVersion(0, 3, 0),
          notes: '',
          url: Uri.https('evil.example.invalid', '/release'),
        ),
      );
      await tap(t, '打开');
      expect(find.text('此版本未提供更新说明'), findsOneWidget);
      expect(find.text('Pixivo 0.3.0'), findsOneWidget);
      expect(find.textContaining('18.6'), findsNothing);
      await tap(t, '立即更新');
      expect(f.links, isEmpty);
      expect(find.text('无法打开页面，请重试'), findsOneWidget);
    },
  );
  for (final update in [false, true]) {
    testWidgets(
      'narrow dark large text dialog remains scrollable: update=$update',
      (t) async {
        await mount(t, update: update, large: true);
        await tap(t, '打开');
        final confirm = find.byKey(
          ValueKey(update ? 'release-confirm' : 'cache-confirm'),
        );
        await t.ensureVisible(confirm);
        await t.pumpAndSettle();
        expect(confirm.hitTestable(), findsOneWidget);
        expect(t.getSize(confirm).height, greaterThanOrEqualTo(48));
        await tap(t, update ? '稍后再说' : '取消');
        expect(t.takeException(), isNull);
      },
    );
  }
  testWidgets('moderate text scaling expands release notes without overflow', (
    t,
  ) async {
    await mount(t, update: true, scale: 1.25);
    await tap(t, '打开');
    expect(t.takeException(), isNull);
    await tap(t, '稍后再说');
  });
  testWidgets(
    'separate snapshot cleanup remains confirmed and preserves other stores',
    (t) async {
      final f = SystemDialogFixture();
      addTearDown(f.dispose);
      await t.pumpWidget(
        f.app(home: const Scaffold(body: StorageCacheSheet())),
      );
      await t.pumpAndSettle();
      await t.tap(find.byKey(const ValueKey('clear-snapshots')));
      await t.pumpAndSettle();
      await tap(t, '取消');
      expect(f.history.snapshotClears, 0);
      await t.tap(find.byKey(const ValueKey('clear-snapshots')));
      await t.pumpAndSettle();
      await tap(t, '清除');
      expect(f.history.snapshotClears, 1);
      expect(f.cacheCalls, 0);
      expect(f.history.browsing, hasLength(1));
      expect(f.history.searches, hasLength(1));
      expect(f.storage.files.deleted, isEmpty);
    },
  );
  testWidgets(
    'explicit check only presents a dialog for a known newer version',
    (t) async {
      final f = SystemDialogFixture();
      addTearDown(f.dispose);
      await t.pumpWidget(f.app(home: const UpdatePage()));
      await t.pumpAndSettle();
      expect(f.releases.calls, 0);
      Future<void> check() async {
        await t.tap(find.widgetWithText(FilledButton, '检查更新'));
        await t.pumpAndSettle();
      }

      f.releases.value = null;
      await check();
      expect(find.byType(ReleaseUpdateDialog), findsNothing);
      f.releases.value = AppRelease(
        tag: 'v0.1.0',
        version: const ReleaseVersion(0, 1, 0),
        url: Uri.https('github.com', '/banxxx/pixivo/releases/tag/v0.1.0'),
        notes: '旧版',
      );
      await check();
      expect(find.byType(ReleaseUpdateDialog), findsNothing);
      f.releases.value = dialogRelease();
      await check();
      expect(find.byType(ReleaseUpdateDialog), findsOneWidget);
      await tap(t, '稍后再说');
      expect(find.byType(UpdatePage), findsOneWidget);
      expect(f.releases.calls, 3);
    },
  );
}

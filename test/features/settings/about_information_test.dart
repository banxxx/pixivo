import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/features/settings/data/bundled_app_licenses.dart';
import 'package:pixivo/features/settings/domain/app_license.dart';
import 'package:pixivo/features/settings/presentation/licenses_page.dart';

import '../../support/feedback_fakes.dart';
import '../../support/image_loading.dart';
import '../../support/settings_flow.dart';

import 'package:pixivo/app/router.dart';

void main() {
  Future<FeedbackFixture> mount(
    WidgetTester tester, {
    String path = '/settings/about',
    FeedbackFixture? fixture,
    double scale = 1,
  }) async {
    final f = fixture ?? FeedbackFixture();
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = scale > 1
        ? const Size(320, 568)
        : const Size(390, 844);
    tester.platformDispatcher.textScaleFactorTestValue = scale;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    addTearDown(f.dispose);
    await tester.pumpWidget(f.app(path: path, dark: scale > 1));
    await settleImageWidgets(tester);
    return f;
  }

  Future<void> tap(WidgetTester t, String text) async {
    await t.ensureVisible(find.text(text).last);
    await t.pumpAndSettle();
    await t.tap(find.text(text).last);
    await settleImageWidgets(t);
  }

  testWidgets(
    'about uses actual version and internal documents preserve return source',
    (tester) async {
      final f = await mount(tester);
      expect(find.text('1.0.0 (1)'), findsOneWidget);
      expect(find.text('有新版本'), findsNothing);
      expect(f.links, isEmpty);
      await tap(tester, '隐私说明');
      expect(find.text('开发版隐私说明；正式政策将于发布前确认。'), findsOneWidget);
      expect(find.text('了解数据的使用与管理方式'), findsOneWidget);
      await tester.tap(find.byTooltip('返回'));
      await settleImageWidgets(tester);
      expect(find.text('关于 Pixivo'), findsOneWidget);
      await tap(tester, '使用说明');
      expect(find.textContaining('此页为开发版使用说明'), findsOneWidget);
      expect(f.links, isEmpty);
    },
  );
  testWidgets(
    'project opens the approved public URL and reports launcher failure',
    (tester) async {
      final f = await mount(tester);
      f.launchResult = false;
      await tap(tester, '项目主页');
      expect(f.links.single.toString(), 'https://github.com/banxxx/pixivo');
      expect(find.text('无法打开页面，请重试'), findsOneWidget);
    },
  );
  testWidgets('licenses are grouped and full bundled notice has return path', (
    tester,
  ) async {
    final f = await mount(tester);
    await tap(tester, '开源许可');
    expect(find.byKey(const ValueKey('licenses-framework')), findsOneWidget);
    await tap(tester, 'Flutter');
    expect(find.byType(LicenseNoticePage), findsOneWidget);
    expect(find.text('Synthetic license notice for Flutter.'), findsOneWidget);
    await tester.tap(find.byTooltip('返回'));
    await settleImageWidgets(tester);
    expect(find.byType(LicensesPage), findsOneWidget);
    expect(f.links, isEmpty);
  });
  testWidgets(
    'licenses show loading, failure, retry and empty result truthfully',
    (tester) async {
      final f = FeedbackFixture();
      f.licenses.pending = Completer<List<AppLicense>>();
      await mount(tester, path: '/settings/licenses', fixture: f);
      expect(find.text('正在读取许可…'), findsOneWidget);
      f.licenses.pending!.completeError(StateError('synthetic'));
      await settleImageWidgets(tester);
      expect(find.text('许可读取失败，请重试。'), findsOneWidget);
      f.licenses.pending = null;
      f.licenses.items = [];
      await tap(tester, '重试');
      expect(find.text('当前安装包没有可用的许可条目。'), findsOneWidget);
    },
  );
  testWidgets('missing bundled notice is not replaced by fabricated license', (
    tester,
  ) async {
    final f = FeedbackFixture();
    f.licenses.items = [AppLicense(name: 'Synthetic package')];
    await mount(tester, path: '/settings/licenses', fixture: f);
    await tap(tester, 'Synthetic package');
    expect(find.text('当前安装包未提供此项目的许可正文。'), findsOneWidget);
  });
  for (final path in ['about', 'licenses', 'privacy', 'terms']) {
    testWidgets('$path reflows in narrow dark large text', (tester) async {
      await mount(tester, path: '/settings/$path', scale: 2);
      await tester.drag(
        find.byKey(const ValueKey('information-scroll')),
        const Offset(0, -450),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  }
  testWidgets('production routes expose feedback, licenses and legal pages', (
    tester,
  ) async {
    final c = await mountSettingsApp(tester);
    final router = c.read(appRouterProvider);
    for (final path in ['feedback', 'licenses', 'privacy', 'terms']) {
      router.go('/settings/$path');
      await settleImageWidgets(tester);
      expect(find.byKey(const ValueKey('information-heading')), findsOneWidget);
      expect(tester.takeException(), isNull);
    }
  });
  test(
    'registry groups duplicate notices, SDK notices and remaining packages',
    () async {
      final r = BundledAppLicenseReader(
        entries: () => Stream.fromIterable([
          const LicenseEntryWithLineBreaks(['flutter'], 'Synthetic SDK notice'),
          const LicenseEntryWithLineBreaks([
            'dio',
            'another_package',
          ], 'Synthetic shared notice'),
          const LicenseEntryWithLineBreaks(['dio'], 'Synthetic shared notice'),
        ]),
      );
      final licenses = await r.read();
      expect(licenses.first.name, 'Flutter');
      expect(
        licenses.singleWhere((l) => l.name == 'flutter_localizations').notices,
        ['Synthetic SDK notice'],
      );
      expect(licenses.singleWhere((l) => l.name == 'dio').notices.length, 1);
      expect(licenses.last.name, 'another_package');
      expect(licenses.singleWhere((l) => l.name == 'html').notices, isEmpty);
      expect(
        await BundledAppLicenseReader(entries: () => const Stream.empty())
            .read(),
        isEmpty,
      );
    },
  );
  test('displayed dependency versions match committed public lock file', () {
    // Public dependency metadata only; no runtime configuration or credentials.
    final lock = File('pubspec.lock').readAsStringSync();
    for (final m in featuredLicenseMetadata.where(
      (m) => m.version != 'SDK' && m.name != 'Flutter',
    )) {
      final block = RegExp(
        '^  ${RegExp.escape(m.name)}:\\n([\\s\\S]*?)(?=^  [a-z]|^sdks:)',
        multiLine: true,
      ).firstMatch(lock.replaceAll('\r\n', '\n'))!.group(1)!;
      expect(block, contains('version: "${m.version}"'), reason: m.name);
    }
  });
  test(
    'localization keys are unique before JSON generation can hide collisions',
    () {
      final arb = File('lib/l10n/app_zh.arb').readAsStringSync();
      final keys = RegExp(
        r'^  "([^"]+)":',
        multiLine: true,
      ).allMatches(arb).map((m) => m.group(1)!).toList();
      expect(keys.toSet().length, keys.length);
    },
  );
}

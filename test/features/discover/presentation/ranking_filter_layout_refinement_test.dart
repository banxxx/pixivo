import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/features/novels/domain/novel.dart';
import 'package:pixivo/features/settings/domain/app_preferences.dart';

import '../../../support/image_loading.dart';
import '../../../support/rankings_fakes.dart';

void main() {
  testWidgets('ranking filter matches D4 bounds and remains reachable', (
    tester,
  ) async {
    await _loadFonts(tester);
    final geometry = <String, Object>{};
    final boundary = GlobalKey();
    Finder key(String value) => find.byKey(ValueKey(value));
    Future<void> tap(String value) async {
      await tester.ensureVisible(key(value));
      await tester.tap(key(value));
      await settleImageWidgets(tester);
    }

    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    tester.view.padding = const FakeViewPadding(top: 44, bottom: 34);
    tester.view.viewPadding = const FakeViewPadding(top: 44, bottom: 34);
    addTearDown(tester.view.reset);
    final referenceFixture = RankingsFixture();
    addTearDown(referenceFixture.dispose);
    referenceFixture.go('/rankings');
    await tester.pumpWidget(referenceFixture.app(captureKey: boundary));
    await settleImageWidgets(tester);
    await tap('ranking-date');
    await tap('ranking-date-input-toggle');
    await tester.enterText(key('ranking-date-input'), '2026-11-30');
    await tap('ranking-date-input-toggle');
    await tap('ranking-date-apply');
    await tap('ranking-filter');

    final referenceSheet = tester.getRect(key('ranking-filter-sheet'));
    final referenceApply = tester.getRect(key('ranking-filter-apply'));
    final referenceBody = tester.getRect(key('ranking-filter-body'));
    final referenceDate = tester.getRect(key('ranking-filter-date'));
    final referenceToday = tester.getRect(key('ranking-filter-today'));
    final referenceYesterday = tester.getRect(key('ranking-filter-yesterday'));
    final referenceAi = tester.getRect(key('ranking-filter-ai'));
    expect(referenceSheet.top, closeTo(340, 0.5));
    expect(referenceSheet.height, closeTo(504, 0.5));
    expect(referenceApply.top, closeTo(762, 0.5));
    expect(referenceDate.top, greaterThanOrEqualTo(referenceBody.top));
    expect(referenceDate.bottom, lessThanOrEqualTo(referenceBody.bottom));
    for (final rect in [referenceToday, referenceYesterday, referenceAi]) {
      expect(rect.top, greaterThanOrEqualTo(referenceBody.top));
      expect(rect.bottom, lessThanOrEqualTo(referenceBody.bottom));
    }
    expect(referenceToday.height, greaterThanOrEqualTo(48));
    expect(referenceYesterday.height, greaterThanOrEqualTo(48));
    expect(key('ranking-filter-today'), findsOneWidget);
    expect(key('ranking-filter-yesterday'), findsOneWidget);
    expect(key('ranking-filter-ai'), findsOneWidget);
    await _capture(
      tester,
      boundary,
      geometry,
      'reference390Light',
      'ranking-filter-layout-refinement-app-D4-reference',
    );

    await tap('ranking-filter-latest');
    expect(
      tester.widget<TextFormField>(key('ranking-filter-date')).controller!.text,
      isEmpty,
    );
    await tester.enterText(key('ranking-filter-date'), '2026-11-30');
    await tap('ranking-filter-type-RankingType.novels');
    await tap('ranking-filter-period-RankingMode.week');
    await tap('ranking-filter-category-RankingCategory.newcomer');
    await tap('ranking-filter-apply');
    expect(
      referenceFixture.novels.queries.single.ranking,
      NovelRanking.weekRookie,
    );
    expect(referenceFixture.novels.queries.single.date, '2026-11-30');
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
    tester.view.physicalSize = const Size(320, 568);
    tester.view.padding = const FakeViewPadding(top: 44, bottom: 34);
    tester.view.viewPadding = const FakeViewPadding(top: 44, bottom: 34);
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final compactFixture = RankingsFixture();
    compactFixture.preferences.value = const AppPreferences(
      appearance: AppAppearance.dark,
    );
    addTearDown(compactFixture.dispose);
    compactFixture.go('/rankings');
    await tester.pumpWidget(compactFixture.app(captureKey: boundary));
    await settleImageWidgets(tester);
    await tap('ranking-filter');
    final compactSheet = tester.getRect(key('ranking-filter-sheet'));
    final compactApply = tester.getRect(key('ranking-filter-apply'));
    expect(compactSheet.top, greaterThanOrEqualTo(44));
    expect(compactApply.top, greaterThanOrEqualTo(compactSheet.top));
    expect(compactApply.bottom, lessThanOrEqualTo(568));
    await _capture(
      tester,
      boundary,
      geometry,
      'compact320DarkLarge',
      'ranking-filter-layout-refinement-app-D4-compact-dark-large',
    );

    tester.view.viewInsets = const FakeViewPadding(bottom: 240);
    tester.view.padding = const FakeViewPadding(top: 44);
    await tester.pumpAndSettle();
    final keyboardSheet = tester.getRect(key('ranking-filter-sheet'));
    final keyboardApply = tester.getRect(key('ranking-filter-apply'));
    expect(keyboardApply.bottom, lessThanOrEqualTo(328.5));
    geometry['compact320DarkLargeKeyboard'] = {
      'viewport': [
        tester.view.physicalSize.width,
        tester.view.physicalSize.height,
      ],
      'keyboardInset': 240,
      'sheet': [
        keyboardSheet.left,
        keyboardSheet.top,
        keyboardSheet.width,
        keyboardSheet.height,
      ],
      'applyButton': [
        keyboardApply.left,
        keyboardApply.top,
        keyboardApply.width,
        keyboardApply.height,
      ],
    };
    await tester.runAsync(
      () => File(
        '../artifacts/ui-implementation/ranking-filter-layout-refinement-geometry.json',
      ).writeAsString(const JsonEncoder.withIndent('  ').convert(geometry)),
    );
    await tester.ensureVisible(key('ranking-filter-date'));
    await tester.tap(key('ranking-filter-date'));
    await tester.enterText(key('ranking-filter-date'), '2026-11-30');
    await tap('ranking-filter-type-RankingType.novels');
    await tap('ranking-filter-period-RankingMode.week');
    await tap('ranking-filter-category-RankingCategory.newcomer');
    await tap('ranking-filter-apply');
    expect(
      compactFixture.novels.queries.single.ranking,
      NovelRanking.weekRookie,
    );
    expect(compactFixture.novels.queries.single.date, '2026-11-30');
    expect(tester.takeException(), isNull);
  });
}

Future<void> _loadFonts(WidgetTester tester) async {
  await tester.runAsync(() async {
    for (final font in {
      'Noto Sans SC': 'assets/fonts/NotoSansSC.ttf',
      'Noto Sans JP': 'assets/fonts/NotoSansJP.ttf',
      'Inter': 'assets/fonts/Inter.ttf',
      'MaterialIcons': 'E:/Flutter/flutter_windows_3.50.1-stable/flutter/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
    }.entries) {
      final bytes = await File(font.value).readAsBytes();
      await (FontLoader(
        font.key,
      )..addFont(Future.value(ByteData.sublistView(bytes)))).load();
    }
  });
}

Future<void> _capture(
  WidgetTester tester,
  GlobalKey boundary,
  Map<String, Object> geometry,
  String state,
  String imageName,
) async {
  final sheet = tester.getRect(
    find.byKey(const ValueKey('ranking-filter-sheet')),
  );
  final apply = tester.getRect(
    find.byKey(const ValueKey('ranking-filter-apply')),
  );
  List<double> rect(Finder finder) {
    final value = tester.getRect(finder);
    return [value.left, value.top, value.width, value.height];
  }

  geometry[state] = {
    'viewport': [
      tester.view.physicalSize.width,
      tester.view.physicalSize.height,
    ],
    'sheet': [sheet.left, sheet.top, sheet.width, sheet.height],
    'applyButton': [apply.left, apply.top, apply.width, apply.height],
    'dateField': rect(find.byKey(const ValueKey('ranking-filter-date'))),
    'todayButton': rect(find.byKey(const ValueKey('ranking-filter-today'))),
    'yesterdayButton': rect(
      find.byKey(const ValueKey('ranking-filter-yesterday')),
    ),
    'aiSwitch': rect(find.byKey(const ValueKey('ranking-filter-ai'))),
  };
  await tester.runAsync(() async {
    final directory = Directory('../artifacts/ui-implementation');
    await directory.create(recursive: true);
    await File(
      '../artifacts/ui-implementation/ranking-filter-layout-refinement-geometry.json',
    ).writeAsString(const JsonEncoder.withIndent('  ').convert(geometry));
    final frame =
        await (boundary.currentContext!.findRenderObject()!
                as RenderRepaintBoundary)
            .toImage(pixelRatio: 1);
    try {
      final bytes = await frame.toByteData(format: ui.ImageByteFormat.png);
      await File('../artifacts/ui-implementation/$imageName.png')
          .writeAsBytes(bytes!.buffer.asUint8List());
    } finally {
      frame.dispose();
    }
  });
}

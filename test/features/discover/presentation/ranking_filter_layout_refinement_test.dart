import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/features/novels/domain/novel.dart';
import 'package:pixivo/features/settings/domain/app_preferences.dart';
import 'package:pixivo/shared/widgets/app_chip_label.dart';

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
    final referenceFixture = RankingsFixture(
      clock: () => DateTime.utc(2026, 11, 30, 3),
    );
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
    Rect pill(String id) => tester.getRect(
      find.descendant(
        of: key('ranking-filter-$id'),
        matching: find.byType(AppChipLabel),
      ),
    );
    expect(
      pill('type-RankingType.artworks'),
      const Rect.fromLTWH(16, 448, 46, 24),
    );
    expect(
      pill('period-RankingMode.day'),
      const Rect.fromLTWH(16, 510, 46, 24),
    );
    expect(
      pill('category-RankingCategory.general'),
      const Rect.fromLTWH(16, 572, 46, 24),
    );
    expect(referenceDate, const Rect.fromLTWH(16, 631, 258, 38));
    expect(
      tester.getRect(key('ranking-filter-calendar')),
      const Rect.fromLTWH(26, 643, 14, 14),
    );
    expect(find.text('2026.11.30'), findsOneWidget);
    expect(referenceAi.center, const Offset(352, 698));
    expect(
      tester.getSize(key('ranking-filter-picker')).height,
      greaterThanOrEqualTo(48),
    );
    for (final id in [
      'type-RankingType.artworks',
      'period-RankingMode.day',
      'category-RankingCategory.general',
    ]) {
      final size = tester.getSize(key('ranking-filter-$id'));
      expect(size.shortestSide, greaterThanOrEqualTo(48));
    }
    expect(
      pill('category-RankingCategory.newcomer'),
      const Rect.fromLTWH(246, 572, 46, 24),
    );
    expect(find.text('排行榜每天 12:00 更新（JST）'), findsOneWidget);
    expect(
      tester.getRect(key('ranking-filter-note')),
      const Rect.fromLTWH(16, 726, 358, 20),
    );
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

    await tap('ranking-filter-date');
    await tap('ranking-date-input-toggle');
    await tap('ranking-filter-latest');
    expect(
      find.descendant(
        of: key('ranking-filter-date'),
        matching: find.text('最新榜单'),
      ),
      findsOneWidget,
    );
    await tap('ranking-filter-yesterday');
    expect(find.text('2026.11.29'), findsOneWidget);
    await tap('ranking-filter-date');
    await tap('ranking-day-2026-11-30');
    await tap('ranking-date-apply');
    expect(find.text('2026.11.30'), findsOneWidget);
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
    tester.view.viewInsets = const FakeViewPadding();
    tester.view.padding = const FakeViewPadding(top: 44, bottom: 34);
    await tester.pumpAndSettle();
    await tap('ranking-filter-date');
    await tap('ranking-date-input-toggle');
    await tester.enterText(key('ranking-date-input'), '2026-11-30');
    await tap('ranking-date-apply');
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
    'calendar': rect(find.byKey(const ValueKey('ranking-filter-calendar'))),
    'note': rect(find.byKey(const ValueKey('ranking-filter-note'))),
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

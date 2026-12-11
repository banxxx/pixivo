import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/app/theme/app_theme.dart';
import 'package:pixivo/app/widgets/app_shell.dart';
import 'package:pixivo/l10n/generated/app_localizations.dart';
import 'package:pixivo/shared/theme/app_glyph_paths.dart';
import 'package:pixivo/shared/widgets/app_glyph.dart';

import '../support/icon_system_catalog.dart';

Widget iconHost(Widget child, {IconThemeData? icons}) => MaterialApp(
  theme: AppTheme.light,
  home: Center(
    child: IconTheme(data: icons ?? const IconThemeData(), child: child),
  ),
);

Future<List<int>> pixels(
  WidgetTester t, {
  Size slot = const Size(24, 24),
  AppGlyph glyph = AppGlyph.playFilled,
  Color? color = Colors.black,
  IconThemeData? icons,
}) async {
  final key = GlobalKey();
  await t.pumpWidget(
    iconHost(
      RepaintBoundary(
        key: key,
        child: SizedBox(
          width: slot.width,
          height: slot.height,
          child: AppGlyphIcon(glyph, size: 24, color: color),
        ),
      ),
      icons: icons,
    ),
  );
  await t.pump();
  return (await t.runAsync(() async {
    final image =
        await (key.currentContext!.findRenderObject() as RenderRepaintBoundary)
            .toImage();
    try {
      return (await image.toByteData(format: ui.ImageByteFormat.rawRgba))!
          .buffer
          .asUint8List()
          .toList();
    } finally {
      image.dispose();
    }
  }))!;
}

void main() {
  test(
    'all 33 current masters resolve to distinct bounded production paths',
    () {
      expect(iconSystemCatalog.length, 33);
      expect(iconSystemCatalog.map((e) => e.node).toSet().length, 33);
      expect(iconSystemCatalog.map((e) => e.glyph).toSet().length, 33);
      for (final entry in iconSystemCatalog) {
        final path = appGlyphPaths[entry.glyph]!;
        final bounds = path.getBounds();
        expect(bounds.isEmpty, false, reason: entry.node);
        expect(bounds.left, greaterThanOrEqualTo(0));
        expect(bounds.top, greaterThanOrEqualTo(0));
        expect(bounds.right, lessThanOrEqualTo(672));
        expect(bounds.bottom, lessThanOrEqualTo(672));
      }
    },
  );
  test(
    'A1 outline and filled heart retain shared exterior and different interior',
    () {
      final empty = appGlyphPaths[AppGlyph.heartOutline]!;
      final saved = appGlyphPaths[AppGlyph.heartFilled]!;
      expect(empty.getBounds(), saved.getBounds());
      expect(empty.contains(const Offset(336, 336)), false);
      expect(saved.contains(const Offset(336, 336)), true);
      expect(empty.fillType, PathFillType.evenOdd);
    },
  );
  for (final slot in [const Size(48, 24), const Size(24, 48)]) {
    testWidgets(
      'non-square $slot keeps square glyph centered without stretching',
      (t) async {
        final square = await pixels(t);
        final actual = await pixels(t, slot: slot);
        final dx = ((slot.width - 24) / 2).toInt();
        final dy = ((slot.height - 24) / 2).toInt();
        for (var y = 0; y < slot.height; y++) {
          for (var x = 0; x < slot.width; x++) {
            final index = (y * slot.width.toInt() + x) * 4;
            if (x >= dx && x < dx + 24 && y >= dy && y < dy + 24) {
              final source = ((y - dy) * 24 + x - dx) * 4;
              expect(
                actual.sublist(index, index + 4),
                square.sublist(source, source + 4),
              );
            } else {
              expect(actual[index + 3], 0);
            }
          }
        }
      },
    );
  }
  testWidgets('icon theme opacity multiplies explicit tint alpha', (t) async {
    final data = await pixels(
      t,
      color: const Color(0x80FF0000),
      icons: const IconThemeData(opacity: .25),
    );
    final alpha = [for (var i = 3; i < data.length; i += 4) data[i]];
    expect(alpha.reduce((a, b) => a > b ? a : b), 32);
  });
  testWidgets('inherited tint and zero opacity follow the host icon theme', (
    t,
  ) async {
    final visible = await pixels(
      t,
      color: null,
      icons: const IconThemeData(color: Colors.green, opacity: .5),
    );
    final alpha = [for (var i = 3; i < visible.length; i += 4) visible[i]];
    expect(alpha.reduce((a, b) => a > b ? a : b), 128);
    final hidden = await pixels(t, icons: const IconThemeData(opacity: 0));
    expect(
      [for (var i = 3; i < hidden.length; i += 4) hidden[i]]
          .every((v) => v == 0),
      true,
    );
  });
  testWidgets(
    'glyph and tint changes repaint while preserving the visual slot',
    (t) async {
      final first = await pixels(t, glyph: AppGlyph.playFilled);
      final paused = await pixels(t, glyph: AppGlyph.pauseFilled);
      final tinted = await pixels(
        t,
        glyph: AppGlyph.pauseFilled,
        color: Colors.red,
      );
      expect(paused, isNot(first));
      expect(tinted, isNot(paused));
      expect(tinted.length, first.length);
    },
  );
  testWidgets(
    'decorative glyph preserves its parent button action and label once',
    (t) async {
      final semantics = t.ensureSemantics();
      try {
        var taps = 0;
        await t.pumpWidget(
          iconHost(
            IconButton(
              key: const ValueKey('action'),
              tooltip: 'Synthetic play',
              onPressed: () => taps++,
              icon: const AppGlyphIcon(AppGlyph.playFilled),
            ),
          ),
        );
        expect(find.byTooltip('Synthetic play'), findsOneWidget);
        expect(
          t.getSemantics(find.byKey(const ValueKey('action'))),
          matchesSemantics(
            tooltip: 'Synthetic play',
            isButton: true,
            hasEnabledState: true,
            isEnabled: true,
            isFocusable: true,
            hasTapAction: true,
            hasFocusAction: true,
          ),
        );
        await t.tap(find.byKey(const ValueKey('action')));
        expect(taps, 1);
      } finally {
        semantics.dispose();
      }
    },
  );
  testWidgets(
    'main navigation keeps outline and fill pairs with selected semantics',
    (t) async {
      final semantics = t.ensureSemantics();
      try {
        final router = GoRouter(
          routes: [
            StatefulShellRoute.indexedStack(
              builder: (_, _, shell) => AppShell(navigationShell: shell),
              branches: [
                for (final route in ['/', '/discover', '/profile'])
                  StatefulShellBranch(
                    routes: [
                      GoRoute(
                        path: route,
                        builder: (_, _) => const SizedBox.shrink(),
                      ),
                    ],
                  ),
              ],
            ),
          ],
        );
        addTearDown(router.dispose);
        await t.pumpWidget(
          MaterialApp.router(
            routerConfig: router,
            theme: AppTheme.light,
            localizationsDelegates: const [
              AppLocalizations.delegate,
              ...GlobalMaterialLocalizations.delegates,
            ],
            supportedLocales: AppLocalizations.supportedLocales,
            locale: const Locale('zh', 'CN'),
          ),
        );
        await t.pumpAndSettle();
        const pairs = [
          (AppGlyph.home, AppGlyph.homeFilled),
          (AppGlyph.discover, AppGlyph.discoverFilled),
          (AppGlyph.profile, AppGlyph.profileFilled),
        ];
        for (var selected = 0; selected < 3; selected++) {
          await t.tap(find.byKey(ValueKey('main-navigation-$selected')));
          await t.pumpAndSettle();
          for (var i = 0; i < 3; i++) {
            final item = find.byKey(ValueKey('main-navigation-$i'));
            final icon = t.widget<AppGlyphIcon>(
              find.descendant(of: item, matching: find.byType(AppGlyphIcon)),
            );
            expect(icon.glyph, i == selected ? pairs[i].$2 : pairs[i].$1);
            expect(
              t
                      .getSemantics(item)
                      .getSemanticsData()
                      .flagsCollection
                      .isSelected ==
                  ui.Tristate.isTrue,
              i == selected,
            );
          }
        }
        expect(t.takeException(), isNull);
      } finally {
        semantics.dispose();
      }
    },
  );
}

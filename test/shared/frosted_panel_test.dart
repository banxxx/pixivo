import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/app/theme/app_theme.dart';
import 'package:pixivo/shared/widgets/app_surface.dart';
import 'package:pixivo/shared/widgets/app_surface_shadow.dart';

void main() {
  for (final emphasized in [false, true]) {
    final role = emphasized ? 'hero' : 'group';
    testWidgets('light $role panel uses the diffuse outer shadow', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.build(brightness: Brightness.light),
          home: Center(
            child: AppSurface.frosted(
              emphasized: emphasized,
              child: const SizedBox(width: 350, height: 160),
            ),
          ),
        ),
      );
      final shadow = tester
          .widgetList<DecoratedBox>(find.byType(DecoratedBox))
          .map((box) => box.decoration)
          .whereType<AppSurfaceShadow>()
          .single;
      expect(
        shadow.color,
        emphasized ? const Color(0x0629313D) : const Color(0x0529313D),
      );
      expect(shadow.dy, emphasized ? 3 : 2);
      expect(shadow.blur, emphasized ? 20 : 16);
    });
  }

  for (final brightness in Brightness.values) {
    testWidgets('flat ${brightness.name} panel has a uniform interior', (
      tester,
    ) async {
      final theme = AppTheme.build(brightness: brightness);
      final key = GlobalKey();
      await tester.pumpWidget(
        MaterialApp(
          theme: theme,
          home: Center(
            child: RepaintBoundary(
              key: key,
              child: ColoredBox(
                color: theme.colorScheme.surface,
                child: const Padding(
                  padding: EdgeInsets.all(18),
                  child: AppSurface.frosted(
                    child: SizedBox(width: 350, height: 208),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(BackdropFilter), findsOneWidget);
      final boundary =
          key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final colors = await tester.runAsync(() async {
        final image = await boundary.toImage();
        try {
          final raw = (await image.toByteData())!;
          // Same 322 x 180 sample as the original diagnosis, clear of the rim.
          return <int>{
            for (var y = 32; y < image.height - 32; y++)
              for (var x = 32; x < image.width - 32; x++)
                raw.getUint32((y * image.width + x) * 4),
          };
        } finally {
          image.dispose();
        }
      });
      expect(colors, hasLength(1));
    });
  }
}

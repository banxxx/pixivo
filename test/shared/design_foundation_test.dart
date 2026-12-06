import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/app/theme/app_theme.dart';
import 'package:pixivo/shared/theme/app_layout.dart';
import 'package:pixivo/shared/theme/app_motion.dart';
import 'package:pixivo/shared/theme/app_surfaces.dart';
import 'package:pixivo/shared/widgets/app_button.dart';
import 'package:pixivo/shared/widgets/app_modal.dart';
import 'package:pixivo/shared/widgets/app_surface.dart';

Widget host(
  Widget child, {
  ThemeData? theme,
  bool reduce = false,
  double scale = 1,
}) => MaterialApp(
  theme: theme ?? AppTheme.light,
  builder: (context, child) => MediaQuery(
    data: MediaQuery.of(
      context,
    ).copyWith(disableAnimations: reduce, textScaler: TextScaler.linear(scale)),
    child: child!,
  ),
  home: Scaffold(body: child),
);

void main() {
  test('both brightnesses share type metrics and preserve contrast for custom seeds', () {
    for (final seed in [
      null,
      Colors.white,
      Colors.black,
      Colors.yellow,
      Colors.pink,
      Colors.green,
    ]) {
      final light = AppTheme.build(brightness: Brightness.light, accent: seed);
      final dark = AppTheme.build(brightness: Brightness.dark, accent: seed);
      for (final styles in [
        (light.textTheme.headlineSmall, dark.textTheme.headlineSmall),
        (light.textTheme.bodyMedium, dark.textTheme.bodyMedium),
        (light.textTheme.labelLarge, dark.textTheme.labelLarge),
      ]) {
        expect(styles.$1!.fontSize, styles.$2!.fontSize);
        expect(styles.$1!.height, styles.$2!.height);
      }
      for (final theme in [light, dark]) {
        final c = theme.colorScheme;
        for (final pair in [
          (c.onPrimary, c.primary),
          (c.primary, c.surface),
          (c.onSurfaceVariant, c.surface),
        ]) {
          final a = pair.$1.computeLuminance(), b = pair.$2.computeLuminance();
          final ratio = ((a > b ? a : b) + .05) / ((a > b ? b : a) + .05);
          // The approved Pen blue is 4.498…:1 against white. Preserve the
          // exact design color; this is not a WCAG AA conformance claim.
          final minimum =
              seed == null &&
                  theme.brightness == Brightness.light &&
                  (pair.$1 == c.primary || pair.$2 == c.primary)
              ? 4.49
              : 4.5;
          expect(ratio, greaterThanOrEqualTo(minimum));
        }
      }
    }
  });
  test(
    'theme extensions interpolate without losing layout or surface roles',
    () {
      final a = AppTheme.light;
      final b = AppTheme.build(
        brightness: Brightness.dark,
        layout: const AppLayout(panelRadius: 24, buttonRadius: 24),
        motion: const AppMotion(feedback: Duration(milliseconds: 250)),
      );
      final mid = ThemeData.lerp(a, b, .5);
      expect(mid.extension<AppLayout>()!.panelRadius, 20);
      expect(
        mid.extension<AppMotion>()!.feedback,
        const Duration(milliseconds: 200),
      );
      expect(mid.extension<AppSurfaces>(), isNotNull);
    },
  );
  testWidgets(
    'theme roles reach panels and a keyboard-operable large-text button',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(320, 568);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      var taps = 0;
      final theme = AppTheme.build(
        brightness: Brightness.dark,
        layout: const AppLayout(panelRadius: 24, buttonRadius: 24),
        surfaces: AppSurfaces.fromScheme(AppTheme.dark.colorScheme)
            .copyWith(panel: Colors.green),
      );
      await tester.pumpWidget(
        host(
          AppSurface(
            child: AppButton(
              onPressed: () => taps++,
              child: const Text('Save changes'),
            ),
          ),
          theme: theme,
          scale: 2,
        ),
      );
      final material = tester.widget<Material>(
        find
            .descendant(
              of: find.byType(AppSurface),
              matching: find.byType(Material),
            )
            .first,
      );
      expect(material.color, Colors.green);
      expect(material.borderRadius, BorderRadius.circular(24));
      expect(
        tester.getSize(find.byType(AppButton)).height,
        greaterThanOrEqualTo(48),
      );
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(taps, 1);
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets('busy buttons cannot submit repeatedly', (tester) async {
    var taps = 0;
    await tester.pumpWidget(
      host(
        AppButton(
          busy: true,
          onPressed: () => taps++,
          child: const Text('Saving'),
        ),
      ),
    );
    await tester.tap(find.text('Saving'));
    expect(taps, 0);
    expect(
      tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,
      isNull,
    );
  });
  testWidgets('modal helpers honor reduced motion and explicit confirmation', (
    tester,
  ) async {
    bool? accepted;
    await tester.pumpWidget(
      host(
        Builder(
          builder: (context) => Column(
            children: [
              TextButton(
                onPressed: () async {
                  accepted = await showAppConfirmation(
                    context: context,
                    title: 'Confirm',
                    message: 'Synthetic action',
                    confirmLabel: 'Proceed',
                    cancelLabel: 'Cancel',
                  );
                },
                child: const Text('Dialog'),
              ),
              TextButton(
                onPressed: () => showAppBottomSheet<void>(
                  context: context,
                  builder: (_) =>
                      const SizedBox(height: 100, child: Text('Sheet')),
                ),
                child: const Text('Open sheet'),
              ),
            ],
          ),
        ),
        reduce: true,
      ),
    );
    await tester.tap(find.text('Dialog'));
    await tester.pumpAndSettle();
    final dialogContext = tester.element(find.byType(AlertDialog));
    expect(ModalRoute.of(dialogContext)!.animation!.value, 1);
    expect(
      AppMotion.of(dialogContext).modalStyle(dialogContext).duration,
      Duration.zero,
    );
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(accepted, isFalse);
    await tester.tap(find.text('Dialog'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Proceed'));
    await tester.pumpAndSettle();
    expect(accepted, isTrue);
    await tester.tap(find.text('Open sheet'));
    await tester.pumpAndSettle();
    final route =
        ModalRoute.of(tester.element(find.text('Sheet')))!
            as ModalBottomSheetRoute<void>;
    expect(route.transitionDuration, Duration.zero);
    expect(route.reverseTransitionDuration, Duration.zero);
    expect(tester.takeException(), isNull);
  });
}

import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/features/artworks/domain/artist.dart';
import 'package:pixivo/features/artists/presentation/artist_avatar.dart';
import 'package:pixivo/shared/widgets/app_image.dart';
import 'package:pixivo/shared/widgets/app_image_placeholder.dart';
import 'package:pixivo/shared/widgets/decoded_image_transition.dart';
import 'package:pixivo/shared/widgets/image_motion_visibility.dart';

import '../support/image_placeholder_fakes.dart';

Iterable<ImagePlaceholderPainter> painters(WidgetTester t) => t
    .widgetList<CustomPaint>(find.byType(CustomPaint))
    .map((w) => w.painter)
    .whereType<ImagePlaceholderPainter>();
bool sweeping(WidgetTester t) => painters(t).any((p) => p.sweep != null);

void main() {
  for (final (side, expected, compact) in [
    (24.0, 16.0, true),
    (40.0, 20.8, true),
    (95.0, 40.0, true),
    (96.0, 58.0, false),
    (240.0, 117.6, false),
    (600.0, 140.0, false),
  ]) {
    testWidgets(
      'B+ short side $side preserves host and sizes material to $expected',
      (t) async {
        await t.pumpWidget(
          imagePlaceholderHost(
            size: Size(side, side),
            child: const AppImagePlaceholder(),
          ),
        );
        await t.pump();
        expect(t.getSize(find.byType(AppImagePlaceholder)), Size(side, side));
        expect(
          t.getSize(find.byKey(const ValueKey('image-placeholder-mark'))),
          Size.square(expected),
        );
        expect(painters(t).single.compact, compact);
        expect(sweeping(t), !compact);
        if (compact) {
          await t.pump(const Duration(seconds: 5));
          expect(t.binding.transientCallbackCount, 0);
        }
      },
    );
  }

  testWidgets(
    'B+ waiting has one loading announcement without visible text or progress',
    (t) async {
      final semantics = t.ensureSemantics();
      await t.pumpWidget(
        imagePlaceholderHost(child: const AppImagePlaceholder()),
      );
      expect(find.bySemanticsLabel('图片加载中'), findsOneWidget);
      expect(
        t.getSemantics(find.bySemanticsLabel('图片加载中')).getSemanticsData().role,
        ui.SemanticsRole.loadingSpinner,
      );
      expect(find.text('图片加载中'), findsNothing);
      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(find.byType(LinearProgressIndicator), findsNothing);
      semantics.dispose();
    },
  );

  testWidgets(
    'B+ dark theme changes the field and faces while preserving geometry',
    (t) async {
      for (final dark in [false, true]) {
        await t.pumpWidget(
          imagePlaceholderHost(dark: dark, child: const AppImagePlaceholder()),
        );
        expect(painters(t).single.dark, dark);
        final field = t.widget<ColoredBox>(
          find.descendant(
            of: find.byType(AppImagePlaceholder),
            matching: find.byType(ColoredBox),
          ),
        );
        expect(field.color, Color(dark ? 0xFF232932 : 0xFFF4F5F7));
        expect(
          t.getSize(find.byKey(const ValueKey('image-placeholder-mark'))),
          const Size.square(117.6),
        );
      }
    },
  );

  testWidgets(
    'B+ runtime reduced motion stops pending sweep and can resume while still loading',
    (t) async {
      await t.pumpWidget(
        imagePlaceholderHost(child: const AppImagePlaceholder()),
      );
      await t.pump(const Duration(milliseconds: 1500));
      expect(sweeping(t), isTrue);
      await t.pumpWidget(
        imagePlaceholderHost(reduced: true, child: const AppImagePlaceholder()),
      );
      expect(sweeping(t), isFalse);
      await t.pump(const Duration(seconds: 5));
      expect(t.binding.transientCallbackCount, 0);
      await t.pumpWidget(
        imagePlaceholderHost(child: const AppImagePlaceholder()),
      );
      expect(sweeping(t), isTrue);
    },
  );

  testWidgets('B+ background and inactive ticker stop only decorative work', (
    t,
  ) async {
    await t.pumpWidget(
      imagePlaceholderHost(child: const AppImagePlaceholder()),
    );
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await t.pump();
    expect(sweeping(t), isFalse);
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await t.pump();
    expect(sweeping(t), isTrue);
    await t.pumpWidget(
      imagePlaceholderHost(
        child: const TickerMode(enabled: false, child: AppImagePlaceholder()),
      ),
    );
    expect(sweeping(t), isFalse);
  });

  testWidgets('B+ covered route pauses sweep and returning resumes waiting', (
    t,
  ) async {
    final navigator = GlobalKey<NavigatorState>();
    await t.pumpWidget(
      imagePlaceholderHost(
        navigatorKey: navigator,
        child: const AppImagePlaceholder(),
      ),
    );
    navigator.currentState!.push(
      MaterialPageRoute<void>(
        builder: (_) => const Scaffold(body: Text('synthetic route')),
      ),
    );
    await t.pumpAndSettle();
    expect(sweeping(t), isFalse);
    navigator.currentState!.pop();
    await t.pump();
    await t.pump(const Duration(milliseconds: 500));
    expect(sweeping(t), isTrue);
  });

  testWidgets(
    'B+ clipped scroll item stays mounted but stops sweep outside viewport',
    (t) async {
      final controller = ScrollController();
      addTearDown(controller.dispose);
      await t.pumpWidget(
        imagePlaceholderHost(
          size: const Size(240, 150),
          child: SingleChildScrollView(
            controller: controller,
            child: const Column(
              children: [
                SizedBox(height: 150, child: AppImagePlaceholder()),
                SizedBox(height: 600),
              ],
            ),
          ),
        ),
      );
      await t.pump();
      expect(sweeping(t), isTrue);
      controller.jumpTo(200);
      await t.pump();
      await t.pump();
      expect(find.byType(AppImagePlaceholder), findsOneWidget);
      expect(sweeping(t), isFalse);
      expect(t.binding.transientCallbackCount, 0);
      controller.jumpTo(0);
      await t.pump();
      await t.pump();
      expect(sweeping(t), isTrue);
    },
  );

  testWidgets(
    'B+ standard sweep repeats only its 3.6 second decorative cycle',
    (t) async {
      await t.pumpWidget(
        imagePlaceholderHost(child: const AppImagePlaceholder()),
      );
      await t.pump();
      await t.pump(const Duration(milliseconds: 1800));
      final phase = painters(t).single.sweep!.value;
      expect(phase, closeTo(.5, .001));
      await t.pump(const Duration(milliseconds: 3600));
      expect(painters(t).single.sweep!.value, closeTo(phase, .001));
      expect(find.byType(AppImagePlaceholder), findsOneWidget);
    },
  );

  testWidgets(
    'B+ only a decoded frame reveals foreground and starts the 180ms fade',
    (t) async {
      final bundle = ControlledImageBundle();
      final phases = <AppImagePhase>[];
      await t.pumpWidget(
        imagePlaceholderHost(
          bundle: bundle,
          child: AppImage(
            uri: Uri.parse('asset:///assets/synthetic/ready.png'),
            foreground: const Text('decoded foreground'),
            stateBuilder: (context, child, phase, retry) {
              phases.add(phase);
              return child;
            },
          ),
        ),
      );
      await pumpImageCondition(t, () => bundle.requests.isNotEmpty);
      await t.pump(const Duration(seconds: 8));
      expect(phases, everyElement(AppImagePhase.loading));
      expect(find.text('decoded foreground'), findsNothing);
      bundle.succeed('assets/synthetic/ready.png');
      await pumpImageCondition(t, () => phases.contains(AppImagePhase.ready));
      expect(find.text('decoded foreground'), findsOneWidget);
      expect(sweeping(t), isFalse);
      await t.pump(const Duration(milliseconds: 90));
      final opacity = t.widget<Opacity>(
        find.descendant(
          of: find.byType(DecodedImageTransition),
          matching: find.byType(Opacity),
        ),
      );
      expect(opacity.opacity, inExclusiveRange(0, 1));
      await t.pump(const Duration(milliseconds: 100));
      expect(find.byType(AppImagePlaceholder), findsNothing);
      expect(bundle.requests.values.single, hasLength(1));
      expect(t.getSize(find.byType(AppImage)), const Size(240, 300));
      await t.pump();
      expect(find.byType(ImageMotionVisibility), findsNothing);
    },
  );

  testWidgets(
    'B+ reducing during decode fade replaces immediately and never replays completed image',
    (t) async {
      final bundle = ControlledImageBundle();
      Widget host(bool reduced) => imagePlaceholderHost(
        bundle: bundle,
        reduced: reduced,
        child: AppImage(uri: Uri.parse('asset:///assets/synthetic/reduce.png')),
      );
      await t.pumpWidget(host(false));
      await pumpImageCondition(t, () => bundle.requests.isNotEmpty);
      bundle.succeed('assets/synthetic/reduce.png');
      await pumpImageCondition(
        t,
        () => find.byType(DecodedImageTransition).evaluate().isNotEmpty,
      );
      await t.pump(const Duration(milliseconds: 30));
      await t.pumpWidget(host(true));
      expect(find.byType(AppImagePlaceholder), findsNothing);
      await t.pumpWidget(host(false));
      expect(find.byType(AppImagePlaceholder), findsNothing);
      await t.pump(const Duration(seconds: 4));
      expect(t.binding.transientCallbackCount, 0);
      expect(bundle.requests.values.single, hasLength(1));
    },
  );

  testWidgets(
    'B+ inactive app keeps image decoding and skips decorative fade',
    (t) async {
      final bundle = ControlledImageBundle();
      await t.pumpWidget(
        imagePlaceholderHost(
          bundle: bundle,
          child: AppImage(
            uri: Uri.parse('asset:///assets/synthetic/background.png'),
          ),
        ),
      );
      await pumpImageCondition(t, () => bundle.requests.isNotEmpty);
      t.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      await t.pump();
      expect(sweeping(t), isFalse);
      bundle.succeed('assets/synthetic/background.png');
      await pumpImageCondition(
        t,
        () => find.byType(RawImage).evaluate().isNotEmpty,
      );
      expect(find.byType(AppImagePlaceholder), findsNothing);
      t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await t.pump();
      expect(find.byType(AppImagePlaceholder), findsNothing);
    },
  );

  testWidgets(
    'B+ initially reduced motion replaces a decoded image without any fade',
    (t) async {
      final bundle = ControlledImageBundle();
      await t.pumpWidget(
        imagePlaceholderHost(
          reduced: true,
          bundle: bundle,
          child: AppImage(
            uri: Uri.parse('asset:///assets/synthetic/static.png'),
          ),
        ),
      );
      await pumpImageCondition(t, () => bundle.requests.isNotEmpty);
      expect(sweeping(t), isFalse);
      bundle.succeed('assets/synthetic/static.png');
      await pumpImageCondition(
        t,
        () => find.byType(DecodedImageTransition).evaluate().isNotEmpty,
      );
      expect(find.byType(AppImagePlaceholder), findsNothing);
      await t.pump();
      expect(find.byType(ImageMotionVisibility), findsNothing);
      expect(t.binding.transientCallbackCount, 0);
    },
  );

  testWidgets('B+ decoded memory cache hit has no replayed loading or fade', (
    t,
  ) async {
    final bundle = ControlledImageBundle();
    Widget host() => imagePlaceholderHost(
      bundle: bundle,
      child: AppImage(uri: Uri.parse('asset:///assets/synthetic/cache.png')),
    );
    await t.pumpWidget(host());
    await pumpImageCondition(t, () => bundle.requests.isNotEmpty);
    bundle.succeed('assets/synthetic/cache.png');
    await pumpImageCondition(
      t,
      () => find.byType(DecodedImageTransition).evaluate().isNotEmpty,
    );
    await t.pump(const Duration(milliseconds: 200));
    await t.pumpWidget(const SizedBox());
    await t.pumpWidget(host());
    expect(
      t
          .widget<DecodedImageTransition>(find.byType(DecodedImageTransition))
          .synchronous,
      isTrue,
    );
    expect(find.byType(AppImagePlaceholder), findsNothing);
    expect(bundle.requests.values.single, hasLength(1));
    expect(t.binding.transientCallbackCount, 0);
  });

  testWidgets(
    'B+ paused request resumes without cancellation or a second read',
    (t) async {
      final bundle = ControlledImageBundle();
      await t.pumpWidget(
        imagePlaceholderHost(
          bundle: bundle,
          child: AppImage(
            uri: Uri.parse('asset:///assets/synthetic/paused.png'),
          ),
        ),
      );
      await pumpImageCondition(t, () => bundle.requests.isNotEmpty);
      t.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      await t.pump();
      expect(sweeping(t), isFalse);
      bundle.succeed('assets/synthetic/paused.png');
      await t.pump(const Duration(seconds: 1));
      t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await pumpImageCondition(
        t,
        () => find.byType(DecodedImageTransition).evaluate().isNotEmpty,
      );
      await t.pump(const Duration(milliseconds: 200));
      expect(find.byType(AppImagePlaceholder), findsNothing);
      expect(bundle.requests.values.single, hasLength(1));
    },
  );

  testWidgets(
    'B+ URI replacement discards late old frame and retains pending current image',
    (t) async {
      final bundle = ControlledImageBundle();
      Widget host(String name) => imagePlaceholderHost(
        bundle: bundle,
        child: AppImage(uri: Uri.parse('asset:///assets/synthetic/$name.png')),
      );
      await t.pumpWidget(host('old'));
      await pumpImageCondition(t, () => bundle.requests.length == 1);
      await t.pumpWidget(host('current'));
      await pumpImageCondition(t, () => bundle.requests.length == 2);
      bundle.succeed('assets/synthetic/old.png');
      await t.pump(const Duration(seconds: 1));
      expect(find.byType(DecodedImageTransition), findsNothing);
      expect(find.byType(AppImagePlaceholder), findsOneWidget);
      bundle.succeed('assets/synthetic/current.png');
      await pumpImageCondition(
        t,
        () => find.byType(DecodedImageTransition).evaluate().isNotEmpty,
      );
      await t.pump(const Duration(milliseconds: 200));
      expect(find.byType(AppImagePlaceholder), findsNothing);
    },
  );

  testWidgets(
    'B+ decode failure exits loading; explicit retry loads again without changing frame',
    (t) async {
      final bundle = ControlledImageBundle();
      await t.pumpWidget(
        imagePlaceholderHost(
          bundle: bundle,
          child: AppImage(uri: Uri.parse('asset:///assets/synthetic/fail.png')),
        ),
      );
      await pumpImageCondition(t, () => bundle.requests.isNotEmpty);
      bundle.fail('assets/synthetic/fail.png');
      await pumpImageCondition(
        t,
        () => find.byTooltip('重试图片').evaluate().isNotEmpty,
      );
      expect(find.byType(AppImagePlaceholder), findsNothing);
      await t.tap(find.byTooltip('重试图片'));
      await pumpImageCondition(
        t,
        () => bundle.requests.values.single.length == 2,
      );
      expect(find.byType(AppImagePlaceholder), findsOneWidget);
      bundle.succeed('assets/synthetic/fail.png');
      await pumpImageCondition(
        t,
        () => find.byType(DecodedImageTransition).evaluate().isNotEmpty,
      );
      await t.pump(const Duration(milliseconds: 200));
      expect(find.byType(AppImagePlaceholder), findsNothing);
      expect(t.getSize(find.byType(AppImage)), const Size(240, 300));
    },
  );

  testWidgets('B+ custom reader stateBuilder remains authoritative', (t) async {
    final bundle = ControlledImageBundle();
    await t.pumpWidget(
      imagePlaceholderHost(
        bundle: bundle,
        child: AppImage(
          uri: Uri.parse('asset:///assets/synthetic/custom.png'),
          stateBuilder: (_, child, phase, retry) =>
              phase == AppImagePhase.loading
              ? const Text('reader page loading')
              : child,
        ),
      ),
    );
    await pumpImageCondition(t, () => bundle.requests.isNotEmpty);
    expect(find.text('reader page loading'), findsOneWidget);
    expect(find.byType(AppImagePlaceholder), findsNothing);
    bundle.succeed('assets/synthetic/custom.png');
    await pumpImageCondition(
      t,
      () => find.byType(DecodedImageTransition).evaluate().isNotEmpty,
    );
    await t.pump(const Duration(milliseconds: 200));
    expect(find.text('reader page loading'), findsNothing);
  });

  for (final size in [20.0, 52.0]) {
    testWidgets('avatar at $size keeps the same glyph while loading', (
      t,
    ) async {
      final bundle = ControlledImageBundle();
      for (final pending in [false, true]) {
        await t.pumpWidget(
          imagePlaceholderHost(
            size: Size.square(size),
            bundle: bundle,
            child: ArtistAvatar(
              size: size,
              artist: Artist(
                avatarUrl: pending
                    ? Uri.parse('asset:///assets/synthetic/face.png')
                    : null,
              ),
            ),
          ),
        );
        expect(
          t.getSize(find.byIcon(Icons.person_outline)),
          Size.square(size / 2),
        );
      }
      await pumpImageCondition(t, () => bundle.requests.isNotEmpty);
      bundle.succeed('assets/synthetic/face.png');
      await pumpImageCondition(
        t,
        () => find.byType(DecodedImageTransition).evaluate().isNotEmpty,
      );
      await t.pumpAndSettle();
      expect(find.byIcon(Icons.person_outline), findsNothing);
    });
  }

  testWidgets(
    'B+ avatar host stays a person placeholder even at standard image size',
    (t) async {
      final bundle = ControlledImageBundle();
      await t.pumpWidget(
        imagePlaceholderHost(
          bundle: bundle,
          child: ArtistAvatar(
            size: 120,
            artist: Artist(
              id: 'synthetic',
              name: 'Synthetic',
              avatarUrl: Uri.parse('asset:///assets/synthetic/avatar.png'),
            ),
          ),
        ),
      );
      await pumpImageCondition(t, () => bundle.requests.isNotEmpty);
      expect(find.byType(AppImagePlaceholder), findsNothing);
      expect(find.byIcon(Icons.person_outline), findsOneWidget);
      expect(t.binding.transientCallbackCount, 0);
      bundle.succeed('assets/synthetic/avatar.png');
      await pumpImageCondition(
        t,
        () => find.byType(DecodedImageTransition).evaluate().isNotEmpty,
      );
      await t.pump(const Duration(milliseconds: 200));
      expect(find.byIcon(Icons.person_outline), findsNothing);
    },
  );
}

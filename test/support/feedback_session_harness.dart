import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/app/theme/app_theme.dart';
import 'package:pixivo/features/settings/application/feedback_controller.dart';
import 'package:pixivo/features/settings/domain/feedback.dart';
import 'package:pixivo/features/settings/presentation/feedback_page.dart';
import 'package:pixivo/l10n/generated/app_localizations.dart';

import 'feedback_fakes.dart';
import 'image_loading.dart';

class FeedbackSessionHarness {
  FeedbackSessionHarness() {
    container = ProviderContainer(
      overrides: [
        feedbackRepositoryProvider.overrideWith((_) => repository),
        feedbackAttachmentPickerProvider.overrideWith((_) => picker),
        feedbackEnvironmentReaderProvider.overrideWith((_) => environment),
      ],
    );
    container.listen(feedbackControllerProvider, (_, _) {});
  }
  SyntheticFeedbackRepository repository = SyntheticFeedbackRepository();
  SyntheticFeedbackPicker picker = SyntheticFeedbackPicker();
  SyntheticFeedbackEnvironment environment = SyntheticFeedbackEnvironment();
  late final ProviderContainer container;
  final navigator = GlobalKey<NavigatorState>();
  final boundary = GlobalKey();
  final dark = ValueNotifier(false);
  FeedbackController get controller =>
      container.read(feedbackControllerProvider.notifier);
  FeedbackState get state => container.read(feedbackControllerProvider);

  void replaceRepository() {
    repository = SyntheticFeedbackRepository();
    container.invalidate(feedbackRepositoryProvider);
  }

  void replacePicker() {
    picker = SyntheticFeedbackPicker();
    container.invalidate(feedbackAttachmentPickerProvider);
  }

  void replaceEnvironment() {
    environment = SyntheticFeedbackEnvironment();
    container.invalidate(feedbackEnvironmentReaderProvider);
  }

  void fill({String description = syntheticFeedback}) => controller.update(
    FeedbackDraft(
      description: description,
      contact: 'synthetic@example.invalid',
    ),
  );

  void viewport(WidgetTester tester, Size size, {double scale = 1}) {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = size;
    tester.view.padding = const FakeViewPadding(top: 44, bottom: 34);
    tester.view.viewPadding = const FakeViewPadding(top: 44, bottom: 34);
    tester.platformDispatcher.textScaleFactorTestValue = scale;
  }

  Future<void> mount(WidgetTester tester) async {
    viewport(tester, const Size(390, 844));
    addTearDown(() async {
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
      container.dispose();
      dark.dispose();
      tester.view.reset();
      tester.platformDispatcher.clearTextScaleFactorTestValue();
    });
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: RepaintBoundary(
          key: boundary,
          child: ValueListenableBuilder(
            valueListenable: dark,
            builder: (context, isDark, _) => MaterialApp(
              navigatorKey: navigator,
              debugShowCheckedModeBanner: false,
              theme: isDark ? AppTheme.dark : AppTheme.light,
              locale: const Locale('zh', 'CN'),
              localizationsDelegates: [
                AppLocalizations.delegate,
                ...GlobalMaterialLocalizations.delegates,
              ],
              supportedLocales: const [Locale('zh', 'CN')],
              initialRoute: '/feedback',
              routes: {
                '/': (_) => const Scaffold(body: Text('合成设置页')),
                '/feedback': (_) => const FeedbackPage(),
                '/covered': (_) => const Scaffold(body: Text('合成覆盖页')),
              },
            ),
          ),
        ),
      ),
    );
    await settleImageWidgets(tester);
  }

  String field(WidgetTester tester, String key) =>
      tester.widget<TextField>(find.byKey(ValueKey(key))).controller!.text;

  VoidCallback submit(WidgetTester tester) => tester
      .widget<FilledButton>(find.byKey(const ValueKey('feedback-submit')))
      .onPressed!;

  VoidCallback back(WidgetTester tester) => tester
      .widget<IconButton>(
        find.byWidgetPredicate(
          (widget) => widget is IconButton && widget.tooltip == '返回',
        ),
      )
      .onPressed!;

  Future<void> tap(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    expect(finder.hitTestable(), findsOneWidget);
    await tester.tap(finder);
    await settleImageWidgets(tester);
  }

  Future<void> ask(WidgetTester tester) => tap(tester, find.byTooltip('返回'));

  Future<void> cover(WidgetTester tester) async {
    navigator.currentState!.pushNamed('/covered');
    await tester.pumpAndSettle();
  }

  Future<void> uncover(WidgetTester tester) async {
    navigator.currentState!.pop();
    await tester.pumpAndSettle();
  }
}

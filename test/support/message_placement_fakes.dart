import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/app/theme/app_theme.dart';
import 'package:pixivo/shared/widgets/app_action_feedback.dart';

/// Layout-only synthetic host. No providers, storage, platform IO or requests.
class MessagePlacementFixture {
  final messenger = GlobalKey<ScaffoldMessengerState>();
  final capture = GlobalKey();
  double safeBottom = 34, footer = 0, keyboard = 0, scale = 1;
  double safeLeft = 0, safeRight = 0;
  bool dark = false, positioned = false, extendBody = false;
  String message = '已加入追更书架';
  AppActionFeedbackTone tone = AppActionFeedbackTone.success;

  Future<void> mount(WidgetTester t, {Size size = const Size(390, 844)}) async {
    t.view.physicalSize = size;
    t.view.devicePixelRatio = 1;
    await t.pumpWidget(
      RepaintBoundary(
        key: capture,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          scaffoldMessengerKey: messenger,
          theme: dark ? AppTheme.dark : AppTheme.light,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(
              padding: EdgeInsets.fromLTRB(
                safeLeft,
                0,
                safeRight,
                keyboard > 0 ? 0 : safeBottom,
              ),
              viewPadding: EdgeInsets.fromLTRB(
                safeLeft,
                0,
                safeRight,
                safeBottom,
              ),
              viewInsets: EdgeInsets.only(bottom: keyboard),
              textScaler: TextScaler.linear(scale),
            ),
            child: child!,
          ),
          home: Scaffold(
            extendBody: extendBody,
            body: Builder(
              builder: (context) => Stack(
                fit: StackFit.expand,
                children: [
                  const ColoredBox(color: Colors.white),
                  if (positioned)
                    AppPositionedFeedback(
                      bottomObstruction: extendBody || footer == 0
                          ? MediaQuery.paddingOf(context).bottom
                          : 0,
                      child: Material(
                        color: const Color(0xFF1F2430),
                        borderRadius: BorderRadius.circular(12),
                        child: AppActionFeedback(message: message, tone: tone),
                      ),
                    ),
                ],
              ),
            ),
            bottomNavigationBar: footer == 0
                ? null
                : Padding(
                    padding: EdgeInsets.only(bottom: keyboard),
                    child: SizedBox(
                      key: const ValueKey('placement-footer'),
                      height: footer,
                      child: const ColoredBox(color: Color(0xFFEDF0F5)),
                    ),
                  ),
          ),
        ),
      ),
    );
    await t.pump();
  }

  Future<void> show(WidgetTester t, {SnackBarAction? action}) async {
    presentAppActionFeedback(
      messenger.currentState,
      appActionFeedback(message: message, action: action, tone: tone),
    );
    await t.pump();
    await t.pump(const Duration(milliseconds: 300));
  }

  Future<void> dispose(WidgetTester t) async {
    await t.pumpWidget(const SizedBox.shrink());
    t.view.reset();
  }
}

Finder placementBody() => find.byKey(const ValueKey('action-feedback-body'));
Finder placementFooter() => find.byKey(const ValueKey('placement-footer'));

import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/features/settings/application/app_preferences_provider.dart';
import 'package:pixivo/features/settings/domain/app_preferences.dart';
import 'package:pixivo/features/settings/presentation/appearance_components.dart';
import 'package:pixivo/features/settings/presentation/appearance_language_sheet.dart';
import 'package:pixivo/shared/widgets/app_button.dart';

import '../../support/language_sheet_harness.dart';

bool selected(WidgetTester tester, String key) =>
    tester.widget<AppearanceChoice>(find.byKey(ValueKey(key))).selected;

void main() {
  for (final content in [false, true]) {
    testWidgets(
      'repository replacement resets ${content ? 'content' : 'interface'} draft',
      (tester) async {
        final h = LanguageSheetHarness();
        await h.mount(tester);
        await h.open(tester, content: content);
        await h.tap(
          tester,
          content ? 'content-language-english' : 'interface-language-true',
        );
        final next = LanguagePreferencesFixture()
          ..value = const AppPreferences(
            contentLanguage: ContentLanguage.japanese,
            motion: MotionPreference.reduce,
          )
          ..readGate = Completer<void>();
        h.replace(next);
        await tester.pump();
        await tester.pump();
        expect(
          tester
              .widget<AppButton>(find.byKey(const ValueKey('language-save')))
              .onPressed,
          isNull,
        );
        next.readGate!.complete();
        await tester.pumpAndSettle();
        expect(
          selected(
            tester,
            content ? 'content-language-japanese' : 'interface-language-false',
          ),
          isTrue,
        );
        await h.tap(tester, 'language-save');
        await tester.pumpAndSettle();
        expect(next.value.contentLanguage, ContentLanguage.japanese);
        expect(next.value.followSystemLanguage, isFalse);
        expect(next.value.motion, MotionPreference.reduce);
        expect(next.writes, 1);
        expect(find.byType(AppearanceLanguageSheet), findsNothing);
      },
    );
  }

  for (final fail in [false, true]) {
    testWidgets(
      'late old repository ${fail ? 'failure' : 'success'} cannot unlock new save',
      (tester) async {
        final h = LanguageSheetHarness();
        await h.mount(tester);
        await h.open(tester);
        await h.tap(tester, 'content-language-english');
        final old = h.repo
          ..writeGate = Completer<void>()
          ..failWrite = fail;
        await h.tap(tester, 'language-save');
        final next = LanguagePreferencesFixture()
          ..value = const AppPreferences(
            contentLanguage: ContentLanguage.original,
          )
          ..writeGate = Completer<void>()
          ..failWrite = true;
        h.replace(next);
        await tester.pumpAndSettle();
        expect(selected(tester, 'content-language-original'), isTrue);
        await h.tap(tester, 'content-language-japanese');
        await h.tap(tester, 'language-save');
        old.writeGate!.complete();
        await tester.pump();
        await tester.pump();
        expect(
          tester
              .widget<AppButton>(find.byKey(const ValueKey('language-save')))
              .onPressed,
          isNull,
        );
        expect(find.byKey(const ValueKey('language-save-error')), findsNothing);
        expect(
          h.container.read(appPreferencesProvider).value.contentLanguage,
          ContentLanguage.original,
        );
        next.writeGate!.complete();
        await tester.pumpAndSettle();
        expect(
          find.byKey(const ValueKey('language-save-error')),
          findsOneWidget,
        );
        expect(selected(tester, 'content-language-japanese'), isTrue);
        next.failWrite = false;
        await tester.tap(find.text('重试'));
        await tester.pumpAndSettle();
        expect(next.value.contentLanguage, ContentLanguage.japanese);
        expect(next.writes, 2);
        expect(find.byType(AppearanceLanguageSheet), findsNothing);
      },
    );
  }

  testWidgets(
    'same repository reload discards draft and old write completion',
    (tester) async {
      final h = LanguageSheetHarness();
      await h.mount(tester);
      await h.open(tester);
      await h.tap(tester, 'content-language-english');
      h.repo.writeGate = Completer<void>();
      await h.tap(tester, 'language-save');
      h.repo.readGate = Completer<void>();
      h.container.invalidate(appPreferencesProvider);
      await tester.pump();
      await tester.pump();
      h.repo.value = const AppPreferences(
        contentLanguage: ContentLanguage.japanese,
      );
      h.repo.readGate!.complete();
      await tester.pumpAndSettle();
      expect(selected(tester, 'content-language-japanese'), isTrue);
      h.repo.writeGate!.complete();
      await tester.pumpAndSettle();
      expect(find.byType(AppearanceLanguageSheet), findsOneWidget);
      expect(find.byKey(const ValueKey('language-save-error')), findsNothing);
      expect(selected(tester, 'content-language-japanese'), isTrue);
      expect(
        h.container.read(appPreferencesProvider).value.contentLanguage,
        ContentLanguage.japanese,
      );
    },
  );

  testWidgets(
    'restore failure reload takes confirmed value and clears old failure',
    (tester) async {
      final h = LanguageSheetHarness();
      await h.mount(tester);
      await h.open(tester);
      await h.tap(tester, 'content-language-english');
      h.repo.failWrite = true;
      await h.tap(tester, 'language-save');
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('language-save-error')), findsOneWidget);
      final next = LanguagePreferencesFixture()..failRead = true;
      h.replace(next);
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('language-save-error')), findsNothing);
      expect(
        find.byKey(const ValueKey('language-restore-error')),
        findsOneWidget,
      );
      expect(
        tester
            .widget<AppButton>(find.byKey(const ValueKey('language-save')))
            .onPressed,
        isNull,
      );
      next.failRead = false;
      next.value = const AppPreferences(
        contentLanguage: ContentLanguage.original,
      );
      final reload = find.descendant(
        of: find.byKey(const ValueKey('language-restore-error')),
        matching: find.text('重新读取'),
      );
      await tester.ensureVisible(reload);
      await tester.tap(reload);
      await tester.pumpAndSettle();
      expect(selected(tester, 'content-language-original'), isTrue);
      expect(next.writes, 0);
      expect(
        find.byKey(const ValueKey('language-restore-error')),
        findsNothing,
      );
    },
  );

  for (final fail in [false, true]) {
    testWidgets(
      'covered route ignores ${fail ? 'failed' : 'successful'} save callback',
      (tester) async {
        final h = LanguageSheetHarness();
        await h.mount(tester);
        await h.open(tester);
        await h.tap(tester, 'content-language-english');
        h.repo.writeGate = Completer<void>();
        h.repo.failWrite = fail;
        await h.tap(tester, 'language-save');
        unawaited(
          h.navigator.currentState!.push(
            MaterialPageRoute<void>(
              builder: (_) =>
                  const Scaffold(body: Text('synthetic covering route')),
            ),
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(seconds: 1));
        h.repo.writeGate!.complete();
        await tester.pumpAndSettle();
        expect(find.text('synthetic covering route'), findsOneWidget);
        h.navigator.currentState!.pop();
        await tester.pumpAndSettle();
        expect(find.byType(AppearanceLanguageSheet), findsOneWidget);
        expect(find.byKey(const ValueKey('language-save-error')), findsNothing);
        expect(
          tester
              .widget<AppButton>(find.byKey(const ValueKey('language-save')))
              .onPressed,
          isNotNull,
        );
      },
    );
  }

  testWidgets(
    'pending save blocks drag barrier close back and duplicate writes',
    (tester) async {
      final h = LanguageSheetHarness();
      await h.mount(tester);
      await h.open(tester);
      await h.tap(tester, 'content-language-english');
      h.repo.writeGate = Completer<void>();
      await h.tap(tester, 'language-save');
      await tester.tap(
        find.byKey(const ValueKey('language-save')),
        warnIfMissed: false,
      );
      await tester.tap(find.byTooltip('关闭'), warnIfMissed: false);
      await tester.tapAt(const Offset(5, 100));
      await tester.binding.handlePopRoute();
      await tester.drag(
        find.byType(AppearanceSheetFrame),
        const Offset(0, 650),
      );
      await tester.pump();
      expect(h.repo.writes, 1);
      expect(find.byType(AppearanceLanguageSheet), findsOneWidget);
      expect(
        tester.getRect(find.byType(AppearanceSheetFrame)).bottom,
        closeTo(844, 1),
      );
      h.repo.writeGate!.complete();
      await tester.pumpAndSettle();
      expect(find.byType(AppearanceLanguageSheet), findsNothing);
      expect(h.repo.value.contentLanguage, ContentLanguage.english);
    },
  );
}

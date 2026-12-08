import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/features/novels/application/novel_reading_providers.dart';
import 'package:pixivo/features/novels/domain/novel_reading.dart';
import 'package:pixivo/features/settings/application/app_preferences_provider.dart';
import 'package:pixivo/features/settings/application/viewing_preferences.dart';
import 'package:pixivo/features/settings/domain/app_preferences.dart';
import 'package:pixivo/features/settings/presentation/appearance_components.dart';
import 'package:pixivo/features/settings/presentation/appearance_language_sheet.dart';
import 'package:pixivo/shared/widgets/app_segmented_control.dart';
import 'package:pixivo/shared/widgets/app_switch.dart';

import '../../support/appearance_fakes.dart';
import '../../support/image_loading.dart';
import '../../support/settings_flow.dart' show tapSettingsText;

Future<void> openLanguage(WidgetTester t, {bool content = true}) async {
  final row = find.byKey(
    ValueKey(
      content ? 'appearance-content-language' : 'appearance-interface-language',
    ),
  );
  await t.ensureVisible(row);
  await t.pumpAndSettle();
  await t.tap(row);
  await settleImageWidgets(t);
}

void main() {
  testWidgets(
    'reduce motion toggle and legacy system option preserve retry behavior',
    (t) async {
      final f = AppearanceFixture();
      await f.mount(t);
      final toggle = find.descendant(
        of: find.byKey(const ValueKey('appearance-motion-row')),
        matching: find.byType(AppSwitch),
      );
      await t.tap(toggle);
      await settleImageWidgets(t);
      expect(f.preferences.value.motion, MotionPreference.reduce);
      await tapSettingsText(t, '减少动态效果');
      f.preferences.fail = true;
      await tapSettingsText(t, '跟随系统');
      expect(f.preferences.value.motion, MotionPreference.reduce);
      expect(find.text('设置未保存，已恢复原值'), findsOneWidget);
      f.preferences.fail = false;
      await tapSettingsText(t, '重试');
      expect(f.preferences.value.motion, MotionPreference.system);
      await tapSettingsText(t, '完成');
      expect(t.takeException(), isNull);
    },
  );

  testWidgets(
    'language sheets commit only their field and preserve newer preferences',
    (t) async {
      final f = AppearanceFixture();
      await f.mount(t);
      await openLanguage(t);
      await tapSettingsText(t, 'English 优先');
      await f.container
          .read(appPreferencesProvider.notifier)
          .update(
            const AppPreferences(
              appearance: AppAppearance.dark,
              followSystemLanguage: true,
            ),
          );
      await t.pumpAndSettle();
      await tapSettingsText(t, '完成');
      expect(f.preferences.value.contentLanguage, ContentLanguage.english);
      expect(f.preferences.value.followSystemLanguage, isTrue);
      expect(f.preferences.value.appearance, AppAppearance.dark);
      await openLanguage(t, content: false);
      await tapSettingsText(t, '简体中文');
      await tapSettingsText(t, '完成');
      expect(f.preferences.value.followSystemLanguage, isFalse);
      expect(f.preferences.value.contentLanguage, ContentLanguage.english);
      expect(find.byType(AppearanceLanguageSheet), findsNothing);
    },
  );

  for (final dismissal in ['close', 'back', 'barrier', 'drag']) {
    testWidgets(
      'content draft is discarded on $dismissal and reopened from saved value',
      (t) async {
        final f = AppearanceFixture();
        await f.mount(t);
        await openLanguage(t);
        await tapSettingsText(t, '日本語优先');
        switch (dismissal) {
          case 'close':
            await t.tap(find.byTooltip('关闭'));
          case 'back':
            await t.binding.handlePopRoute();
          case 'barrier':
            await t.tapAt(const Offset(5, 100));
          case 'drag':
            await t.drag(
              find.byType(AppearanceSheetFrame),
              const Offset(0, 600),
            );
        }
        await settleImageWidgets(t);
        expect(find.byType(AppearanceLanguageSheet), findsNothing);
        expect(f.preferences.writes, 0);
        await openLanguage(t);
        expect(
          t
              .widget<AppearanceChoice>(
                find.byKey(
                  const ValueKey('content-language-simplifiedChinese'),
                ),
              )
              .selected,
          isTrue,
        );
      },
    );
  }

  testWidgets(
    'failed language save retains draft and explicit retry merges latest values',
    (t) async {
      final f = AppearanceFixture();
      await f.mount(t);
      await openLanguage(t);
      await tapSettingsText(t, '原始语言');
      f.preferences.fail = true;
      await tapSettingsText(t, '完成');
      expect(find.text('语言设置未保存，已保留本次选择'), findsOneWidget);
      expect(
        f.preferences.value.contentLanguage,
        ContentLanguage.simplifiedChinese,
      );
      expect(
        t
            .widget<AppearanceChoice>(
              find.byKey(const ValueKey('content-language-original')),
            )
            .selected,
        isTrue,
      );
      f.preferences.fail = false;
      await f.container
          .read(appPreferencesProvider.notifier)
          .update(const AppPreferences(motion: MotionPreference.reduce));
      await t.pumpAndSettle();
      await tapSettingsText(t, '重试');
      expect(f.preferences.value.contentLanguage, ContentLanguage.original);
      expect(f.preferences.value.motion, MotionPreference.reduce);
      expect(find.byType(AppearanceLanguageSheet), findsNothing);
    },
  );

  testWidgets('pending language write disables choices completion and back', (
    t,
  ) async {
    final f = AppearanceFixture();
    await f.mount(t);
    await openLanguage(t);
    await tapSettingsText(t, 'English 优先');
    f.preferences.writeGate = Completer<void>();
    await t.tap(find.text('完成'));
    await t.pump();
    await t.tap(find.text('完成'));
    await t.binding.handlePopRoute();
    await t.pump();
    expect(f.preferences.writes, 1);
    expect(find.byType(AppearanceLanguageSheet), findsOneWidget);
    f.preferences.writeGate!.complete();
    await settleImageWidgets(t);
    expect(find.byType(AppearanceLanguageSheet), findsNothing);
    expect(f.preferences.value.contentLanguage, ContentLanguage.english);
  });

  testWidgets(
    'unavailable UI translations are labelled disabled and do not change a preference',
    (t) async {
      final f = AppearanceFixture();
      await f.mount(t);
      await openLanguage(t, content: false);
      expect(find.text('尚未提供'), findsNWidgets(3));
      for (final label in ['繁體中文', '日本語', 'English']) {
        final choice = find.ancestor(
          of: find.text(label),
          matching: find.byType(AppearanceChoice),
        );
        expect(t.widget<AppearanceChoice>(choice).onTap, isNull);
        await t.tap(find.text(label));
      }
      expect(f.preferences.writes, 0);
      await tapSettingsText(t, '跟随系统');
      await t.tap(find.byTooltip('关闭'));
      await settleImageWidgets(t);
      expect(f.preferences.value.followSystemLanguage, isFalse);
    },
  );

  testWidgets(
    'custom reading font is preserved until a preset is selected and themes share reader state',
    (t) async {
      final f = AppearanceFixture();
      f.reading.library = NovelLibrary(
        preferences: const NovelReadingPreferences(
          fontSize: 23,
          theme: NovelTheme.night,
          lineHeight: 2.2,
        ),
      );
      await f.mount(t);
      expect(find.text('字号 23'), findsOneWidget);
      expect(
        t
            .widget<AppSegmentedControl<double>>(
              find.byType(AppSegmentedControl<double>),
            )
            .value,
        23,
      );
      await t.tap(find.byKey(const ValueKey('reading-theme-sepia')));
      await settleImageWidgets(t);
      expect(f.reading.library.preferences.fontSize, 23);
      expect(f.reading.library.preferences.theme, NovelTheme.sepia);
      expect(f.reading.library.preferences.lineHeight, 2.2);
      await tapSettingsText(t, '标准');
      expect(f.reading.library.preferences.fontSize, 19);
      expect(f.reading.library.preferences.theme, NovelTheme.sepia);
      f.container.invalidate(novelReadingProvider);
      await t.pumpAndSettle();
      expect(
        f.container.read(novelReadingProvider).library!.preferences.fontSize,
        19,
      );
    },
  );

  testWidgets(
    'failed reading preset retries only font against current reader background',
    (t) async {
      final f = AppearanceFixture();
      await f.mount(t);
      f.reading.failSave = true;
      await tapSettingsText(t, '大');
      expect(f.reading.library.preferences.fontSize, 14);
      f.reading.failSave = false;
      await f.container
          .read(novelReadingProvider.notifier)
          .savePreferences(
            const NovelReadingPreferences(theme: NovelTheme.night),
          );
      await t.pumpAndSettle();
      await tapSettingsText(t, '重试');
      expect(f.reading.library.preferences.fontSize, 24);
      expect(f.reading.library.preferences.theme, NovelTheme.night);
    },
  );

  testWidgets('font draft cannot save into a different account', (t) async {
    final f = AppearanceFixture();
    await f.mount(t);
    await tapSettingsText(t, '字体大小');
    await t.tap(find.byTooltip('增大小说字号'));
    f.changeAccount();
    await t.pumpAndSettle();
    expect(find.text('账号已切换，请关闭后重新调整阅读字号。'), findsOneWidget);
    await t.tap(find.text('完成'));
    expect(f.reading.writes, 0);
    await t.tap(find.byTooltip('关闭'));
    await settleImageWidgets(t);
    expect(t.takeException(), isNull);
  });

  testWidgets(
    'viewing save failure rolls back and retries while read failures block writes',
    (t) async {
      final f = AppearanceFixture();
      await f.mount(t);
      final row = find.byKey(const ValueKey('viewing-immersive-setting'));
      f.viewing.failWrite = true;
      await t.ensureVisible(row);
      await t.tap(find.descendant(of: row, matching: find.byType(AppSwitch)));
      await settleImageWidgets(t);
      expect(
        f.container.read(viewingPreferencesProvider).immersiveArtwork,
        isFalse,
      );
      f.viewing.failWrite = false;
      await tapSettingsText(t, '重试');
      expect(f.viewing.value, isTrue);
      f.viewing.failRead = true;
      f.container.invalidate(viewingPreferencesProvider);
      await t.pumpAndSettle();
      expect(
        t
            .widget<AppSwitch>(
              find.descendant(of: row, matching: find.byType(AppSwitch)),
            )
            .onChanged,
        isNull,
      );
      f.viewing.failRead = false;
      await tapSettingsText(t, '重新读取');
      expect(
        f.container.read(viewingPreferencesProvider).immersiveArtwork,
        isTrue,
      );
    },
  );

  testWidgets(
    'preference restore failure cannot overwrite settings and reload restores choices',
    (t) async {
      final f = AppearanceFixture();
      f.preferences.failRead = true;
      f.preferences.value = const AppPreferences(
        appearance: AppAppearance.dark,
      );
      await f.mount(t);
      await tapSettingsText(t, '浅色');
      expect(f.preferences.writes, 0);
      f.preferences.failRead = false;
      await tapSettingsText(t, '重新读取');
      expect(
        f.container.read(appPreferencesProvider).value.appearance,
        AppAppearance.dark,
      );
    },
  );

  testWidgets(
    'narrow dark large text keeps both language sheets and footer reachable',
    (t) async {
      final f = AppearanceFixture();
      f.preferences.value = const AppPreferences(
        appearance: AppAppearance.dark,
      );
      await f.mount(t, size: const Size(320, 568), scale: 2);
      for (final content in [false, true]) {
        await openLanguage(t, content: content);
        await t.ensureVisible(find.text('完成'));
        await t.pumpAndSettle();
        expect(find.text('完成').hitTestable(), findsOneWidget);
        expect(t.takeException(), isNull);
        await t.tap(find.text('完成'));
        await settleImageWidgets(t);
      }
    },
  );
}

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/app/theme/app_theme.dart';
import 'package:pixivo/features/settings/application/app_preferences_provider.dart';
import 'package:pixivo/features/settings/domain/app_preferences.dart';
import 'package:pixivo/features/settings/domain/artwork_display_preferences.dart';
import 'package:pixivo/features/settings/domain/interaction_preferences.dart';
import 'package:pixivo/features/settings/presentation/settings_page.dart';
import 'package:pixivo/features/settings/presentation/settings_sections.dart';
import 'package:pixivo/features/translation/application/translation_controller.dart';
import 'package:pixivo/features/translation/domain/translation_configuration.dart';
import 'package:pixivo/l10n/app_strings.dart';

const _groups = {
  '账号与隐私': ['/settings/account', '/settings/history'],
  '浏览与内容': [
    '/settings/content',
    '/settings/display',
    '/settings/interaction',
    '/settings/translation',
  ],
  '应用': [
    '/settings/storage',
    '/settings/appearance',
    '/settings/network',
    '/settings/feedback',
    '/settings/about',
  ],
};

final class _Preferences implements AppPreferencesRepository {
  AppPreferences value = const AppPreferences();
  Completer<AppPreferences>? readGate;
  Completer<void>? writeGate;
  bool readFails = false;

  @override
  Future<AppPreferences> read() async {
    if (readFails) throw StateError('synthetic read failure');
    return readGate?.future ?? value;
  }

  @override
  Future<void> write(AppPreferences next) async {
    await writeGate?.future;
    value = next;
  }
}

final class _Translations implements TranslationRepository {
  int reads = 0;
  int credentialReads = 0;
  @override
  Future<TranslationDirectory> read() async {
    reads++;
    return TranslationDirectory();
  }

  @override
  Future<String?> credential(String reference) async {
    credentialReads++;
    throw StateError('No credential access in overview tests');
  }

  @override
  Future<TranslationDirectory> save(
    TranslationDirectory next, {
    required int expectedRevision,
    Map<String, String> credentials = const {},
  }) async => throw StateError('No translation writes in overview tests');
}

Future<ProviderContainer> _mount(
  WidgetTester tester,
  _Preferences repo, {
  Size size = const Size(390, 988),
  double scale = 1,
  _Translations? translations,
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  tester.platformDispatcher.textScaleFactorTestValue = scale;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  final c = ProviderContainer(
    overrides: [
      appPreferencesRepositoryProvider.overrideWithValue(repo),
      translationRepositoryProvider.overrideWithValue(
        translations ?? _Translations(),
      ),
    ],
  );
  final router = GoRouter(
    initialLocation: '/settings',
    routes: [
      GoRoute(path: '/home', builder: (_, _) => const Text('synthetic home')),
      GoRoute(
        path: '/settings',
        builder: (_, _) => const SettingsPage(),
        routes: [
          for (final route in _groups.values.expand((items) => items))
            GoRoute(
              path: route.substring('/settings/'.length),
              builder: (_, _) => Scaffold(body: Text('destination $route')),
            ),
        ],
      ),
    ],
  );
  addTearDown(router.dispose);
  addTearDown(c.dispose);
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: c,
      child: MaterialApp.router(
        theme: AppTheme.light,
        locale: const Locale('zh', 'CN'),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: const [
          AppLocalizations.delegate,
          ...GlobalMaterialLocalizations.delegates,
        ],
        routerConfig: router,
      ),
    ),
  );
  await tester.pumpAndSettle();
  return c;
}

SettingsLink _link(WidgetTester tester, String route) => tester
    .widgetList<SettingsLink>(find.byType(SettingsLink))
    .singleWhere((link) => link.route == route);

void main() {
  testWidgets('O1 keeps all eleven design rows within the standard screen', (
    tester,
  ) async {
    tester.view.padding = const FakeViewPadding(top: 44, bottom: 24);
    tester.view.viewPadding = const FakeViewPadding(top: 44, bottom: 24);
    await _mount(tester, _Preferences());
    const tops = [200, 260, 364, 424, 484, 544, 648, 708, 768, 828, 888];
    final rows = find.byType(SettingsLink);
    expect(rows, findsNWidgets(tops.length));
    for (var i = 0; i < tops.length; i++) {
      expect(
        tester.getRect(rows.at(i)),
        Rect.fromLTWH(20, tops[i].toDouble(), 350, 60),
      );
    }
  });

  testWidgets(
    'all eleven overview entries navigate within their design groups',
    (tester) async {
      final translations = _Translations();
      await _mount(tester, _Preferences(), translations: translations);
      for (final group in _groups.entries) {
        await tester.scrollUntilVisible(
          find.text(group.key),
          250,
          scrollable: find.byType(Scrollable),
        );
        final section = tester
            .widgetList<SettingsSection>(find.byType(SettingsSection))
            .singleWhere((section) => section.title == group.key);
        expect(
          section.children.whereType<SettingsLink>().map((l) => l.route),
          group.value,
        );
        for (final route in group.value) {
          final row = find.byWidgetPredicate(
            (w) => w is SettingsLink && w.route == route,
          );
          await tester.ensureVisible(row);
          await tester.pumpAndSettle();
          expect(tester.getSize(row).height, greaterThanOrEqualTo(48));
          await tester.tap(row);
          await tester.pumpAndSettle();
          final destination = find.text('destination $route');
          expect(destination, findsOneWidget);
          GoRouter.of(tester.element(destination)).pop();
          await tester.pumpAndSettle();
        }
      }
      expect(translations.reads, 1);
      expect(translations.credentialReads, 0);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'preference restoration never presents default summaries as saved',
    (tester) async {
      final repo = _Preferences()..readGate = Completer<AppPreferences>();
      await _mount(tester, repo);
      for (final route in [
        '/settings/history',
        '/settings/display',
        '/settings/interaction',
        '/settings/appearance',
      ]) {
        expect(_link(tester, route).value, isNull);
      }
      repo.readGate!.complete(
        const AppPreferences(
          backgroundPrivacy: false,
          interaction: InteractionPreferences(
            startup: StartupDestination.lastHome,
            bookmarkRange: DefaultBookmarkRange.lastUsed,
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(_link(tester, '/settings/history').value, '后台遮罩关');
      expect(_link(tester, '/settings/interaction').value, '上次使用的主页 · 上次使用');
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('restore failure hides summaries until successful restoration', (
    tester,
  ) async {
    final repo = _Preferences()..readFails = true;
    final c = await _mount(tester, repo);
    expect(_link(tester, '/settings/history').value, isNull);
    expect(_link(tester, '/settings/display').value, isNull);
    repo.readFails = false;
    c.invalidate(appPreferencesProvider);
    await tester.pumpAndSettle();
    expect(_link(tester, '/settings/history').value, '后台遮罩开');
    expect(_link(tester, '/settings/display').value, '2 列 · 作品标题');
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'save failure restores confirmed summaries and later success updates them',
    (tester) async {
      final repo = _Preferences();
      final c = await _mount(tester, repo);
      repo.writeGate = Completer<void>();
      final pending = c
          .read(appPreferencesProvider.notifier)
          .update(
            const AppPreferences(
              backgroundPrivacy: false,
              artworkDisplay: ArtworkDisplayPreferences(pureImages: true),
            ),
          );
      await tester.pumpAndSettle();
      expect(_link(tester, '/settings/history').value, isNull);
      expect(_link(tester, '/settings/display').value, isNull);
      repo.writeGate!.completeError(StateError('synthetic save failure'));
      await tester.pumpAndSettle();
      expect(await pending, isFalse);
      expect(_link(tester, '/settings/history').value, '后台遮罩开');
      expect(_link(tester, '/settings/display').value, '2 列 · 作品标题');
      repo.writeGate = null;
      await c
          .read(appPreferencesProvider.notifier)
          .update(
            const AppPreferences(
              backgroundPrivacy: false,
              artworkDisplay: ArtworkDisplayPreferences(pureImages: true),
            ),
          );
      await tester.pumpAndSettle();
      expect(_link(tester, '/settings/history').value, '后台遮罩关');
      expect(_link(tester, '/settings/display').value, '纯图模式');
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'display summary follows window class while preserving pure-image mode',
    (tester) async {
      final repo = _Preferences()
        ..value = const AppPreferences(
          artworkDisplay: ArtworkDisplayPreferences(
            compactColumns: 3,
            expandedColumns: 5,
            showTitle: false,
            showAuthor: false,
          ),
        );
      final c = await _mount(tester, repo);
      expect(_link(tester, '/settings/display').value, '3 列');
      tester.view.physicalSize = const Size(1024, 988);
      await tester.pumpAndSettle();
      expect(_link(tester, '/settings/display').value, '5 列');
      await c
          .read(appPreferencesProvider.notifier)
          .update(
            repo.value.copyWith(
              artworkDisplay: repo.value.artworkDisplay.copyWith(
                pureImages: true,
              ),
            ),
          );
      await tester.pumpAndSettle();
      expect(_link(tester, '/settings/display').value, '纯图模式');
      tester.view.physicalSize = const Size(320, 640);
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('作品展示'));
      expect(_link(tester, '/settings/display').value, '纯图模式');
      expect(tester.takeException(), isNull);
    },
  );
}

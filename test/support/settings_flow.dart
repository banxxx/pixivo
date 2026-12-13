import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/app/app.dart';
import 'package:pixivo/app/providers.dart';
import 'package:pixivo/app/router.dart';
import 'package:pixivo/core/images/image_cache_service_provider.dart';
import 'package:pixivo/features/artworks/application/artwork_providers.dart';
import 'package:pixivo/features/artworks/data/demo_artwork_repository.dart';
import 'package:pixivo/features/artists/application/artist_providers.dart';
import 'package:pixivo/features/artists/data/demo_artist_repository.dart';
import 'package:pixivo/features/auth/application/auth_providers.dart';
import 'package:pixivo/features/settings/application/app_preferences_provider.dart';
import 'package:pixivo/features/settings/application/about_providers.dart';
import 'package:pixivo/features/settings/data/platform_app_info.dart';
import 'package:pixivo/features/settings/domain/app_preferences.dart';
import 'package:pixivo/features/settings/presentation/about_page.dart';
import 'package:pixivo/features/settings/presentation/appearance_page.dart';
import 'package:pixivo/features/spotlights/domain/spotlight.dart';
import 'package:pixivo/features/novels/application/novel_reading_providers.dart';
import 'package:pixivo/features/novels/domain/novel_reading.dart';

import 'image_loading.dart';
import 'settings_fakes.dart';
import 'novel_fakes.dart';

Future<ProviderContainer> mountSettingsApp(
  WidgetTester tester, {
  SyntheticAppPreferences? preferences,
  SyntheticReleases? releases,
  FakeNovelReadingRepository? reading,
  Future<bool> Function(Uri)? launch,
  Future<void> Function()? clear,
  Size size = const Size(390, 844),
  double scale = 1,
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  tester.platformDispatcher.textScaleFactorTestValue = scale;
  addTearDown(tester.view.resetDevicePixelRatio);
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  final c = ProviderContainer(
    overrides: [
      discoveryRepositoryOverride,
      artworkRepositoryProvider.overrideWithValue(DemoArtworkRepository()),
      artistRepositoryProvider.overrideWithValue(
        DemoArtistRepository(accountScope: 'demo-viewer'),
      ),
      currentUserIdProvider.overrideWithValue('demo-viewer'),
      appPreferencesRepositoryProvider.overrideWithValue(
        preferences ?? SyntheticAppPreferences(),
      ),
      if (reading != null)
        novelReadingRepositoryProvider.overrideWithValue(reading),
      releaseRepositoryProvider.overrideWithValue(
        releases ?? SyntheticReleases(),
      ),
      appBuildInfoProvider.overrideWith(
        (_) async => const AppBuildInfo('1.0.0', '1'),
      ),
      externalLinkLauncherProvider.overrideWithValue(
        launch ?? (_) async => true,
      ),
      networkAccessProvider.overrideWith(
        (_) => Stream.value(NetworkAccess.wifi),
      ),
      if (clear != null) clearImageCacheProvider.overrideWithValue(clear),
    ],
  );
  addTearDown(c.dispose);
  await tester.pumpWidget(
    UncontrolledProviderScope(container: c, child: const PixivoApp()),
  );
  await settleImageWidgets(tester);
  return c;
}

Future<void> tapSettingsText(WidgetTester tester, String text) async {
  await tester.ensureVisible(find.text(text).last);
  await tester.pumpAndSettle();
  await tester.tap(find.text(text).last);
  await settleImageWidgets(tester);
}

void registerSettingsFlowTests() {
  testWidgets('direct supporting routes offer an explicit home destination', (
    tester,
  ) async {
    final c = await mountSettingsApp(tester);
    final router = c.read(appRouterProvider);
    for (final path in [
      '/settings',
      '/profile/edit',
      '/latest',
      '/spotlights',
      '/spotlights/invalid',
    ]) {
      router.go(path);
      await settleImageWidgets(tester);
      expect(router.canPop(), isFalse);
      if (path == '/profile/edit') {
        await tester.tap(find.byTooltip('返回'));
      } else if (path == '/spotlights' || path == '/latest') {
        await tester.tap(find.byTooltip('浏览推荐'));
      } else {
        await tester.tap(find.text('浏览推荐'));
      }
      await settleImageWidgets(tester);
      expect(find.byKey(const ValueKey('main-navigation-0')), findsOneWidget);
    }
    expect(tester.takeException(), isNull);
  });
  testWidgets(
    'appearance shares novel preferences and preserves values after a failed save',
    (tester) async {
      final reading = FakeNovelReadingRepository();
      final c = await mountSettingsApp(tester, reading: reading);
      c.read(appRouterProvider).push('/settings/appearance');
      await settleImageWidgets(tester);
      await tapSettingsText(tester, '字体大小');
      await tester.tap(find.byTooltip('增大小说字号'));
      await tapSettingsText(tester, '完成');
      await tester.pumpAndSettle();
      expect(reading.library.preferences.fontSize, 20);
      await tester.tap(find.byKey(const ValueKey('reading-theme-sepia')));
      await tester.pumpAndSettle();
      expect(reading.library.preferences.theme, NovelTheme.sepia);
      reading.failSave = true;
      await tapSettingsText(tester, '字体大小');
      await tester.tap(find.byTooltip('增大小说字号'));
      await tapSettingsText(tester, '完成');
      await tester.pumpAndSettle();
      expect(reading.library.preferences.fontSize, 20);
      expect(find.text('阅读设置未保存，请重试'), findsOneWidget);
      reading.failSave = false;
      await tapSettingsText(tester, '重试');
      expect(c.read(novelReadingProvider).library!.preferences.fontSize, 21);
      expect(
        c.read(novelReadingProvider).library!.preferences.theme,
        NovelTheme.sepia,
      );
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets('settings theme and language save while cancel discards draft', (
    tester,
  ) async {
    final repo = SyntheticAppPreferences(),
        c = await mountSettingsApp(tester, preferences: repo),
        router = c.read(appRouterProvider);
    router.push('/settings');
    await settleImageWidgets(tester);
    await tapSettingsText(tester, '外观与语言');
    await tapSettingsText(tester, '深色');
    expect(repo.value.appearance, AppAppearance.dark);
    expect(
      Theme.of(tester.element(find.byType(AppearancePage))).brightness,
      Brightness.dark,
    );
    await tapSettingsText(tester, '内容语言');
    await tapSettingsText(tester, '日本語优先');
    await tester.tap(find.byTooltip('关闭'));
    await settleImageWidgets(tester);
    expect(repo.value.contentLanguage, ContentLanguage.simplifiedChinese);
    await tapSettingsText(tester, '内容语言');
    await tapSettingsText(tester, 'English 优先');
    await tapSettingsText(tester, '完成');
    expect(repo.value.contentLanguage, ContentLanguage.english);
    await tapSettingsText(tester, '减少动态效果');
    await tapSettingsText(tester, '减少动态效果');
    await tapSettingsText(tester, '完成');
    expect(
      MediaQuery.disableAnimationsOf(
        tester.element(find.byType(AppearancePage)),
      ),
      true,
    );
    expect(tester.takeException(), null);
  });
  testWidgets('failed preference save keeps current theme and can retry', (
    tester,
  ) async {
    final repo = SyntheticAppPreferences()..fail = true;
    final c = await mountSettingsApp(tester, preferences: repo);
    c.read(appRouterProvider).push('/settings/appearance');
    await settleImageWidgets(tester);
    await tapSettingsText(tester, '深色');
    expect(find.text('设置未保存，已恢复原值'), findsOneWidget);
    expect(repo.value.appearance, AppAppearance.system);
    repo.fail = false;
    await tapSettingsText(tester, '重试');
    expect(repo.value.appearance, AppAppearance.dark);
  });
  testWidgets(
    'cache cleanup needs confirmation and retains retry after failure',
    (tester) async {
      var calls = 0;
      final c = await mountSettingsApp(
        tester,
        clear: () async {
          calls++;
          if (calls == 1) throw StateError('synthetic');
        },
      );
      c.read(appRouterProvider).push('/settings/storage');
      await settleImageWidgets(tester);
      await tapSettingsText(tester, '缓存管理');
      await tapSettingsText(tester, '取消');
      expect(calls, 0);
      await tapSettingsText(tester, '缓存管理');
      await tapSettingsText(tester, '清除缓存');
      expect(find.text('缓存清除失败，请重试'), findsOneWidget);
      await tapSettingsText(tester, '重试');
      expect(find.text('图片缓存已清除'), findsOneWidget);
      expect(calls, 2);
    },
  );
  testWidgets(
    'about reads installed version checks only on tap and opens verified release',
    (tester) async {
      final launched = <Uri>[], release = SyntheticReleases();
      final c = await mountSettingsApp(
        tester,
        releases: release,
        launch: (u) async {
          launched.add(u);
          return false;
        },
      );
      c.read(appRouterProvider).push('/settings/about');
      await settleImageWidgets(tester);
      expect(find.text('1.0.0 (1)'), findsOneWidget);
      expect(release.calls, 0);
      await tapSettingsText(tester, '检查更新');
      expect(find.byType(UpdatePage), findsOneWidget);
      expect(release.calls, 0);
      await tester.tap(find.widgetWithText(FilledButton, '检查更新'));
      await settleImageWidgets(tester);
      expect(release.calls, 1);
      expect(find.byKey(const ValueKey('release-dialog')), findsOneWidget);
      await tapSettingsText(tester, '稍后再说');
      expect(find.text('发现新版本 v1.1.0'), findsOneWidget);
      await tapSettingsText(tester, '查看发布页面');
      expect(launched.single.path, '/banxxx/pixivo/releases/tag/v1.1.0');
      expect(find.text('无法打开页面，请重试'), findsOneWidget);
    },
  );
  testWidgets('profile edit is read only and failed launch permits retry', (
    tester,
  ) async {
    final launched = <Uri>[];
    final c = await mountSettingsApp(
      tester,
      launch: (u) async {
        launched.add(u);
        return launched.length > 1;
      },
    );
    c.read(appRouterProvider).push('/profile/edit');
    await settleImageWidgets(tester);
    expect(find.byType(TextField), findsNothing);
    await tapSettingsText(tester, '前往 Pixiv 编辑');
    expect(find.text('无法打开页面，请重试'), findsOneWidget);
    await tapSettingsText(tester, '前往 Pixiv 编辑');
    expect(
      launched.every(
        (u) => u == Uri.https('www.pixiv.net', '/settings/profile'),
      ),
      true,
    );
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await settleImageWidgets(tester);
    await tester.drag(find.byType(ListView).last, const Offset(0, 300));
    await settleImageWidgets(tester);
    expect(tester.takeException(), null);
  });
  testWidgets(
    'spotlight local article links artwork and online article opens official page',
    (tester) async {
      final launched = <Uri>[];
      final c = await mountSettingsApp(
        tester,
        launch: (u) async {
          launched.add(u);
          return true;
        },
      );
      final router = c.read(appRouterProvider);
      router.push('/spotlights');
      await settleImageWidgets(tester);
      await tapSettingsText(tester, '从窗边望向远方');
      expect(find.textContaining('这里展示用于验证'), findsOneWidget);
      await tapSettingsText(tester, '夜行电车');
      expect(find.byTooltip('看图设置'), findsOneWidget);
      router.push(
        '/spotlights/920001',
        extra: SpotlightArticle(
          id: '920001',
          title: '合成远端标题',
          url: Uri.https('www.pixivision.net', '/zh/a/920001'),
        ),
      );
      await settleImageWidgets(tester);
      await tapSettingsText(tester, '打开官方文章');
      expect(launched.single.host, 'www.pixivision.net');
      router.push('/spotlights/invalid');
      await settleImageWidgets(tester);
      expect(find.text('文章地址无效，请返回特辑列表'), findsOneWidget);
      expect(tester.takeException(), null);
    },
  );
  testWidgets('settings stay usable at narrow width and large text', (
    tester,
  ) async {
    final c = await mountSettingsApp(
      tester,
      size: const Size(320, 568),
      scale: 1.8,
    );
    final router = c.read(appRouterProvider);
    for (final path in [
      '/settings',
      '/settings/appearance',
      '/settings/language',
      '/settings/network',
      '/settings/storage',
      '/settings/about',
      '/settings/privacy',
      '/settings/feedback',
    ]) {
      router.go(path);
      await settleImageWidgets(tester);
      expect(tester.takeException(), null);
    }
  });
}

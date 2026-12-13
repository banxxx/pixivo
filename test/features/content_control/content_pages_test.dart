import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/app/theme/app_theme.dart';
import 'package:pixivo/features/artists/application/artist_providers.dart';
import 'package:pixivo/features/artists/data/demo_artist_repository.dart';
import 'package:pixivo/core/errors/app_failure.dart';
import 'package:pixivo/features/artworks/domain/artist.dart';
import 'package:pixivo/features/artworks/domain/artwork.dart';
import 'package:pixivo/features/artworks/domain/image_variants.dart';
import 'package:pixivo/features/auth/application/auth_providers.dart';
import 'package:pixivo/features/comments/application/comment_providers.dart';
import 'package:pixivo/features/comments/domain/comment.dart';
import 'package:pixivo/features/comments/presentation/comments_page.dart';
import 'package:pixivo/features/content_control/application/content_control_providers.dart';
import 'package:pixivo/features/content_control/application/official_mute_provider.dart';
import 'package:pixivo/features/content_control/domain/content_controls.dart';
import 'package:pixivo/features/content_control/presentation/artwork_content_guard.dart';
import 'package:pixivo/features/content_control/presentation/blocking_management_page.dart';
import 'package:pixivo/features/content_control/presentation/content_preferences_page.dart';
import 'package:pixivo/features/content_control/presentation/content_settings_components.dart';
import 'package:pixivo/features/content_control/presentation/hidden_rules_page.dart';

import '../../support/content_fakes.dart';

void main() {
  const query = CommentQuery('100000001');
  late SyntheticComments comments;
  late SyntheticContentControls local;
  late SyntheticAccountContent account;
  late SyntheticOfficialMute mute;
  late ProviderContainer container;
  setUp(() {
    comments = SyntheticComments();
    local = SyntheticContentControls();
    account = SyntheticAccountContent();
    mute = SyntheticOfficialMute();
    container = ProviderContainer(
      overrides: [
        artistRepositoryProvider.overrideWithValue(
          DemoArtistRepository(artworks: const []),
        ),
        commentRepositoryProvider.overrideWithValue(comments),
        contentControlsRepositoryProvider.overrideWithValue(local),
        accountContentRepositoryProvider.overrideWithValue(account),
        officialMuteRepositoryProvider.overrideWithValue(mute),
        currentUserIdProvider.overrideWithValue('200000001'),
      ],
    );
  });
  tearDown(() => container.dispose());
  Future<void> mount(
    WidgetTester tester,
    Widget page, {
    double scale = 1,
    Size size = const Size(390, 844),
    double keyboard = 0,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          theme: AppTheme.light,
          locale: const Locale('zh', 'CN'),
          supportedLocales: const [Locale('zh', 'CN')],
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(
              textScaler: TextScaler.linear(scale),
              viewInsets: EdgeInsets.only(bottom: keyboard),
            ),
            child: child!,
          ),
          home: page,
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('comments retain unavailable rows and missing stamp fallback', (
    tester,
  ) async {
    comments.items[query] = const [
      Comment(
        id: '1',
        author: Artist(name: '合成读者'),
        text: '合成留言',
      ),
      Comment(id: '2', author: Artist(), text: ''),
      Comment(
        id: '3',
        author: Artist(name: '表情读者'),
        text: '',
        stamp: CommentStamp(id: '101'),
      ),
    ];
    await mount(tester, const CommentsPage(query: query));
    expect(find.text('合成留言'), findsOneWidget);
    expect(find.text('评论已删除或暂时不可用'), findsOneWidget);
    expect(find.text('表情 101'), findsOneWidget);
    expect(
      tester.getBottomLeft(find.byKey(const ValueKey('comment-input-bar'))).dy,
      greaterThan(790),
    );
    expect(tester.takeException(), isNull);
  });
  testWidgets(
    'permission failure leaves the text editable and retry succeeds',
    (tester) async {
      comments.writeFailure = AppFailureKind.permissionDenied;
      await mount(tester, const CommentsPage(query: query));
      await tester.tap(find.byKey(const ValueKey('comment-open-composer')));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const ValueKey('comment-input')),
        '合成草稿',
      );
      await tester.pump();
      await tester.tap(find.text('发送评论'));
      await tester.pumpAndSettle();
      expect(
        tester.widget<TextField>(find.byType(TextField)).controller?.text,
        '合成草稿',
      );
      expect(tester.widget<TextField>(find.byType(TextField)).enabled, isTrue);
      comments.writeFailure = null;
      await tester.pump();
      await tester.tap(find.text('发送评论'));
      await tester.pumpAndSettle();
      expect(find.text('评论已发送'), findsOneWidget);
      expect(find.text('合成草稿'), findsOneWidget);
      expect(comments.writes, 2);
    },
  );
  testWidgets(
    'uncertain submission stays locked until the duplicate risk dialog is confirmed',
    (tester) async {
      comments.writeFailure = AppFailureKind.timeout;
      await mount(tester, const CommentsPage(query: query));
      await tester.tap(find.byKey(const ValueKey('comment-open-composer')));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const ValueKey('comment-input')),
        '待核对草稿',
      );
      await tester.pump();
      await tester.tap(find.text('发送评论'));
      await tester.pumpAndSettle();
      expect(find.text('核对发送结果'), findsNWidgets(2));
      expect(tester.widget<TextField>(find.byType(TextField)).enabled, isFalse);
      await tester.tap(find.text('核对发送结果').last);
      await tester.pumpAndSettle();
      expect(comments.writes, 1);
      await tester.tap(find.text('结束核对'));
      await tester.pumpAndSettle();
      expect(find.text('结束本次发送核对？'), findsOneWidget);
      await tester.tap(find.text('保留草稿，结束核对'));
      await tester.pumpAndSettle();
      expect(tester.widget<TextField>(find.byType(TextField)).enabled, isTrue);
      expect(comments.writes, 1);
    },
  );
  testWidgets('stamp errors can retry and select a text fallback stamp', (
    tester,
  ) async {
    comments.failStamps = true;
    await mount(tester, const CommentsPage(query: query));
    await tester.tap(find.byKey(const ValueKey('comment-open-composer')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('comment-stamp-picker')));
    await tester.pumpAndSettle();
    expect(find.text('表情加载失败，重试'), findsOneWidget);
    comments.failStamps = false;
    await tester.tap(find.text('表情加载失败，重试'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('表情 101'));
    await tester.pumpAndSettle();
    expect(find.text('已选择表情 101'), findsOneWidget);
    await tester.pump();
    await tester.tap(find.text('发送评论'));
    await tester.pumpAndSettle();
    expect(comments.items[query]?.single.stamp?.id, '101');
  });
  testWidgets(
    'small comment viewport tolerates double text size, keyboard and uncertain result',
    (tester) async {
      comments.writeFailure = AppFailureKind.timeout;
      await mount(
        tester,
        const CommentsPage(query: query),
        scale: 2,
        size: const Size(320, 640),
        keyboard: 240,
      );
      await tester.tap(find.byKey(const ValueKey('comment-open-composer')));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const ValueKey('comment-input')),
        '小屏幕草稿',
      );
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.byKey(const ValueKey('comment-submit')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('comment-submit')));
      await tester.pumpAndSettle();
      expect(
        container.read(commentSubmissionProvider(query)).isUncertain,
        isTrue,
      );
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets(
    'restricted mode disables local sensitive controls without changing their values',
    (tester) async {
      local.value = LocalContentControls(
        reduceSensitive: true,
        confirmSensitive: false,
      );
      account.value = const AccountContentPreferences(
        showAi: true,
        restrictedMode: true,
      );
      await mount(tester, const ContentPreferencesPage());
      await tester.ensureVisible(
        find.byKey(const ValueKey('local-reduce-sensitive')),
      );
      final reduce = tester.widget<ContentSettingsRow>(
        find.byKey(const ValueKey('local-reduce-sensitive')),
      );
      final confirm = tester.widget<ContentSettingsRow>(
        find.byKey(const ValueKey('local-confirm-sensitive')),
      );
      expect(reduce.value, isTrue);
      expect(reduce.onChanged, isNull);
      expect(confirm.value, isFalse);
      expect(confirm.onChanged, isNull);
    },
  );
  testWidgets(
    'policy controls and local management scroll at 320 with double text size',
    (tester) async {
      await mount(
        tester,
        const ContentPreferencesPage(),
        scale: 2,
        size: const Size(320, 720),
      );
      await tester.scrollUntilVisible(find.text('屏蔽管理'), 280);
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets('O9 toggles persist and a failed save keeps its original value', (
    tester,
  ) async {
    await mount(tester, const ContentPreferencesPage());
    final toggle = find.byKey(const ValueKey('local-hide-bookmarked'));
    local.failWrite = true;
    await tester.tap(toggle);
    await tester.pumpAndSettle();
    expect(local.value.hideBookmarked, isFalse);
    expect(find.text('保存失败，已保留原设置'), findsOneWidget);
    local.failWrite = false;
    await tester.ensureVisible(toggle);
    await tester.tap(toggle);
    await tester.pumpAndSettle();
    expect(local.value.hideBookmarked, isTrue);
    expect(tester.widget<ContentSettingsRow>(toggle).value, isTrue);
  });
  testWidgets(
    'O9 failed remote verification locks official controls and rereads without replaying',
    (tester) async {
      await mount(tester, const ContentPreferencesPage());
      account.failRead = true;
      final toggle = find.byKey(const ValueKey('account-show-ai'));
      await tester.tap(toggle);
      await tester.pumpAndSettle();
      expect(find.text('保存结果尚未确认'), findsOneWidget);
      expect(tester.widget<ContentSettingsRow>(toggle).onChanged, isNull);
      expect(account.writes, 1);
      account.failRead = false;
      await tester.tap(find.text('重新读取'));
      await tester.pumpAndSettle();
      expect(tester.widget<ContentSettingsRow>(toggle).value, isFalse);
      expect(tester.widget<ContentSettingsRow>(toggle).onChanged, isNotNull);
      expect(account.writes, 1);
    },
  );
  testWidgets(
    'O9 unreadable local policy blocks writes and explicit retry restores controls',
    (tester) async {
      local.failRead = true;
      await mount(tester, const ContentPreferencesPage());
      final toggle = find.byKey(const ValueKey('local-hide-bookmarked'));
      expect(tester.widget<ContentSettingsRow>(toggle).onChanged, isNull);
      expect(local.writes, 0);
      local.failRead = false;
      await tester.tap(find.text('重新读取'));
      await tester.pumpAndSettle();
      expect(tester.widget<ContentSettingsRow>(toggle).onChanged, isNotNull);
    },
  );
  testWidgets(
    'local AI remains editable in blocking management without changing remote preference',
    (tester) async {
      await mount(tester, const BlockingManagementPage());
      await tester.tap(find.byKey(const ValueKey('local-hide-ai')));
      await tester.pumpAndSettle();
      expect(local.value.hideAi, isTrue);
      expect(account.writes, 0);
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets('removing and undoing a hidden rule restores the same rule', (
    tester,
  ) async {
    final rule = HiddenContentRule(kind: HiddenContentKind.tag, value: '合成标签');
    local.value = LocalContentControls(rules: [rule]);
    await mount(tester, const HiddenRulesPage());
    await tester.tap(find.text('解除'));
    await tester.pumpAndSettle();
    expect(local.value.rules, isEmpty);
    await tester.tap(find.text('撤销'));
    await tester.pumpAndSettle();
    expect(local.value.rules, [rule]);
  });
  testWidgets(
    'official mute add sheet opens empty and account quota links to local rules',
    (tester) async {
      await mount(tester, const BlockingManagementPage());
      await tester.tap(find.text('官方屏蔽'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('添加'));
      await tester.pumpAndSettle();
      expect(find.text('添加官方屏蔽'), findsOneWidget);
      expect(tester.takeException(), isNull);
      Navigator.of(tester.element(find.text('添加官方屏蔽'))).pop();
      await tester.pumpAndSettle();
      mute.limit = 0;
      await container.read(officialMuteProvider.notifier).refresh();
      await tester.pumpAndSettle();
      await tester.tap(find.text('配额已满，改用本地屏蔽'));
      await tester.pumpAndSettle();
      expect(find.byTooltip('添加本地规则'), findsOneWidget);
      expect(find.textContaining('还没有本地屏蔽规则'), findsOneWidget);
    },
  );
  testWidgets('hidden image subtree is only built after an explicit reveal', (
    tester,
  ) async {
    final artwork = Artwork(
      id: '100000001',
      title: '合成',
      artist: const Artist(),
      images: const ImageVariants(),
    );
    local.value = LocalContentControls(
      rules: [
        HiddenContentRule(kind: HiddenContentKind.artwork, value: artwork.id),
      ],
    );
    var builds = 0;
    await mount(
      tester,
      Scaffold(
        body: ArtworkContentGuard(
          artwork: artwork,
          child: Builder(
            builder: (_) {
              builds++;
              return const Text('合成图片子树');
            },
          ),
        ),
      ),
    );
    expect(builds, 0);
    await tester.tap(find.text('显示'));
    await tester.pumpAndSettle();
    expect(builds, 1);
    expect(find.text('合成图片子树'), findsOneWidget);
  });
}

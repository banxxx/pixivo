import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/app/providers.dart';
import 'package:pixivo/app/settings_providers.dart';
import 'package:pixivo/app/theme/app_theme.dart';
import 'package:pixivo/core/config/app_data_mode.dart';
import 'package:pixivo/features/artworks/application/bookmark_controller.dart';
import 'package:pixivo/features/artworks/data/demo_artwork_repository.dart';
import 'package:pixivo/features/artworks/presentation/widgets/bookmark_edit_sheet.dart';
import 'package:pixivo/features/auth/application/demo_app_lock.dart';
import 'package:pixivo/features/auth/application/demo_draft_recovery.dart';
import 'package:pixivo/features/auth/presentation/account_page.dart';
import 'package:pixivo/features/comments/application/comment_providers.dart';
import 'package:pixivo/features/comments/domain/comment.dart';
import 'package:pixivo/features/comments/presentation/comment_composer_sheet.dart';
import 'package:pixivo/features/comments/presentation/novel_comment_composer.dart';
import 'package:pixivo/features/novels/application/novel_providers.dart';
import 'package:pixivo/features/novels/presentation/novel_bookmark_sheet.dart';
import 'package:pixivo/features/novels/presentation/novel_detail_modals.dart';
import 'package:pixivo/features/settings/application/demo_image_transfer.dart';
import 'package:pixivo/features/settings/application/image_probe_controller.dart';
import 'package:pixivo/features/settings/application/image_source_controller.dart';
import 'package:pixivo/features/settings/presentation/network_settings_page.dart';
import 'package:pixivo/features/translation/application/translation_controller.dart';
import 'package:pixivo/features/translation/domain/translation_configuration.dart';
import 'package:pixivo/features/translation/presentation/translation_settings_page.dart';
import 'package:pixivo/l10n/app_strings.dart';
import 'package:pixivo/shared/widgets/app_modal.dart';

import 'support/closeout_preview.dart';
import 'support/image_loading.dart';

Finder _key(String value) => find.byKey(ValueKey(value));

class _Preview {
  _Preview(this.t);
  final WidgetTester t;
  final boundary = GlobalKey();
  final nav = GlobalKey<NavigatorState>();
  final c = ProviderContainer(
    overrides: [
      ...demoInteractionOverrides,
      ...demoSettingsOverrides,
      artworkRepositoryOverride,
      artistRepositoryOverride,
      demoCurrentUserIdOverride,
    ],
  );
  Future<void> mount(Widget page, {bool narrow = false}) async {
    await prepareCloseoutView(t, narrow: narrow);
    addTearDown(() async {
      await t.pumpWidget(const SizedBox.shrink());
      c.dispose();
    });
    await t.pumpWidget(
      UncontrolledProviderScope(
        container: c,
        child: MaterialApp(
          navigatorKey: nav,
          theme: narrow ? AppTheme.dark : AppTheme.light,
          debugShowCheckedModeBanner: false,
          locale: const Locale('zh', 'CN'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: const [
            AppLocalizations.delegate,
            ...GlobalMaterialLocalizations.delegates,
          ],
          builder: (_, child) => RepaintBoundary(key: boundary, child: child),
          home: page,
        ),
      ),
    );
    await settleImageWidgets(t);
  }

  Future<void> mountNovel() async {
    await mount(
      Scaffold(
        body: Consumer(
          builder: (context, ref, _) {
            final novel = ref
                .watch(novelDetailProvider('810001'))
                .asData
                ?.value;
            if (novel != null) ref.watch(novelGateProvider(novel));
            return const SizedBox.shrink();
          },
        ),
      ),
    );
    expect(
      c.read(commentWriteAccessProvider(const CommentQuery.novel('810001'))),
      isTrue,
    );
  }

  BuildContext get context => nav.currentState!.overlay!.context;
  Future<void> tap(Object item, {bool settle = true}) async {
    final finder = item is Finder ? item : _key(item as String);
    expect(finder, findsOneWidget);
    if (finder.hitTestable().evaluate().isEmpty) {
      await t.ensureVisible(finder);
      await t.pumpAndSettle();
    }
    await t.tap(finder);
    await t.pump();
    if (settle) await t.pumpAndSettle();
  }

  Future<void> shot(String name, [List<String> keys = const []]) async {
    await closeoutShot(t, boundary, 's21-settings-$name');
    for (final key in keys) {
      final r = t.getRect(_key(key));
      debugPrint('RECT $name $key ${r.left} ${r.top} ${r.width} ${r.height}');
    }
  }

  String input(String key) => t.widget<TextField>(_key(key)).controller!.text;
  Future<void> recover(String key) async {
    await t.enterText(_key(key), '星空');
    await tap('demo-expire');
    expect(input(key), isEmpty);
    await tap('demo-relogin');
    expect(input(key), '星空');
  }
}

void main() {
  test('online defaults keep demo capabilities closed', () {
    final c = ProviderContainer(
      overrides: [
        appDataModeProvider.overrideWithValue(AppDataMode.online),
        ...demoInteractionOverrides,
        ...demoSettingsOverrides,
      ],
    );
    addTearDown(c.dispose);
    expect(c.read(translationPreviewProvider), isNull);
    expect(c.read(imageProbeCatalogProvider).sources, isEmpty);
    expect(c.read(demoDraftOwnerProvider), isNull);
    c.read(demoAppLockProvider.notifier).setEnabled(true);
    expect(c.read(demoAppLockProvider).enabled, isFalse);
    for (final protocol in TranslationProtocol.values.skip(1)) {
      expect(
        TranslationVendor(
          id: 'test',
          name: 'sample',
          baseUrl: 'https://example.invalid',
          protocol: protocol,
        ).supported,
        isFalse,
      );
    }
  });
  testWidgets('mirrors selection fallback download and sample editor', (
    t,
  ) async {
    final p = _Preview(t);
    await p.mount(const NetworkSettingsPage());
    final c = p.c;
    final probe = c.read(imageProbeControllerProvider.notifier);
    expect(c.read(imageProbeControllerProvider).running, isTrue);
    await p.tap('network-probe-action');
    expect(c.read(imageProbeControllerProvider).running, isFalse);
    await p.tap('network-probe-action');
    await t.pump(const Duration(seconds: 3));
    expect(c.read(imageProbeControllerProvider).available, 2);
    await p.shot('network-aligned', [
      'network-source-group',
      'network-probe-summary',
      'network-source-sample1',
      'network-source-sample2',
      'network-source-sample3',
      'network-browsing-group',
    ]);
    await p.tap('select-source-sample2');
    await p.tap('network-probe-action');
    await t.pump(const Duration(seconds: 3));
    expect(c.read(imageProbeControllerProvider).available, 3);
    expect(
      c.read(imageSourceControllerProvider).selection.selectedId,
      'sample2',
    );
    expect(c.read(imageRoutePlanProvider)!.selection.selectedId, 'official');
    await p.tap('demo-route-failure');
    expect(c.read(imageSourceControllerProvider).result!.actualId, 'sample1');
    await p.tap('demo-download');
    expect(c.read(demoImageTransferProvider), DemoDownloadPhase.failed);
    await p.shot('transfer-aligned');
    await p.tap('demo-download');
    expect(c.read(demoImageTransferProvider), DemoDownloadPhase.complete);
    await p.tap(find.text('失败时自动换源'));
    await p.tap('demo-route-failure');
    expect(c.read(imageSourceControllerProvider).result!.failed, isTrue);
    await p.tap('network-reload-images');
    expect(c.read(imageSourceControllerProvider).result, isNull);
    await p.tap(find.text('添加自定义镜像'));
    await p.tap('mirror-test');
    await t.pump(const Duration(seconds: 1));
    await p.shot('custom-aligned');
    await p.tap('mirror-save');
    expect(
      c.read(imageSourceControllerProvider).configuration!.sources,
      hasLength(1),
    );
    expect(
      c.read(imageRoutePlanProvider)!.registry.sources.single.id,
      'official',
    );
    probe.setForeground(false);
  });
  testWidgets('protocol picker test retry and activate without credentials', (
    t,
  ) async {
    final p = _Preview(t);
    await p.mount(const TranslationSettingsPage());
    await p.tap(find.text('添加厂商'));
    await p.tap(find.text('Anthropic'));
    expect(t.widget<TextField>(_key('translation-key')).enabled, isFalse);
    await p.shot('vendor', [
      'translation-heading',
      'translation-config',
      'translation-save',
      'translation-test',
    ]);
    await p.tap(find.text('接口协议'));
    await p.tap(find.text('OpenAI Responses'));
    await p.shot('protocol', ['translation-sheet']);
    await p.tap(find.text('使用此协议'));
    final c = p.c;
    expect(
      c.read(translationControllerProvider).draft!.protocol,
      TranslationProtocol.responses,
    );
    await p.tap('translation-test');
    await t.pump(const Duration(seconds: 1));
    expect(
      c.read(translationControllerProvider).failure,
      TranslationFailure.timeout,
    );
    await p.tap(find.text('重新测试'));
    await t.pump(const Duration(seconds: 1));
    await p.shot('passed', ['translation-sheet']);
    await p.tap(find.text('保存并使用'));
    expect(
      c.read(translationControllerProvider).directory.active?.tested,
      isTrue,
    );
    final controller = c.read(translationControllerProvider.notifier);
    controller.change(protocol: TranslationProtocol.gemini);
    expect(
      c.read(translationControllerProvider).draft!.selectedModel,
      contains('gemini'),
    );
    expect(c.read(translationControllerProvider).draft!.tested, isFalse);
  });
  testWidgets(
    'novel draft returns once and expires or clears without sending',
    (t) async {
      final p = _Preview(t);
      const query = CommentQuery.novel('810001');
      await p.mountNovel();
      showAppDialog<bool>(
        context: p.context,
        useSafeArea: false,
        barrierDismissible: false,
        builder: (_) => const NovelCommentComposer(query: query),
      );
      await settleImageWidgets(t);
      final provider = commentSubmissionProvider(query);
      await t.enterText(_key('comment-input'), '示例草稿');
      await p.tap('demo-expire');
      expect(p.c.read(provider).draft.isValid, isFalse);
      await p.shot('recovery', ['demo-recovery-dialog']);
      await p.tap('demo-relogin', settle: false);
      await p.tap('demo-relogin');
      expect(_key('demo-recovery-dialog'), findsOneWidget);
      await p.tap('demo-relogin');
      expect(p.c.read(provider).phase, CommentSubmissionPhase.idle);
      expect(p.input('comment-input'), '示例草稿');
      for (final decision in ['otherAccount', 'expired', 'discard']) {
        await t.enterText(_key('comment-input'), '示例草稿');
        await p.tap('demo-expire');
        await p.tap('demo-$decision');
        if (decision != 'discard') await p.tap('demo-relogin');
        expect(p.c.read(provider).draft.isValid, isFalse);
        expect(p.input('comment-input'), isEmpty);
      }
      final owner = p.c.read(demoDraftOwnerProvider)!;
      final lease = DemoDraftLease(owner, query, 'sample', () {});
      expect(
        lease.take(DraftDecision.sameAccount, owner, query, allowed: false),
        isNull,
      );
      expect(
        lease.take(DraftDecision.sameAccount, owner, query, allowed: true),
        isNull,
      );
    },
  );
  testWidgets('artwork comment and bookmark return to their own sheets', (
    t,
  ) async {
    final p = _Preview(t);
    await p.mount(const Scaffold());
    showAppBottomSheet<void>(
      context: p.context,
      showDragHandle: false,
      builder: (_) => const CommentComposerSheet(query: CommentQuery('lace')),
    );
    await settleImageWidgets(t);
    await p.recover('comment-input');
    p.nav.currentState!.pop();
    await t.pumpAndSettle();
    final artwork = DemoArtworkRepository.artworks.firstWhere(
      (a) => a.id == 'lace',
    );
    showBookmarkEditor(p.context, artwork: artwork, editing: false);
    await settleImageWidgets(t);
    await p.tap('bookmark-visibility-private');
    final revision = p.c.read(bookmarkProvider('lace')).revision;
    await p.recover('bookmark-tag-input');
    expect(p.c.read(bookmarkProvider('lace')).revision, revision);
    await p.shot('bookmark-final', ['bookmark-editor-sheet']);
  });
  testWidgets('novel bookmark draft restores tags and does not submit', (
    t,
  ) async {
    final p = _Preview(t);
    await p.mountNovel();
    final novel = await p.c.read(novelDetailProvider('810001').future);
    const key = (kind: NovelActionKind.bookmark, id: '810001');
    expect(await p.c.read(novelActionProvider(key).notifier).verify(), isTrue);
    final prior = p.c.read(novelActionProvider(key));
    showAppBottomSheet<void>(
      context: p.context,
      showDragHandle: false,
      builder: (_) => NovelModalGuard(
        novel: novel,
        child: NovelBookmarkSheet(novel: novel),
      ),
    );
    await settleImageWidgets(t);
    await p.recover('novel-bookmark-tags');
    expect(p.c.read(novelActionProvider(key)), same(prior));
    expect(find.text('银月'), findsOneWidget);
    expect(
      t.getBottomLeft(find.text(defaultAppStrings.novelBookmarkPublicNote)).dy,
      lessThanOrEqualTo(t.getTopLeft(_key('novel-bookmark-save')).dy - 4),
    );
    await p.shot('novel-aligned', ['novel-bookmark-sheet']);
  });
  testWidgets('app lock biometric cancel failure retry and return', (t) async {
    final p = _Preview(t);
    await p.mount(const AccountPage());
    await p.tap('demo-lock-switch');
    await p.tap('demo-biometric-switch');
    await p.shot('security', [
      'demo-lock-setting',
      'demo-biometric-setting',
      'demo-lock-start',
    ]);
    await p.tap('demo-lock-start');
    await p.tap('demo-verify', settle: false);
    await p.tap('demo-verify');
    await p.tap('demo-verify');
    expect(find.text(defaultAppStrings.demoLockFailed), findsOneWidget);
    await p.shot('lock', ['demo-verify']);
    await p.tap('demo-verify');
    expect(_key('demo-lock-start'), findsOneWidget);
    await p.tap('demo-lock-switch');
    expect(p.c.read(demoAppLockProvider).biometric, isFalse);
  });
  testWidgets('compact dark lock walkthrough remains dismissible', (t) async {
    final p = _Preview(t);
    await p.mount(const AccountPage(), narrow: true);
    await p.tap('demo-lock-switch');
    await p.tap('demo-lock-start');
    await p.shot('narrow-final');
    await p.tap('demo-lock-exit');
    expect(_key('demo-verify'), findsNothing);
  });
}

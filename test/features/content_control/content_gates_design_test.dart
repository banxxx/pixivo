import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/app/router.dart';
import 'package:pixivo/core/errors/app_failure.dart';
import 'package:pixivo/features/artworks/application/artwork_feed_controller.dart';
import 'package:pixivo/features/artworks/presentation/widgets/artwork_bookmark_control.dart';
import 'package:pixivo/features/artworks/presentation/widgets/artwork_grid.dart';
import 'package:pixivo/features/auth/application/auth_providers.dart';
import 'package:pixivo/features/content_control/application/content_control_providers.dart';
import 'package:pixivo/features/content_control/application/official_mute_provider.dart';
import 'package:pixivo/features/content_control/domain/content_controls.dart';
import 'package:pixivo/features/content_control/domain/official_mute.dart';
import 'package:pixivo/features/content_control/presentation/artwork_content_guard.dart';
import 'package:pixivo/features/settings/domain/app_preferences.dart';
import 'package:pixivo/features/settings/domain/artwork_display_preferences.dart';
import 'package:pixivo/shared/widgets/app_image.dart';

import '../../support/content_fakes.dart';
import '../../support/content_gates_fakes.dart';
import '../../support/viewer_fakes.dart';

void main() {
  late ContentGatesFixture f;
  Finder key(String value) => find.byKey(ValueKey(value));
  setUp(() => f = ContentGatesFixture());
  tearDown(() => f.dispose());
  Future<void> boot(
    WidgetTester t, {
    String route = '/search?word=万圣节',
    bool large = false,
  }) async {
    t.view.devicePixelRatio = 1;
    t.view.physicalSize = large ? const Size(320, 640) : const Size(390, 844);
    t.view.padding = const FakeViewPadding(top: 44, bottom: 34);
    addTearDown(t.view.reset);
    t.platformDispatcher.textScaleFactorTestValue = large ? 2 : 1;
    addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
    await f.mount(t, route: route);
  }

  Future<void> tap(WidgetTester t, String value) async {
    await t.ensureVisible(key(value));
    await t.tap(key(value));
    await settleViewer(t);
  }

  Future<void> confirmRemove(WidgetTester t) async {
    await tap(t, 'artist-mute-remove');
    await tap(t, 'blocking-confirm-mute');
  }

  testWidgets(
    'search removes official mute works without placeholders or image requests',
    (t) async {
      f.seed();
      await boot(t);
      final query = f.works.calls.first.$1;
      expect(
        f.container.read(artworkFeedProvider(query)).items.map((a) => a.id),
        ['950001', '950003', '950004', '950006'],
      );
      expect(key('artwork-open-950002'), findsNothing);
      expect(find.text('已屏蔽作品'), findsNothing);
      expect(
        f.images.requests.any((r) => r.$1.path == '/synthetic/1-preview.png'),
        isFalse,
      );
    },
  );

  testWidgets(
    'local card redacts title avatar and bookmark and retains a reveal action',
    (t) async {
      f.seed(hidden: true);
      await boot(t);
      final card = key('content-card-950003');
      expect(card, findsOneWidget);
      expect(
        find.descendant(of: card, matching: find.byType(AppImage)),
        findsNothing,
      );
      expect(
        find.descendant(
          of: card,
          matching: find.byType(ArtworkBookmarkControl),
        ),
        findsNothing,
      );
      expect(find.text('合成作品标题 3'), findsNothing);
      expect(find.text('本地私有标签'), findsNothing);
      expect(find.text('已本地屏蔽内容'), findsOneWidget);
      expect(
        t.getSize(key('content-reveal-950003')).height,
        greaterThanOrEqualTo(48),
      );
      expect(
        f.images.requests.any((r) => r.$1.path == '/synthetic/2-preview.png'),
        isFalse,
      );
      expect(
        f.images.requests.any(
          (r) => r.$1.path == '/synthetic/avatars/910003.png',
        ),
        isFalse,
      );
    },
  );

  testWidgets('reveal is temporary and does not remove or persist the rule', (
    t,
  ) async {
    f.seed(hidden: true);
    await boot(t);
    await tap(t, 'content-reveal-950003');
    expect(key('content-card-950003'), findsNothing);
    expect(find.text('合成作品标题 3'), findsOneWidget);
    expect(f.local.writes, 0);
    expect(f.local.value.rules, [gateLocalRule]);
    expect(f.container.read(contentControlsProvider).revealed, {'950003'});
    expect(
      f.images.requests.any((r) => r.$1.path == '/synthetic/2-preview.png'),
      isTrue,
    );
  });

  testWidgets(
    'saving another rule clears temporary reveal and restores redaction',
    (t) async {
      f.seed(hidden: true);
      await boot(t);
      await tap(t, 'content-reveal-950003');
      await f.container
          .read(contentControlsProvider.notifier)
          .addRule(
            HiddenContentRule(kind: HiddenContentKind.artwork, value: '950006'),
          );
      await settleViewer(t);
      expect(key('content-card-950003'), findsOneWidget);
      expect(find.text('合成作品标题 3'), findsNothing);
    },
  );

  testWidgets(
    'a retained reveal callback cannot grant permission after account replacement',
    (t) async {
      f.seed(hidden: true);
      await boot(t);
      final callback = t
          .widget<TextButton>(key('content-reveal-950003'))
          .onPressed!;
      f.container.read(viewerScopeProvider.notifier).change();
      await settleViewer(t);
      callback();
      await settleViewer(t);
      expect(f.container.read(contentControlsProvider).revealed, isEmpty);
      expect(
        f.container.read(artworkContentGateProvider(gateDetail(2).artwork)),
        ArtworkContentGate.localRule,
      );
    },
  );

  testWidgets(
    'a retained reveal callback cannot grant permission after local repository replacement',
    (t) async {
      f.seed(hidden: true);
      await boot(t);
      final callback = t
          .widget<TextButton>(key('content-reveal-950003'))
          .onPressed!;
      f.activeLocal = SyntheticContentControls()
        ..value = LocalContentControls(rules: [gateLocalRule]);
      f.container.invalidate(contentControlsRepositoryProvider);
      await settleViewer(t);
      callback();
      await settleViewer(t);
      expect(f.container.read(contentControlsProvider).revealed, isEmpty);
    },
  );

  testWidgets('local reveal refuses a later official mute', (t) async {
    f.seed(hidden: true);
    await boot(t);
    f.mute.entries.add(
      const OfficialMuteEntry(
        kind: OfficialMuteKind.artist,
        value: '910003',
        label: '合成本地作者',
      ),
    );
    await f.container.read(officialMuteProvider.notifier).refresh();
    expect(
      f.container
          .read(contentControlsProvider.notifier)
          .revealLocal(gateDetail(2).artwork),
      isFalse,
    );
    expect(f.container.read(contentControlsProvider).revealed, isEmpty);
  });

  testWidgets(
    'image guard works without artist repositories or platform adapters',
    (t) async {
      final local = SyntheticContentControls()
        ..value = LocalContentControls(rules: [gateLocalRule]);
      final container = ProviderContainer(
        overrides: [contentControlsRepositoryProvider.overrideWithValue(local)],
      );
      addTearDown(container.dispose);
      await t.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            home: Scaffold(
              body: ArtworkContentGuard(
                artwork: gateDetail(2).artwork,
                child: const Text('revealed synthetic child'),
              ),
            ),
          ),
        ),
      );
      await t.pumpAndSettle();
      expect(find.text('revealed synthetic child'), findsNothing);
      await t.tap(key('content-reveal-950003'));
      await t.pumpAndSettle();
      expect(find.text('revealed synthetic child'), findsOneWidget);
      expect(local.writes, 0);
    },
  );

  testWidgets(
    'restoration failure keeps the image child absent until explicit local reveal',
    (t) async {
      final local = SyntheticContentControls()
        ..value = LocalContentControls(rules: [gateLocalRule])
        ..failRead = true;
      final container = ProviderContainer(
        overrides: [contentControlsRepositoryProvider.overrideWithValue(local)],
      );
      addTearDown(container.dispose);
      await t.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            home: Scaffold(
              body: ArtworkContentGuard(
                artwork: gateDetail(2).artwork,
                child: const Text('revealed synthetic child'),
              ),
            ),
          ),
        ),
      );
      await t.pumpAndSettle();
      expect(find.text('revealed synthetic child'), findsNothing);
      expect(key('content-reveal-950003'), findsNothing);
      local.failRead = false;
      container.invalidate(contentControlsProvider);
      await t.pumpAndSettle();
      expect(find.text('revealed synthetic child'), findsNothing);
      await t.tap(key('content-reveal-950003'));
      await t.pumpAndSettle();
      expect(find.text('revealed synthetic child'), findsOneWidget);
    },
  );

  testWidgets(
    'exact tag rules use the same redacted card without revealing matching tags',
    (t) async {
      f.local.value = LocalContentControls(
        rules: [
          HiddenContentRule(kind: HiddenContentKind.tag, value: '本地私有标签'),
        ],
      );
      await boot(t);
      expect(key('content-card-950003'), findsOneWidget);
      expect(find.text('合成作品标题 3'), findsNothing);
      expect(find.text('#本地私有标签'), findsNothing);
      await tap(t, 'content-reveal-950003');
      expect(f.local.writes, 0);
      expect(f.local.value.rules.single.kind, HiddenContentKind.tag);
    },
  );

  testWidgets(
    'local detail guard reveals only the selected artwork and keeps the stored rule',
    (t) async {
      f.seed(muted: false, hidden: true);
      await boot(t, route: '/artworks/950003');
      expect(f.images.requests, isEmpty);
      await tap(t, 'content-reveal-950003');
      expect(
        f.images.requests.any((r) => r.$1.path == '/synthetic/2-preview.png'),
        isTrue,
      );
      expect(f.container.read(contentControlsProvider).revealed, {'950003'});
      expect(f.local.writes, 0);
    },
  );

  testWidgets(
    'stale profile remove action cannot open confirmation for a replacement account',
    (t) async {
      f.seed();
      await boot(t, route: '/artists/910001');
      final callback = t
          .widget<TextButton>(key('artist-mute-remove'))
          .onPressed!;
      f.container.read(viewerScopeProvider.notifier).change();
      await settleViewer(t);
      callback();
      await settleViewer(t);
      expect(key('blocking-confirm-mute'), findsNothing);
      expect(f.mute.writes, 0);
    },
  );

  testWidgets('muted profile retains follow and shows only work placeholders', (
    t,
  ) async {
    f.seed();
    await boot(t, route: '/artists/910001');
    expect(key('artist-mute-banner'), findsOneWidget);
    expect(find.text('已屏蔽此用户'), findsOneWidget);
    expect(find.text('已屏蔽作品'), findsNWidgets(2));
    expect(find.text('合成作品标题 2'), findsNothing);
    expect(key('content-reveal-950002'), findsNothing);
    expect(
      f.images.requests.any((r) => r.$1.path.endsWith('-preview.png')),
      isFalse,
    );
    expect(find.text('关注'), findsWidgets);
    expect(
      t.getRect(key('artist-mute-banner')).bottom,
      lessThanOrEqualTo(t.getRect(key('artist-section-tabs')).top),
    );
  });

  testWidgets('cancelled profile unmute performs no write', (t) async {
    f.seed();
    await boot(t, route: '/artists/910001');
    await tap(t, 'artist-mute-remove');
    await t.tap(find.text('取消').last);
    await settleViewer(t);
    expect(f.mute.writes, 0);
    expect(key('artist-mute-banner'), findsOneWidget);
  });

  testWidgets(
    'confirmed profile unmute refreshes images only after read confirmation',
    (t) async {
      f.seed();
      await boot(t, route: '/artists/910001');
      await confirmRemove(t);
      expect(f.mute.writes, 1);
      expect(f.mute.reads, greaterThanOrEqualTo(2));
      expect(key('artist-mute-banner'), findsNothing);
      expect(key('content-card-950002'), findsNothing);
      expect(find.text('合成作品标题 2'), findsOneWidget);
      expect(
        f.images.requests.any((r) => r.$1.path == '/synthetic/1-preview.png'),
        isTrue,
      );
    },
  );

  testWidgets('failed unmute retains placeholders and a retryable action', (
    t,
  ) async {
    f.seed();
    f.mute.rejectWrite = true;
    await boot(t, route: '/artists/910001');
    await confirmRemove(t);
    expect(key('content-card-950002'), findsOneWidget);
    expect(
      t.widget<TextButton>(key('artist-mute-remove')).onPressed,
      isNotNull,
    );
    f.mute.rejectWrite = false;
    await confirmRemove(t);
    expect(key('artist-mute-banner'), findsNothing);
    expect(f.mute.writes, 2);
  });

  testWidgets(
    'unknown unmute result offers read-only verification without replaying POST',
    (t) async {
      f.seed();
      await boot(t, route: '/artists/910001');
      f.mute.beforeWrite = () async {
        f.mute.failRead = true;
      };
      await confirmRemove(t);
      expect(key('artist-mute-remove'), findsNothing);
      expect(key('artist-mute-verify'), findsOneWidget);
      expect(key('content-card-950002'), findsOneWidget);
      await tap(t, 'artist-mute-verify');
      expect(f.mute.writes, 1);
      f.mute.failRead = false;
      await tap(t, 'artist-mute-verify');
      expect(f.mute.writes, 1);
      expect(key('artist-mute-banner'), findsNothing);
      expect(find.byType(SnackBar), findsNothing);
    },
  );

  testWidgets(
    'pending unmute disables duplicate action and ignores a late account result',
    (t) async {
      f.seed();
      await boot(t, route: '/artists/910001');
      final pending = Completer<void>();
      f.mute.beforeWrite = () => pending.future;
      await tap(t, 'artist-mute-remove');
      await t.tap(key('blocking-confirm-mute'));
      await t.pump();
      await t.pump(const Duration(milliseconds: 400));
      expect(t.widget<TextButton>(key('artist-mute-remove')).onPressed, isNull);
      f.activeMute = SyntheticOfficialMute()..entries.add(gateMutedEntry);
      f.container.invalidate(officialMuteRepositoryProvider);
      f.container.read(viewerScopeProvider.notifier).change();
      await settleViewer(t);
      pending.complete();
      await settleViewer(t);
      expect(key('artist-mute-banner'), findsOneWidget);
      expect(f.activeMute.writes, 0);
      expect(find.text('已解除官方屏蔽'), findsNothing);
    },
  );

  testWidgets('mute confirmation closes on account change without a write', (
    t,
  ) async {
    f.seed();
    await boot(t, route: '/artists/910001');
    await tap(t, 'artist-mute-remove');
    f.viewerId = '949998';
    f.container.invalidate(currentUserIdProvider);
    await settleViewer(t);
    expect(key('blocking-confirm-mute'), findsNothing);
    expect(f.mute.writes, 0);
  });

  testWidgets(
    'muted all-filtered search preserves manual continuation and append retry',
    (t) async {
      f.seed();
      f.works.filteredFirst = true;
      f.works.failAppend = true;
      await boot(t);
      final query = f.works.calls.first.$1;
      final provider = artworkFeedProvider(query);
      expect(f.container.read(provider).items, isEmpty);
      expect(f.container.read(provider).canAutoLoadMore, isFalse);
      expect(f.container.read(provider).canLoadMore, isTrue);
      await f.container.read(provider.notifier).loadMore();
      await settleViewer(t);
      expect(
        f.container.read(provider).loadMoreError?.kind,
        AppFailureKind.network,
      );
      f.works.failAppend = false;
      await f.container.read(provider.notifier).loadMore();
      await settleViewer(t);
      expect(f.container.read(provider).items.map((a) => a.id), [
        '950001',
        '950003',
        '950004',
        '950006',
      ]);
    },
  );

  testWidgets('large dark profile banner grows and unmute remains reachable', (
    t,
  ) async {
    f.seed();
    f.preferences.value = const AppPreferences(appearance: AppAppearance.dark);
    await boot(t, route: '/artists/910001', large: true);
    expect(
      Theme.of(t.element(key('artist-mute-banner'))).brightness,
      Brightness.dark,
    );
    await tap(t, 'artist-mute-remove');
    await tap(t, 'blocking-confirm-mute');
    expect(f.mute.writes, 1);
    expect(t.takeException(), isNull);
  });

  testWidgets('large local placeholder exposes reveal without overflow', (
    t,
  ) async {
    f.seed(hidden: true);
    f.preferences.value = const AppPreferences(appearance: AppAppearance.dark);
    await boot(t, large: true);
    await t.drag(find.byType(CustomScrollView).first, const Offset(0, -500));
    await settleViewer(t);
    await tap(t, 'content-reveal-950003');
    expect(f.container.read(contentControlsProvider).revealed, {'950003'});
    expect(t.takeException(), isNull);
  });

  testWidgets(
    'local placeholder respects pure-image preference while keeping reveal',
    (t) async {
      f.seed(hidden: true);
      f.preferences.value = const AppPreferences(
        artworkDisplay: ArtworkDisplayPreferences(pureImages: true),
      );
      await boot(t);
      expect(key('content-reveal-950003'), findsOneWidget);
      expect(find.text('已本地屏蔽内容'), findsNothing);
      expect(find.text('合成作品标题 3'), findsNothing);
    },
  );

  testWidgets('selecting a local placeholder does not reveal or navigate', (
    t,
  ) async {
    f.seed(hidden: true);
    await boot(t);
    String? selected;
    await t.pumpWidget(
      UncontrolledProviderScope(
        container: f.container,
        child: MaterialApp(
          home: Scaffold(
            body: CustomScrollView(
              slivers: [
                ArtworkGrid(
                  artworks: [gateDetail(2).artwork],
                  selectedIds: const {},
                  onSelectionChanged: (id) => selected = id,
                ),
              ],
            ),
          ),
          localizationsDelegates: const [],
        ),
      ),
    );
    await settleViewer(t);
    await t.tap(key('bookmark-select-950003'));
    expect(selected, '950003');
    expect(f.container.read(contentControlsProvider).revealed, isEmpty);
    expect(
      f.container
          .read(appRouterProvider)
          .routeInformationProvider
          .value
          .uri
          .path,
      '/search',
    );
  });
}

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/app/theme/app_theme.dart';
import 'package:pixivo/core/errors/app_failure.dart';
import 'package:pixivo/core/network/cancellation_signal.dart';
import 'package:pixivo/features/artworks/application/artwork_account_scope.dart';
import 'package:pixivo/features/artworks/application/artwork_providers.dart';
import 'package:pixivo/features/artworks/application/bookmark_controller.dart';
import 'package:pixivo/features/artworks/data/demo_artwork_repository.dart';
import 'package:pixivo/features/artworks/domain/artist.dart';
import 'package:pixivo/features/artworks/domain/artwork.dart';
import 'package:pixivo/features/artworks/domain/artwork_detail.dart';
import 'package:pixivo/features/artworks/domain/bookmark_visibility.dart';
import 'package:pixivo/features/artworks/domain/image_variants.dart';
import 'package:pixivo/features/artworks/presentation/widgets/artwork_bookmark_control.dart';
import 'package:pixivo/features/settings/application/app_preferences_provider.dart';
import 'package:pixivo/features/settings/application/interaction_preferences_provider.dart';
import 'package:pixivo/features/settings/domain/app_preferences.dart';
import 'package:pixivo/features/settings/domain/interaction_preferences.dart';
import 'package:pixivo/features/settings/presentation/interaction_feedback_host.dart';

final work = Artwork(
  id: 'synthetic-work',
  title: '合成作品',
  artist: const Artist(id: 'synthetic-artist', name: '合成作者'),
  images: const ImageVariants(),
  isBookmarked: false,
);

void main() {
  late _Repository repo;
  late _Haptics haptics;
  late ProviderContainer c;
  setUp(() {
    repo = _Repository();
    haptics = _Haptics();
    c = ProviderContainer(
      overrides: [
        artworkRepositoryProvider.overrideWithValue(repo),
        interactionHapticsProvider.overrideWithValue(haptics),
        artworkAccountScopeProvider.overrideWithValue(
          const ArtworkAccountScope(
            accountScope: 'synthetic-one',
            accountEpoch: 1,
          ),
        ),
      ],
    );
    addTearDown(c.dispose);
  });
  test('coalesced positive success emits once; remove and metadata updates emit none', () async {
    final controller = c.read(bookmarkControllerProvider.notifier)..seed(work);
    repo.pending = Completer<void>();
    final first = controller.setBookmarked(work.id, true, tags: []);
    final repeated = controller.setBookmarked(work.id, true, tags: []);
    expect(haptics.count, 0);
    repo.pending!.complete();
    await Future.wait([first, repeated]);
    repo.pending = null;
    expect(haptics.count, 1);
    expect(c.read(bookmarkFeedbackProvider), 1);
    expect(repo.adds, 1);
    await controller.setBookmarked(work.id, true, tags: ['合成标签']);
    expect(haptics.count, 1);
    await controller.setBookmarked(work.id, false);
    expect(haptics.count, 1);
    expect(c.read(bookmarkFeedbackProvider), 1);
  });
  test(
    'failed and uncertain writes stay silent even after reconciliation',
    () async {
      final controller = c.read(bookmarkControllerProvider.notifier)
        ..seed(work);
      repo.failure = AppFailureKind.permissionDenied;
      await controller.setBookmarked(work.id, true, tags: []);
      expect(haptics.count, 0);
      repo.failure = AppFailureKind.timeout;
      await controller.setBookmarked(work.id, true, tags: []);
      expect(haptics.count, 0);
      expect(c.read(bookmarkFeedbackProvider), 0);
    },
  );
  test(
    'disabled preferences and unsupported platform are independent',
    () async {
      await c
          .read(appPreferencesProvider.notifier)
          .update(
            const AppPreferences(
              interaction: InteractionPreferences(
                bookmarkNotice: false,
                bookmarkHaptics: false,
              ),
            ),
          );
      final controller = c.read(bookmarkControllerProvider.notifier)
        ..seed(work);
      await controller.setBookmarked(work.id, true, tags: []);
      expect(haptics.count, 0);
      expect(c.read(bookmarkFeedbackProvider), 0);
      await controller.setBookmarked(work.id, false);
      await c
          .read(appPreferencesProvider.notifier)
          .update(const AppPreferences());
      haptics.fail = true;
      await controller.setBookmarked(work.id, true, tags: []);
      expect(haptics.count, 1);
      expect(c.read(bookmarkFeedbackProvider), 1);
      expect(c.read(bookmarkProvider(work.id)).error, null);
    },
  );
  test('account changes discard late successful feedback', () async {
    final controller = c.read(bookmarkControllerProvider.notifier)..seed(work);
    repo.pending = Completer<void>();
    final pending = controller.setBookmarked(work.id, true, tags: []);
    c.updateOverrides([
      artworkRepositoryProvider.overrideWithValue(repo),
      interactionHapticsProvider.overrideWithValue(haptics),
      artworkAccountScopeProvider.overrideWithValue(
        const ArtworkAccountScope(
          accountScope: 'synthetic-two',
          accountEpoch: 2,
        ),
      ),
    ]);
    c.read(bookmarkControllerProvider);
    repo.pending!.complete();
    await pending;
    expect(haptics.count, 0);
    expect(c.read(bookmarkFeedbackProvider), 0);
  });

  Future<void> mount(WidgetTester tester) async {
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: c,
        child: MaterialApp(
          theme: AppTheme.light,
          builder: (context, child) => InteractionFeedbackHost(child: child!),
          home: Scaffold(body: ArtworkBookmarkControl(artwork: work)),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets(
    'fresh default directly saves publicly and displays one success',
    (tester) async {
      await mount(tester);
      await tester.tap(find.byKey(ValueKey('bookmark-${work.id}')));
      await tester.pumpAndSettle();
      expect(repo.adds, 1);
      expect(
        (await repo.getBookmarkDetail(work.id)).visibility,
        BookmarkVisibility.public,
      );
      expect(find.text('已公开收藏'), findsOneWidget);
      expect(haptics.count, 1);
    },
  );
  testWidgets(
    'direct off opens editor and long press always edits without writes',
    (tester) async {
      await c
          .read(appPreferencesProvider.notifier)
          .update(
            const AppPreferences(
              interaction: InteractionPreferences(
                directBookmark: false,
                bookmarkRange: DefaultBookmarkRange.private,
              ),
            ),
          );
      await mount(tester);
      await tester.tap(find.byKey(ValueKey('bookmark-${work.id}')));
      await tester.pumpAndSettle();
      expect(find.text('自定义收藏'), findsOneWidget);
      expect(repo.adds, 0);
      expect(
        tester
            .widget<Semantics>(
              find
                  .ancestor(
                    of: find.byKey(
                      const ValueKey('bookmark-visibility-private'),
                    ),
                    matching: find.byType(Semantics),
                  )
                  .first,
            )
            .properties
            .selected,
        true,
      );
      Navigator.of(
        tester.element(find.byKey(const ValueKey('bookmark-tag-input'))),
      ).pop();
      await tester.pumpAndSettle();
      await c
          .read(appPreferencesProvider.notifier)
          .update(const AppPreferences());
      await tester.pumpAndSettle();
      await tester.longPress(find.byKey(ValueKey('bookmark-${work.id}')));
      await tester.pumpAndSettle();
      expect(find.text('自定义收藏'), findsOneWidget);
      expect(repo.adds, 0);
      expect(haptics.count, 0);
    },
  );
}

class _Haptics implements InteractionHaptics {
  int count = 0;
  bool fail = false;
  @override
  Future<void> lightImpact() async {
    count++;
    if (fail) throw StateError('synthetic unsupported');
  }
}

class _Repository extends DemoArtworkRepository {
  _Repository()
    : super(
        details: [ArtworkDetail(artwork: work, pages: const [], caption: '')],
      );
  Completer<void>? pending;
  AppFailureKind? failure;
  int adds = 0;
  @override
  Future<void> addBookmark(
    String id, {
    required BookmarkVisibility visibility,
    List<String> tags = const [],
    CancellationSignal? cancellation,
  }) async {
    adds++;
    await pending?.future;
    if (failure != null) throw AppFailure(failure!);
    await super.addBookmark(
      id,
      visibility: visibility,
      tags: tags,
      cancellation: cancellation,
    );
  }
}

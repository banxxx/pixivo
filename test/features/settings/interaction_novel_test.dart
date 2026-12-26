import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/app/theme/app_theme.dart';
import 'package:pixivo/features/artworks/domain/bookmark_visibility.dart';
import 'package:pixivo/features/artworks/presentation/widgets/bookmark_editor_controls.dart';
import 'package:pixivo/features/auth/application/auth_providers.dart';
import 'package:pixivo/features/novels/application/novel_providers.dart';
import 'package:pixivo/features/novels/presentation/novel_detail_page.dart';
import 'package:pixivo/features/settings/application/app_preferences_provider.dart';
import 'package:pixivo/features/settings/application/bookmark_preferences.dart';
import 'package:pixivo/features/settings/application/interaction_preferences_provider.dart';
import 'package:pixivo/features/settings/domain/app_preferences.dart';
import 'package:pixivo/features/settings/domain/interaction_preferences.dart';

import '../../support/novel_fakes.dart';

void main() {
  late FakeNovelRepository repo;
  late ProviderContainer c;
  setUp(() {
    repo = FakeNovelRepository();
    c = ProviderContainer(
      overrides: [
        novelRepositoryProvider.overrideWithValue(repo),
        currentUserIdProvider.overrideWithValue('synthetic'),
      ],
    );
    addTearDown(c.dispose);
  });
  const key = (kind: NovelActionKind.bookmark, id: '810001');
  test(
    'novel confirmed positive feedback excludes removal and uncertain writes',
    () async {
      final action = c.read(novelActionProvider(key).notifier);
      await action.set(true);
      expect(c.read(bookmarkFeedbackProvider), 1);
      await action.set(false);
      expect(c.read(bookmarkFeedbackProvider), 1);
      repo.loseResponse = true;
      await action.set(true);
      expect(c.read(bookmarkFeedbackProvider), 1);
    },
  );
  testWidgets(
    'novel direct save uses shared range and remembers confirmed scope',
    (tester) async {
      await c
          .read(appPreferencesProvider.notifier)
          .update(
            const AppPreferences(
              interaction: InteractionPreferences(
                bookmarkRange: DefaultBookmarkRange.private,
              ),
            ),
          );
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: c,
          child: MaterialApp(
            theme: AppTheme.light,
            home: const NovelDetailPage(id: '810001'),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('novel-bookmark')));
      await tester.pumpAndSettle();
      expect(
        (await repo.bookmarkDetail('810001')).visibility,
        BookmarkVisibility.private,
      );
      expect(
        c.read(bookmarkPreferencesProvider).visibility,
        BookmarkVisibility.private,
      );
      expect(c.read(bookmarkFeedbackProvider), 1);
    },
  );
  testWidgets('novel direct-off and long press open editor without writes', (
    tester,
  ) async {
    await c
        .read(appPreferencesProvider.notifier)
        .update(
          const AppPreferences(
            interaction: InteractionPreferences(directBookmark: false),
          ),
        );
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: c,
        child: MaterialApp(
          theme: AppTheme.light,
          home: const NovelDetailPage(id: '810001'),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('novel-bookmark')));
    await tester.pumpAndSettle();
    expect(find.byType(BookmarkVisibilitySelector), findsOneWidget);
    expect(repo.writes, 0);
    Navigator.of(tester.element(find.byType(TextField))).pop();
    await tester.pumpAndSettle();
    await c
        .read(appPreferencesProvider.notifier)
        .update(const AppPreferences());
    await tester.pumpAndSettle();
    await tester.longPress(find.byKey(const ValueKey('novel-bookmark')));
    await tester.pumpAndSettle();
    expect(find.byType(BookmarkVisibilitySelector), findsOneWidget);
    expect(repo.writes, 0);
  });
}

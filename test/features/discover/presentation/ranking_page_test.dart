import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/app/theme/app_theme.dart';
import 'package:pixivo/core/network/cancellation_signal.dart';
import 'package:pixivo/core/pagination/page_cursor.dart';
import 'package:pixivo/core/pagination/page_result.dart';
import 'package:pixivo/features/artworks/application/artwork_providers.dart';
import 'package:pixivo/features/artworks/data/demo_artwork_repository.dart';
import 'package:pixivo/features/artworks/domain/artwork.dart';
import 'package:pixivo/features/artworks/domain/feed_query.dart';
import 'package:pixivo/features/discover/presentation/ranking_page.dart';
import 'package:pixivo/l10n/generated/app_localizations.dart';

void main() {
  testWidgets('invalid or future dates do not submit a ranking query', (
    tester,
  ) async {
    final repository = _RankingRepository();
    await _mount(tester, repository);
    await tester.tap(find.byKey(const ValueKey('ranking-date')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('ranking-date-input-toggle')));
    await tester.pumpAndSettle();
    final input = find.byKey(const ValueKey('ranking-date-input'));
    await tester.enterText(input, '2026-02-30');
    await tester.tap(find.text('确定'));
    await tester.pumpAndSettle();
    expect(find.text('请输入有效日期，例如 2026-12-01'), findsOneWidget);
    expect(repository.queries, hasLength(1));

    await tester.enterText(input, '2026-12-02');
    await tester.tap(find.text('确定'));
    await tester.pumpAndSettle();
    expect(find.text('请选择今天或以前的日期'), findsOneWidget);
    expect(repository.queries, hasLength(1));

    await tester.tap(find.text('取消'));
    await tester.pumpAndSettle();
    expect(find.text('最新榜单'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'Japan today and cross-month dates retain their exact chart date',
    (tester) async {
      final repository = _RankingRepository();
      await _mount(tester, repository);
      await tester.tap(find.byKey(const ValueKey('ranking-date')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('ranking-date-input-toggle')));
      await tester.pumpAndSettle();
      final field = tester.widget<TextFormField>(
        find.byKey(const ValueKey('ranking-date-input')),
      );
      // The injected clock is still November in UTC, and December in Japan.
      expect(field.controller!.text, '2026-12-01');
      await tester.enterText(
        find.byKey(const ValueKey('ranking-date-input')),
        '2026-11-30',
      );
      await tester.tap(find.text('确定'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('月榜'));
      await tester.pumpAndSettle();
      expect(
        repository.queries.last,
        FeedQuery.ranking(mode: RankingMode.month, date: '2026-11-30'),
      );
      expect(find.text('这期榜单暂无作品'), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('ranking-date')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('ranking-date-input-toggle')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('ranking-filter-latest')));
      await tester.pumpAndSettle();
      expect(
        repository.queries.last,
        FeedQuery.ranking(mode: RankingMode.month),
      );
      expect(tester.takeException(), isNull);
    },
  );
}

Future<void> _mount(WidgetTester tester, _RankingRepository repository) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [artworkRepositoryProvider.overrideWithValue(repository)],
      child: MaterialApp(
        theme: AppTheme.light,
        localizationsDelegates: const [
          AppLocalizations.delegate,
          ...GlobalMaterialLocalizations.delegates,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        home: RankingPage(now: () => DateTime.utc(2026, 11, 30, 16)),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

final class _RankingRepository extends DemoArtworkRepository {
  final queries = <FeedQuery>[];

  @override
  Future<PageResult<Artwork>> fetchFeed(
    FeedQuery query, {
    PageCursor? cursor,
    CancellationSignal? cancellation,
  }) async {
    queries.add(query);
    return PageResult(items: const []);
  }
}

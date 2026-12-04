import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/app/theme/app_theme.dart';
import 'package:pixivo/core/network/cancellation_signal.dart';
import 'package:pixivo/features/artworks/application/artwork_account_scope.dart';
import 'package:pixivo/features/artworks/application/artwork_providers.dart';
import 'package:pixivo/features/artworks/data/demo_artwork_repository.dart';
import 'package:pixivo/features/artworks/domain/artist.dart';
import 'package:pixivo/features/artworks/domain/artwork.dart';
import 'package:pixivo/features/artworks/domain/artwork_detail.dart';
import 'package:pixivo/features/artworks/domain/image_variants.dart';
import 'package:pixivo/features/artworks/presentation/artwork_detail_page.dart';
import 'package:pixivo/features/history/application/history_controller.dart';

final _scopeProvider = NotifierProvider<_Scope, ArtworkAccountScope>(
  _Scope.new,
);

void main() {
  testWidgets(
    'covered detail completion waits until visible after account switch',
    (tester) async {
      final repository = _DelayedDetailRepository();
      final navigator = GlobalKey<NavigatorState>();
      final container = await _mount(tester, repository, navigator);
      await tester.pump();
      unawaited(
        navigator.currentState!.push<void>(
          PageRouteBuilder(
            opaque: false,
            pageBuilder: (_, _, _) =>
                const Scaffold(body: Center(child: Text('覆盖页面'))),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
      repository.gate.complete();
      await tester.pumpAndSettle();
      expect(container.read(historyControllerProvider).browsing, isEmpty);

      container.read(_scopeProvider.notifier).nextAccount();
      await tester.pumpAndSettle();
      expect(container.read(historyControllerProvider).browsing, isEmpty);
      navigator.currentState!.pop();
      await tester.pumpAndSettle();
      expect(
        container.read(historyControllerProvider).browsing.single.artwork.id,
        'synthetic-history-detail',
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('visible detail records once across refresh and cover return', (
    tester,
  ) async {
    final repository = _DelayedDetailRepository()..gate.complete();
    final navigator = GlobalKey<NavigatorState>();
    var now = DateTime.utc(2026, 12, 4);
    final container = await _mount(
      tester,
      repository,
      navigator,
      clock: () => now,
    );
    await tester.pumpAndSettle();
    expect(
      container.read(historyControllerProvider).browsing.single.visitedAt,
      now,
    );
    final firstVisit = now;
    now = now.add(const Duration(minutes: 1));
    container.invalidate(artworkProvider('synthetic-history-detail'));
    await tester.pumpAndSettle();
    unawaited(
      navigator.currentState!.push<void>(
        MaterialPageRoute(builder: (_) => const Scaffold(body: Text('覆盖页面'))),
      ),
    );
    await tester.pumpAndSettle();
    navigator.currentState!.pop();
    await tester.pumpAndSettle();
    final entries = container.read(historyControllerProvider).browsing;
    expect(entries, hasLength(1));
    expect(entries.single.visitedAt, firstVisit);
    expect(tester.takeException(), isNull);
  });
}

Future<ProviderContainer> _mount(
  WidgetTester tester,
  _DelayedDetailRepository repository,
  GlobalKey<NavigatorState> navigator, {
  DateTime Function()? clock,
}) async {
  final container = ProviderContainer(
    overrides: [
      artworkAccountScopeProvider.overrideWith(
        (ref) => ref.watch(_scopeProvider),
      ),
      artworkRepositoryProvider.overrideWithValue(repository),
      if (clock != null) historyClockProvider.overrideWithValue(clock),
    ],
  );
  addTearDown(container.dispose);
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: MaterialApp(
        navigatorKey: navigator,
        theme: AppTheme.light,
        locale: const Locale('zh', 'CN'),
        supportedLocales: const [Locale('zh', 'CN')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        home: const ArtworkDetailPage(artworkId: 'synthetic-history-detail'),
      ),
    ),
  );
  return container;
}

class _DelayedDetailRepository extends DemoArtworkRepository {
  _DelayedDetailRepository()
    : super(
        details: [
          ArtworkDetail(
            artwork: Artwork(
              id: 'synthetic-history-detail',
              title: '合成详情',
              artist: const Artist(name: '合成作者'),
              images: const ImageVariants(),
            ),
          ),
        ],
      );

  final gate = Completer<void>();

  @override
  Future<ArtworkDetail> getDetail(
    String artworkId, {
    CancellationSignal? cancellation,
  }) async {
    await gate.future;
    return super.getDetail(artworkId, cancellation: cancellation);
  }
}

class _Scope extends Notifier<ArtworkAccountScope> {
  @override
  ArtworkAccountScope build() =>
      const ArtworkAccountScope(accountScope: 'synthetic-a', accountEpoch: 1);

  void nextAccount() => state = const ArtworkAccountScope(
    accountScope: 'synthetic-b',
    accountEpoch: 2,
  );
}

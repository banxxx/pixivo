import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/core/errors/app_failure.dart';
import 'package:pixivo/core/pagination/page_result.dart';
import 'package:pixivo/features/novels/domain/novel.dart';

import '../../support/image_loading.dart';
import '../../support/novel_detail_fakes.dart';
import '../../support/novel_ranking_fakes.dart';
import '../../support/service_recovery_fakes.dart';

void main() {
  testWidgets(
    'Z3 detail deadline cancels once and ignores late result before manual retry',
    (t) async {
      final gate = Completer<Novel>();
      final repo = DetailRemote()..detailGate = gate;
      final f = DetailFixture(remote: repo);
      await f.mount(t);
      addTearDown(() => f.dispose(t));
      final signal = repo.lastCancellation!;
      await t.pump(const Duration(seconds: 20));
      await t.pump();
      expect(find.text('连接超时了'), findsOneWidget);
      expect(signal.isCancelled, true);
      gate.complete(detailSample(title: '迟到的旧数据'));
      await settleImageWidgets(t);
      expect(find.text('迟到的旧数据'), findsNothing);
      expect(repo.detailCalls, 1);
      repo.detailGate = null;
      await detailTap(t, 'novel-detail-recovery');
      expect(detailKey('novel-read'), findsOneWidget);
      expect(repo.detailCalls, 2);
      expect(f.local.library.entries, isEmpty);
    },
  );

  for (final kind in [
    AppFailureKind.timeout,
    AppFailureKind.permissionDenied,
  ]) {
    testWidgets('Z3 ${kind.name} returns to its real recommendation source', (
      t,
    ) async {
      final f = DetailFixture(
        remote: DetailRemote()..detailError = AppFailure(kind),
      );
      await f.mount(t, fromRecommendations: true);
      addTearDown(() => f.dispose(t));
      expect(detailKey('novel-detail-back'), findsOneWidget);
      await detailTap(t, 'novel-detail-back');
      expect(find.text('synthetic recommendations'), findsOneWidget);
      expect(f.remote.detailCalls, 1);
    });
  }
  for (final kind in [
    AppFailureKind.permissionDenied,
    AppFailureKind.notFound,
  ]) {
    testWidgets('Z3 external ${kind.name} has no invented back or retry', (
      t,
    ) async {
      final f = await mountDetail(
        t,
        remote: DetailRemote()..detailError = AppFailure(kind),
      );
      expect(detailKey('novel-detail-back'), findsNothing);
      expect(find.text('当前账号无法查看此内容'), findsOneWidget);
      await detailTap(t, 'novel-detail-recovery');
      expect(find.text('synthetic recommendations'), findsOneWidget);
      expect(f.remote.detailCalls, 1);
    });
  }

  for (final kind in [
    AppFailureKind.invalidData,
    AppFailureKind.serviceUnavailable,
  ]) {
    testWidgets(
      'Z3 ranking ${kind.name} retains mode and date on a coalesced manual retry',
      (t) async {
        final repo = ServiceRankingRemote()..failure = kind;
        final f = RankingFixture(remote: repo);
        await f.mount(t, mode: NovelRanking.week, date: '2026-12-02');
        addTearDown(() => f.dispose(t));
        expect(find.text('榜单暂时无法显示'), findsOneWidget);
        expect(detailKey('nr-footer'), findsNothing);
        final query = repo.queries.single;
        final gate = Completer<PageResult<Novel>>();
        repo.gate = gate;
        final button = t.widget<FilledButton>(detailKey('nr-primary'));
        button.onPressed!();
        button.onPressed!();
        await t.pump();
        expect(repo.queries, [query, query]);
        gate.complete(PageResult(items: repo.rows));
        await settleImageWidgets(t);
        expect(find.text('合成榜单小说 1'), findsOneWidget);
        expect(repo.queries.last.ranking, NovelRanking.week);
        expect(repo.queries.last.date, '2026-12-02');
        expect(t.takeException(), isNull);
      },
    );
  }
}

import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/core/errors/app_failure.dart';
import 'package:pixivo/features/novels/application/novel_reading_providers.dart';
import 'package:pixivo/features/novels/data/novel_text_parser.dart';
import 'package:pixivo/features/novels/domain/novel.dart';
import 'package:pixivo/features/novels/domain/novel_reading.dart';
import 'package:pixivo/features/novels/presentation/novel_widgets.dart';

import '../../support/image_loading.dart';
import '../../support/novel_reader_fakes.dart';

VoidCallback retry(WidgetTester t) =>
    t.widget<FilledButton>(readerKey('reader-body-retry')).onPressed!;
VoidCallback detail(WidgetTester t) =>
    t.widget<TextButton>(readerKey('reader-body-detail')).onPressed!;
VoidCallback back(WidgetTester t) =>
    t.widget<IconButton>(readerKey('reader-error-back')).onPressed!;

void replaceFailedScope(ReaderFixture f, String change) => f.change(
  account: change == 'account',
  userOnly: change == 'user',
  repository: change == 'remote' ? (ReaderRemote()..bodyFail = true) : null,
  storage: change == 'local' ? ReaderLocal() : null,
);

ReaderLocal savedPosition(ReaderRemote remote) =>
    ReaderLocal()
      ..library = NovelLibrary(
        entries: [
          NovelProgress(
            novel: remote.detailValue!,
            offset: remote.documentValue!.blocks.last.offset,
            fingerprint: remote.documentValue!.fingerprint,
            updatedAt: DateTime.utc(2026),
            completed: true,
          ),
        ],
      );

void main() {
  for (final exit in ['header', 'system']) {
    testWidgets(
      'pending body $exit return cancels reading and ignores stale callbacks',
      (t) async {
        final gate = Completer<NovelDocument>();
        final remote = ReaderRemote()..bodyGate = gate;
        final f = await mountReader(t, remote: remote);
        await t.pump();
        final cancel = remote.lastCancellation!, oldBack = back(t);
        expect(
          t.widget<Text>(readerKey('reader-error-title')).data,
          remote.detailValue!.title,
        );
        if (exit == 'header') {
          oldBack();
        } else {
          await t.binding.handlePopRoute();
        }
        oldBack();
        await settleImageWidgets(t);
        expect(find.text('合成小说详情 810001'), findsOneWidget);
        expect(cancel.isCancelled, true);
        gate.complete(remote.documentValue!);
        await t.pump();
        expect(f.local.progressWrites, 0);
        expect(t.takeException(), isNull);
      },
    );
  }
  testWidgets(
    'body failure creates no progress or remote writes and never retries automatically',
    (t) async {
      final f = await mountReader(t, remote: ReaderRemote()..bodyFail = true);
      await t.pump(const Duration(minutes: 1));
      expect(f.remote.documentCalls, 1);
      expect(f.remote.writes, 0);
      expect(f.local.progressWrites, 0);
      expect(f.local.preferenceWrites, 0);
      expect(f.local.library.entries, isEmpty);
      expect(readerKey('reader-body-error'), findsOneWidget);
      expect(readerKey('reader-status-note'), findsNothing);
      expect(find.textContaining('月下的车站'), findsNWidgets(2));
    },
  );
  testWidgets(
    'duplicate body retry requests once and pending preserves completed source anchor',
    (t) async {
      final remote = ReaderRemote()..bodyFail = true;
      final local = savedPosition(remote);
      final previous = local.library.entries.single;
      await mountReader(t, remote: remote, local: local);
      final action = retry(t), oldBack = back(t), oldDetail = detail(t);
      final gate = remote.bodyGate = Completer<NovelDocument>();
      action();
      action();
      oldBack();
      oldDetail();
      await t.pump();
      await t.pump();
      expect(remote.documentCalls, 2);
      expect(readerKey('reader-body-loading'), findsOneWidget);
      expect(local.progressWrites, 0);
      expect(local.library.entries.single, same(previous));
      gate.complete(remote.documentValue!);
      await settleImageWidgets(t);
      expect(local.library.entries.single.offset, previous.offset);
      expect(local.library.entries.single.completed, true);
      expect(readerKey('reader-pages'), findsOneWidget);
      action();
      oldDetail();
      await t.pump();
      expect(remote.documentCalls, 2);
      expect(readerKey('reader-pages'), findsOneWidget);
    },
  );
  testWidgets(
    'a second failed body attempt enables a new manual retry without reviving old callbacks',
    (t) async {
      final f = await mountReader(t, remote: ReaderRemote()..bodyFail = true);
      final oldRetry = retry(t);
      oldRetry();
      await settleImageWidgets(t);
      expect(f.remote.documentCalls, 2);
      oldRetry();
      await t.pump();
      expect(f.remote.documentCalls, 2);
      f.remote.bodyFail = false;
      await readerTap(t, 'reader-body-retry');
      expect(f.remote.documentCalls, 3);
      expect(readerKey('reader-pages'), findsOneWidget);
    },
  );
  testWidgets(
    'covered body failure callbacks cannot retry or replace the covering route',
    (t) async {
      final f = await mountReader(t, remote: ReaderRemote()..bodyFail = true);
      final actions = [retry(t), detail(t), back(t)];
      unawaited(f.router.push('/novels/810002'));
      await settleImageWidgets(t);
      for (final action in actions) {
        action();
      }
      await t.pump();
      expect(find.text('合成小说详情 810002'), findsOneWidget);
      expect(f.remote.documentCalls, 1);
      f.router.pop();
      await settleImageWidgets(t);
      f.remote.bodyFail = false;
      await readerTap(t, 'reader-body-retry');
      expect(readerKey('reader-pages'), findsOneWidget);
    },
  );
  for (final change in ['account', 'user', 'remote', 'local']) {
    testWidgets(
      'body failure callbacks expire immediately on $change scope replacement',
      (t) async {
        // Compare the same provider detach/attach transition without old actions.
        final baseline = await mountReader(
          t,
          remote: ReaderRemote()..bodyFail = true,
        );
        replaceFailedScope(baseline, change);
        await settleImageWidgets(t);
        final replacementCalls = baseline.remote.documentCalls;
        await baseline.dispose(t);
        final remote = ReaderRemote()..bodyFail = true;
        final f = await mountReader(t, remote: remote);
        final actions = [retry(t), detail(t), back(t)];
        replaceFailedScope(f, change);
        for (final action in actions) {
          action();
        }
        await settleImageWidgets(t);
        expect(
          f.router.routeInformationProvider.value.uri.path,
          '/novels/810001/read',
        );
        expect(f.remote.documentCalls, replacementCalls);
        expect(f.local.progressWrites, 0);
        expect(f.local.library.entries, isEmpty);
        f.remote.bodyFail = false;
        await readerTap(t, 'reader-body-retry');
        expect(readerKey('reader-pages'), findsOneWidget);
      },
    );
    testWidgets(
      'pending body is cancelled on $change replacement and old result cannot populate the new library',
      (t) async {
        final oldGate = Completer<NovelDocument>();
        final remote = ReaderRemote()..bodyGate = oldGate;
        final f = await mountReader(t, remote: remote);
        await t.pump();
        final cancel = remote.lastCancellation!;
        final nextGate = Completer<NovelDocument>();
        final next = ReaderRemote()..bodyGate = nextGate;
        remote.bodyGate = nextGate;
        f.change(
          account: change == 'account',
          userOnly: change == 'user',
          repository: change == 'remote' ? next : null,
          storage: change == 'local' ? ReaderLocal() : null,
        );
        await t.pump();
        await t.pump();
        await t.pump();
        expect(cancel.isCancelled, true);
        oldGate.complete(remote.documentValue!);
        await t.pump();
        expect(f.local.progressWrites, 0);
        expect(readerKey('reader-body-loading'), findsOneWidget);
        final document = NovelTextParser().parse('810001', '新的合成范围正文。');
        nextGate.complete(document);
        await settleImageWidgets(t);
        expect(
          f.local.library.entries.single.fingerprint,
          document.fingerprint,
        );
        expect(find.textContaining('新的合成范围正文。'), findsOneWidget);
      },
    );
  }
  testWidgets(
    'body total wait ends at twenty seconds and late success requires a fresh manual attempt',
    (t) async {
      final gate = Completer<NovelDocument>();
      final remote = ReaderRemote()..bodyGate = gate;
      final f = await mountReader(t, remote: remote);
      await t.pump();
      final cancel = remote.lastCancellation!;
      await t.pump(const Duration(seconds: 19));
      expect(readerKey('reader-body-loading'), findsOneWidget);
      await t.pump(const Duration(seconds: 1));
      await t.pump();
      expect(readerKey('reader-body-error'), findsOneWidget);
      expect(cancel.isCancelled, true);
      expect(f.local.progressWrites, 0);
      gate.complete(remote.documentValue!);
      await settleImageWidgets(t);
      expect(readerKey('reader-body-error'), findsOneWidget);
      expect(f.local.progressWrites, 0);
      remote.bodyGate = null;
      await readerTap(t, 'reader-body-retry');
      expect(remote.documentCalls, 2);
      expect(readerKey('reader-pages'), findsOneWidget);
    },
  );
  testWidgets(
    'late body error after timeout stays observed without replacing the current failure',
    (t) async {
      final gate = Completer<NovelDocument>();
      final f = await mountReader(t, remote: ReaderRemote()..bodyGate = gate);
      await t.pump();
      expect(f.remote.documentCalls, 1);
      await t.pump(const Duration(seconds: 20));
      await t.pump();
      expect(readerKey('reader-body-error'), findsOneWidget);
      gate.completeError(const AppFailure(AppFailureKind.invalidData));
      await settleImageWidgets(t);
      expect(t.takeException(), isNull);
      expect(readerKey('reader-status-note'), findsNothing);
      expect(f.local.progressWrites, 0);
      expect(f.remote.documentCalls, 1);
    },
  );
  testWidgets(
    'leaving a pending reader cancels the body and observes its late error',
    (t) async {
      final gate = Completer<NovelDocument>();
      final f = await mountReader(t, remote: ReaderRemote()..bodyGate = gate);
      await t.pump();
      final cancel = f.remote.lastCancellation!;
      await f.dispose(t);
      expect(cancel.isCancelled, true);
      gate.completeError(const AppFailure(AppFailureKind.network));
      await t.pump();
      expect(t.takeException(), isNull);
      expect(f.local.progressWrites, 0);
    },
  );
  for (final exit in ['header', 'button', 'system']) {
    testWidgets(
      'body failure $exit return reaches details without changing saved progress',
      (t) async {
        final remote = ReaderRemote()..bodyFail = true;
        final local = savedPosition(remote);
        final old = local.library.entries.single;
        final f = await mountReader(t, remote: remote, local: local);
        final oldRetry = retry(t), oldBack = back(t), oldDetail = detail(t);
        switch (exit) {
          case 'header':
            oldBack();
          case 'button':
            oldDetail();
          case 'system':
            await t.binding.handlePopRoute();
        }
        oldBack();
        oldDetail();
        oldRetry();
        await settleImageWidgets(t);
        expect(find.text('合成小说详情 810001'), findsOneWidget);
        expect(f.remote.documentCalls, 1);
        expect(local.progressWrites, 0);
        expect(local.library.entries.single, same(old));
        expect(t.takeException(), isNull);
      },
    );
  }
  for (final kind in [
    AppFailureKind.authenticationRequired,
    AppFailureKind.permissionDenied,
    AppFailureKind.notFound,
    AppFailureKind.rateLimited,
    AppFailureKind.invalidData,
  ]) {
    testWidgets(
      'body failure $kind displays its safe category and preserves saved state',
      (t) async {
        final error = AppFailure(kind);
        final remote = ReaderRemote()
          ..bodyFail = true
          ..bodyFailure = error;
        final f = await mountReader(t, remote: remote);
        expect(
          t.widget<Text>(readerKey('reader-status-note')).data,
          novelFailureLabel(error),
        );
        expect(find.textContaining('无网络'), findsNothing);
        expect(f.local.progressWrites, 0);
        expect(f.remote.writes, 0);
      },
    );
  }
  testWidgets(
    'body recovery with a changed fingerprint resets old completion through the existing anchor policy',
    (t) async {
      final remote = ReaderRemote()..bodyFail = true;
      final local = savedPosition(remote);
      await mountReader(t, remote: remote, local: local);
      final changed = NovelTextParser().parse('810001', '修订后的合成正文。');
      remote
        ..bodyFail = false
        ..documentValue = changed;
      await readerTap(t, 'reader-body-retry');
      expect(local.library.entries.single.offset, 0);
      expect(local.library.entries.single.completed, false);
      expect(local.library.entries.single.fingerprint, changed.fingerprint);
    },
  );
  testWidgets(
    'night body failure and its pending retry retain readable reader colors',
    (t) async {
      final remote = ReaderRemote()..bodyFail = true;
      final local = ReaderLocal()
        ..library = NovelLibrary(
          preferences: const NovelReadingPreferences(theme: NovelTheme.night),
        );
      final f = await mountReader(t, remote: remote, local: local);
      final context = t.element(readerKey('reader-body-error'));
      final colors = Theme.of(context).colorScheme;
      expect(Theme.of(context).brightness, Brightness.dark);
      expect(
        (colors.onSurface.computeLuminance() + .05) /
            (colors.surface.computeLuminance() + .05),
        greaterThan(4.5),
      );
      final gate = remote.bodyGate = Completer<NovelDocument>();
      retry(t)();
      await t.pump();
      await t.pump();
      expect(
        Theme.of(t.element(readerKey('reader-body-loading'))).brightness,
        Brightness.dark,
      );
      gate.completeError(const AppFailure(AppFailureKind.network));
      await settleImageWidgets(t);
      expect(
        Theme.of(t.element(readerKey('reader-body-error'))).brightness,
        Brightness.dark,
      );
      expect(
        f.container.read(novelReadingProvider).library!.preferences.theme,
        NovelTheme.night,
      );
    },
  );
  for (final viewport in [(320.0, 640.0), (640.0, 390.0)]) {
    testWidgets(
      'body failure actions remain reachable at double text scale in $viewport',
      (t) async {
        final f = await mountReader(
          t,
          remote: ReaderRemote()..bodyFail = true,
          size: Size(viewport.$1, viewport.$2),
          scale: 2,
        );
        expect(t.takeException(), isNull);
        await readerTap(t, 'reader-body-detail');
        expect(find.text('合成小说详情 810001'), findsOneWidget);
        expect(f.local.progressWrites, 0);
        expect(t.takeException(), isNull);
      },
    );
  }
}

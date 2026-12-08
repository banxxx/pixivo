import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:pixivo/core/errors/app_failure.dart';
import 'package:pixivo/features/artworks/domain/bookmark_detail.dart';
import 'package:pixivo/features/artworks/domain/bookmark_visibility.dart';
import 'package:pixivo/features/content_control/application/content_control_providers.dart';
import 'package:pixivo/features/content_control/domain/content_controls.dart';
import 'package:pixivo/features/novels/application/novel_providers.dart';
import 'package:pixivo/features/novels/application/novel_tag_job.dart';
import 'package:pixivo/features/novels/domain/novel.dart';

import '../../support/image_loading.dart';
import '../../support/novel_detail_fakes.dart';
import '../../support/novel_tags_fakes.dart';

const pub = BookmarkVisibility.public;
const priv = BookmarkVisibility.private;
NovelTagJob job(TagFixture f) => f.container.read(novelTagJobProvider.notifier);
NovelTagJobState state(TagFixture f) => f.container.read(novelTagJobProvider);
Future<bool> prepare(
  TagFixture f, {
  String name = '新标签',
  BookmarkVisibility visibility = pub,
}) => job(f).prepare(name, visibility, f.remote.rows);
BookmarkDetail detail({
  List<String> tags = const ['合成'],
  BookmarkVisibility visibility = pub,
  bool saved = true,
}) => BookmarkDetail(
  isBookmarked: saved,
  visibility: saved ? visibility : null,
  tags: tags,
);

void main() {
  for (final changed in ['removed', 'moved']) {
    testWidgets(
      'W2 unknown write reconciles $changed bookmark without overwriting new state',
      (t) async {
        final f = await mountTags(t, create: true);
        await job(f).prepare('新标签', pub, [f.remote.rows.first]);
        f.remote.confirmAfterWrite = true;
        await job(f).commit();
        expect(state(f).uncertain, true);
        f.remote.confirmAfterWrite = false;
        f.remote.details['810001'] = detail(
          saved: changed != 'removed',
          visibility: priv,
          tags: ['外部标签'],
        );
        await job(f).retry();
        expect(state(f).uncertain, false);
        expect(state(f).results['810001'], NovelTagOutcome.failed);
        expect(job(f).dismissKnownFailures(), true);
        expect(f.remote.writes, 1);
        expect(f.remote.saved('810001').tags, ['外部标签']);
      },
    );
  }
  testWidgets(
    'W2 read-only failure keeps known failures distinct from unknown writes',
    (t) async {
      final f = await mountTags(t, create: true);
      await prepare(f);
      (f.remote as TagRemote).uncertainIds.add('810001');
      f.remote.failedIds.add('810002');
      await job(f).commit();
      f.remote.detailError = const AppFailure(AppFailureKind.network);
      await job(f).retry();
      expect(state(f).results['810001'], NovelTagOutcome.uncertain);
      expect(state(f).results['810002'], NovelTagOutcome.failed);
      expect(f.remote.writes, 3);
    },
  );
  testWidgets(
    'W2 known failures can end without undoing saved tags or locking new work',
    (t) async {
      final f = await mountTags(t, create: true);
      await prepare(f);
      f.remote.failedIds.add('810002');
      await job(f).commit();
      expect(job(f).dismissKnownFailures(), true);
      expect(f.remote.saved('810001').tags, contains('新标签'));
      expect(f.remote.writes, 3);
      expect(await prepare(f, name: '下一次'), true);
    },
  );
  testWidgets(
    'W2 unknown job cannot be discarded before read-only verification',
    (t) async {
      final f = await mountTags(t, create: true);
      await prepare(f);
      f.remote.confirmAfterWrite = true;
      await job(f).commit();
      expect(job(f).dismissKnownFailures(), false);
      expect(state(f).uncertain, true);
      expect(await prepare(f, name: '下一次'), false);
    },
  );
  for (final name in ['', ' ', 'has space', 'line\nbreak']) {
    testWidgets('W2 rejects invalid name ${name.codeUnits} before reads', (
      t,
    ) async {
      final f = await mountTags(t, create: true);
      expect(await prepare(f, name: name), false);
      expect(f.remote.readIds, isEmpty);
      expect(f.remote.writes, 0);
    });
  }
  testWidgets('W2 empty selection and guest never read or write', (t) async {
    final f = await mountTags(t, fixture: TagFixture()..user = null);
    expect(await prepare(f), false);
    expect(await job(f).prepare('合成', pub, []), false);
    expect(f.remote.readIds, isEmpty);
    expect(f.remote.writes, 0);
  });
  testWidgets(
    'W2 trims name deduplicates selection and reads again before preserving tags',
    (t) async {
      final f = await mountTags(t, create: true);
      expect(
        await job(f)
            .prepare(' 新标签 ', pub, [f.remote.rows.first, f.remote.rows.first]),
        true,
      );
      expect(f.remote.writes, 0);
      f.remote.details['810001'] = detail(tags: ['合成', '并发增加']);
      await job(f).commit();
      expect(f.remote.readIds, ['810001', '810001']);
      expect(f.remote.writeIds, ['810001']);
      expect(f.remote.saved('810001').tags, ['合成', '并发增加', '新标签']);
      expect(state(f).added, {'810001'});
    },
  );
  testWidgets(
    'W2 existing tag succeeds without duplicate writes even at limit',
    (t) async {
      final f = await mountTags(t, create: true);
      for (final n in f.remote.rows) {
        f.remote.details[n.id] = detail(
          tags: ['合成', for (var i = 0; i < 9; i++) 'tag$i'],
        );
      }
      expect(await prepare(f, name: '合成'), true);
      expect(state(f).full, isEmpty);
      await job(f).commit();
      expect(f.remote.writes, 0);
      expect(state(f).added.length, 3);
    },
  );
  testWidgets(
    'W2 full selection requires exclusion and never writes excluded novel',
    (t) async {
      final f = await mountTags(t, create: true);
      f.remote.details['810001'] = detail(
        tags: [for (var i = 0; i < 10; i++) 'tag$i'],
      );
      expect(await prepare(f), true);
      expect(state(f).full, {'810001'});
      await job(f).commit();
      expect(f.remote.writes, 0);
      job(f).excludeFull();
      await job(f).commit();
      expect(f.remote.writeIds, ['810002', '810003']);
    },
  );
  for (final invalid in [
    'visibility',
    'removed',
    'identity',
    'gate',
    'capacity',
  ]) {
    testWidgets('W2 rechecks changed $invalid immediately before writing', (
      t,
    ) async {
      final f = await mountTags(t, create: true);
      expect(await prepare(f), true);
      if (invalid == 'visibility' ||
          invalid == 'removed' ||
          invalid == 'capacity') {
        for (final n in f.remote.rows) {
          f.remote.details[n.id] = detail(
            visibility: invalid == 'visibility' ? priv : pub,
            saved: invalid != 'removed',
            tags: invalid == 'capacity'
                ? [for (var i = 0; i < 10; i++) 'tag$i']
                : ['合成'],
          );
        }
      }
      if (invalid == 'identity') f.remote.badIdentity = true;
      if (invalid == 'gate') f.remote.hiddenFresh = true;
      await job(f).commit();
      expect(f.remote.writes, 0);
      expect(state(f).remaining.length, 3);
      expect(
        state(f).results.values.every(
          (v) =>
              v ==
              (invalid == 'capacity'
                  ? NovelTagOutcome.full
                  : NovelTagOutcome.failed),
        ),
        true,
      );
    });
  }
  testWidgets(
    'W2 preflight failure blocks all writes and may be prepared again',
    (t) async {
      final f = await mountTags(t, create: true);
      f.remote.detailError = const AppFailure(AppFailureKind.network);
      expect(await prepare(f), false);
      await job(f).commit();
      expect(f.remote.writes, 0);
      f.remote.detailError = null;
      expect(await prepare(f), true);
      await job(f).commit();
      expect(state(f).added.length, 3);
    },
  );
  testWidgets(
    'W2 private writes keep range and successful ids are not retried',
    (t) async {
      final f = await mountTags(t, create: true);
      f.remote.privateRows();
      await prepare(f, visibility: priv);
      f.remote.failedIds.add('810002');
      await job(f).commit();
      expect(state(f).added, {'810001', '810003'});
      f.remote.failedIds.clear();
      await job(f).retry();
      expect(f.remote.writeIds, ['810001', '810002', '810003', '810002']);
      expect(f.remote.saved('810002').visibility, priv);
      expect(state(f).unresolved, false);
    },
  );
  testWidgets(
    'W2 unknown round only verifies including known failures then explicit retry writes',
    (t) async {
      final f = await mountTags(t, create: true);
      final r = f.remote as TagRemote;
      await prepare(f);
      r.uncertainIds.add('810001');
      r.failedIds.add('810002');
      await job(f).commit();
      expect(state(f).uncertain, true);
      expect(r.writes, 3);
      r.uncertainIds.clear();
      r.failedIds.clear();
      await job(f).retry();
      expect(r.writes, 3);
      expect(state(f).remaining, {'810002'});
      expect(state(f).uncertain, false);
      await job(f).retry();
      expect(r.writeIds, ['810001', '810002', '810003', '810002']);
      expect(state(f).remaining, isEmpty);
    },
  );
  testWidgets(
    'W2 stop finishes current write and continuation touches only remaining',
    (t) async {
      final f = await mountTags(t, create: true);
      await prepare(f);
      final gate = f.remote.writeGate = Completer<void>();
      final run = job(f).commit();
      await t.pump();
      expect(f.remote.writeIds, ['810001']);
      job(f).stopAfterCurrent();
      gate.complete();
      await run;
      expect(state(f).remaining, {'810002', '810003'});
      expect(f.remote.writes, 1);
      f.remote.writeGate = null;
      await job(f).retry();
      expect(f.remote.writes, 3);
    },
  );
  testWidgets(
    'W2 duplicate preparation and commits cannot start parallel writes',
    (t) async {
      final f = await mountTags(t, create: true);
      final gate = f.remote.detailGate = Completer<Novel>();
      final check = job(f).prepare('合成', pub, [f.remote.rows.first]);
      await t.pump();
      expect(await prepare(f), false);
      expect(f.remote.readIds.length, 1);
      gate.complete(detailSample());
      expect(await check, true);
      f.remote.detailGate = null;
      f.remote.writeGate = Completer<void>();
      // Use a new tag so the commit actually writes.
      await job(f).prepare('新标签', pub, [f.remote.rows.first]);
      final run = job(f).commit();
      await t.pump();
      await job(f).commit();
      await job(f).retry();
      expect(f.remote.writes, 1);
      f.remote.writeGate!.complete();
      await run;
    },
  );
  testWidgets('W2 conflicting single-novel operation blocks preflight', (
    t,
  ) async {
    final f = await mountTags(t, create: true);
    f.remote.verifyGate = Completer<BookmarkDetail>();
    final p = novelActionProvider((
      kind: NovelActionKind.bookmark,
      id: '810001',
    ));
    final check = f.container.read(p.notifier).verify();
    await t.pump();
    expect(await job(f).prepare('新标签', pub, [f.remote.rows.first]), false);
    expect(f.remote.writes, 0);
    f.remote.verifyGate!.complete(detail());
    await check;
  });
  for (final change in ['account', 'user', 'repository']) {
    for (final stage in ['preflight', 'write']) {
      testWidgets(
        'W2 $change replacement during $stage drops old job and late work',
        (t) async {
          final f = await mountTags(t, create: true);
          final old = f.remote;
          if (stage == 'write') await prepare(f);
          if (stage == 'preflight') {
            old.detailGate = Completer<Novel>();
          } else {
            old.writeGate = Completer<void>();
          }
          final run = stage == 'preflight' ? prepare(f) : job(f).commit();
          await t.pump();
          f.change(change);
          await settleImageWidgets(t);
          expect(state(f).entries, isEmpty);
          if (stage == 'preflight') {
            expect(old.detailSignals.last!.isCancelled, true);
            old.detailGate!.complete(detailSample());
          } else {
            expect(old.writeSignals.last!.isCancelled, true);
            old.writeGate!.complete();
          }
          await run;
          await t.pump();
          expect(state(f).entries, isEmpty);
          expect(old.writes, stage == 'preflight' ? 0 : 1);
        },
      );
    }
  }
  testWidgets('W2 preflight timeout cancels and late detail cannot submit', (
    t,
  ) async {
    final f = await mountTags(t, create: true);
    f.remote.detailGate = Completer<Novel>();
    final run = job(f).prepare('新标签', pub, [f.remote.rows.first]);
    await t.pump();
    await t.pump(const Duration(seconds: 21));
    expect(await run, false);
    expect(f.remote.detailSignals.last!.isCancelled, true);
    f.remote.detailGate!.complete(detailSample());
    await t.pump();
    await job(f).commit();
    expect(f.remote.writes, 0);
  });
  testWidgets(
    'W2 write timeout stays unknown across route and late write is read-only reconciled',
    (t) async {
      final f = await mountTags(t, create: true);
      await job(f).prepare('新标签', pub, [f.remote.rows.first]);
      f.remote.ignoreCancellation = true;
      f.remote.writeGate = Completer<void>();
      final run = job(f).commit();
      await t.pump();
      await t.pump(const Duration(seconds: 21));
      await run;
      expect(state(f).uncertain, true);
      expect(f.remote.writeSignals.last!.isCancelled, true);
      f.router.go('/novels/bookmarks');
      await settleImageWidgets(t);
      expect(await prepare(f, name: '另一个'), false);
      f.remote.writeGate!.complete();
      await t.pump();
      f.router.go('/novels/bookmarks/tags');
      await settleImageWidgets(t);
      await job(f).retry();
      expect(f.remote.writes, 1);
      expect(state(f).added, {'810001'});
    },
  );
  testWidgets(
    'W2 unknown verification timeout keeps unknown and retry never writes',
    (t) async {
      final f = await mountTags(t, create: true);
      await job(f).prepare('新标签', pub, [f.remote.rows.first]);
      f.remote.confirmAfterWrite = true;
      await job(f).commit();
      f.remote.confirmAfterWrite = false;
      f.remote.verifyGate = Completer<BookmarkDetail>();
      final run = job(f).retry();
      await t.pump();
      await t.pump(const Duration(seconds: 21));
      await run;
      expect(state(f).uncertain, true);
      expect(f.remote.verifySignals.last!.isCancelled, true);
      f.remote.verifyGate!.complete(detail(tags: ['合成', '新标签']));
      await t.pump();
      expect(state(f).uncertain, true);
      expect(f.remote.writes, 1);
      f.remote.verifyGate = null;
      await job(f).retry();
      expect(state(f).added, {'810001'});
    },
  );
  testWidgets('W2 gate changed while verification waits prevents a write', (
    t,
  ) async {
    final f = await mountTags(t, create: true);
    await job(f).prepare('新标签', pub, [f.remote.rows.first]);
    f.remote.verifyGate = Completer<BookmarkDetail>();
    final run = job(f).commit();
    await t.pump();
    await f.container
        .read(contentControlsProvider.notifier)
        .addRule(
          HiddenContentRule(
            kind: HiddenContentKind.artist,
            value: '810100',
            label: '合成作者',
          ),
        );
    f.remote.verifyGate!.complete(detail());
    await run;
    expect(f.remote.writes, 0);
    expect(state(f).errors['810001']!.kind, AppFailureKind.permissionDenied);
  });
}

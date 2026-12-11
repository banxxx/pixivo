import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/features/artworks/application/artwork_providers.dart';
import 'package:pixivo/features/manga/application/manga_providers.dart';
import 'package:pixivo/features/manga/domain/manga_reading.dart';
import 'package:pixivo/shared/widgets/app_switch.dart';

import '../../support/manga_reader_fakes.dart';
import '../../support/manga_chapters_fakes.dart';
import '../../support/manga_continuation_fakes.dart';

VoidCallback callback(WidgetTester t, String key) =>
    t.widget<TextButton>(mangaKey(key)).onPressed!;

void main() {
  for (final large in [false, true]) {
    testWidgets(
      'manga chapters save failure remains visible above retry large=$large',
      (t) async {
        final size = large ? const Size(320, 568) : const Size(390, 844);
        final f = await mountChapters(
          t,
          scene: 'next',
          size: size,
          scale: large ? 2 : 1,
        );
        f.local.failWrite = true;
        await mangaTap(t, 'manga-continue-next');
        final error = t.getRect(mangaKey('manga-chapter-open-failed'));
        final retry = t.getRect(mangaKey('manga-continue-next'));
        expect(error.top, greaterThanOrEqualTo(24));
        expect(error.bottom, lessThanOrEqualTo(retry.top - 8));
        expect(error.right, lessThanOrEqualTo(size.width - 16));
        expect(retry.bottom, lessThan(size.height - 34));
        expect(mangaKey('manga-continue-next').hitTestable(), findsOneWidget);
        expect(t.takeException(), isNull);
        expect(
          f.router.routeInformationProvider.value.uri.path,
          '/artworks/manga-synthetic/read',
        );
        f.local.failWrite = false;
        await mangaTap(t, 'manga-continue-next');
        expect(
          f.router.routeInformationProvider.value.uri.path,
          '/artworks/chapter-next/read',
        );
        expect(t.takeException(), isNull);
      },
    );
  }
  testWidgets(
    'manga chapters loaded current row stays selectable after append failure',
    (t) async {
      final f = await mountChapters(t);
      final repo = f.chapters as MangaContinuationRepository;
      repo.failAppend = true;
      await t.drag(mangaKey('manga-chapter-list'), const Offset(0, -140));
      await mangaPump(t);
      expect(repo.reads, 2);
      await mangaTap(t, 'manga-chapter-locate');
      await mangaTap(t, 'manga-chapter-manga-synthetic');
      expect(mangaKey('manga-chapter-sheet'), findsNothing);
      expect(find.text('12 / 28'), findsOneWidget);
      expect(repo.reads, 2);
    },
  );
  testWidgets(
    'manga chapters programmatic locate does not append another page',
    (t) async {
      final f = await mountChapters(t);
      final repo = f.chapters as MangaContinuationRepository;
      await mangaTap(t, 'manga-chapter-sort');
      await mangaTap(t, 'manga-chapter-locate');
      expect(repo.reads, 1);
      expect(mangaKey('manga-chapter-manga-synthetic'), findsOneWidget);
    },
  );
  for (final scene in ['directory', 'next']) {
    testWidgets(
      'manga chapters $scene changed target during preflight stays at source',
      (t) async {
        final current = mangaReaderDetail(),
            next = mangaReaderDetail(id: 'chapter-next');
        final f = await mountMangaContinuation(
          t,
          details: [current, next],
          initialPage: 27,
        );
        final remote = ContinuationArtworkRepository([current, next])
          ..gate = Completer();
        f.remote = remote;
        f.container.invalidate(artworkRepositoryProvider);
        await mangaPump(t);
        await showMangaControls(t);
        await mangaTap(
          t,
          scene == 'directory' ? 'manga-chapters' : 'manga-finish',
        );
        await mangaTap(
          t,
          scene == 'directory'
              ? 'manga-chapter-chapter-next'
              : 'manga-continue-next',
        );
        final repo = f.chapters as MangaContinuationRepository;
        repo.entries = [continuationChapter(current)];
        await f.container
            .read(mangaSeriesProvider('synthetic-series').notifier)
            .refresh();
        await mangaPump(t);
        remote.gate!.complete(next);
        await mangaPump(t);
        expect(
          f.router.routeInformationProvider.value.uri.path,
          '/artworks/manga-synthetic/read',
        );
        expect(mangaKey('manga-chapter-open-failed'), findsOneWidget);
        expect(t.takeException(), isNull);
      },
    );
  }
  testWidgets(
    'manga chapters wide setting old toggle cannot write after portrait rotation',
    (t) async {
      final f = await mountChapters(
        t,
        scene: 'wide',
        size: const Size(844, 600),
      );
      expect(find.text('宽屏 · 设置即时生效'), findsOneWidget);
      final old = t.widget<AppSwitch>(mangaKey('manga-double-page')).onChanged!;
      t.view.physicalSize = const Size(390, 844);
      await mangaPump(t);
      old(false);
      await mangaPump(t);
      expect(f.local.preferenceWrites, 0);
      expect(f.local.library.preferences.doublePage, isTrue);
      expect(find.text('设置即时生效'), findsOneWidget);
      expect(mangaKey('manga-double-page'), findsNothing);
    },
  );
  testWidgets(
    'manga chapters wide selected fit and continuous preference remain truthful',
    (t) async {
      final f = await mountChapters(
        t,
        scene: 'wide',
        size: const Size(844, 600),
      );
      expect(
        t
            .widget<TextButton>(mangaKey('manga-option-MangaImageFit.width'))
            .onPressed,
        isNull,
      );
      await mangaTap(t, 'manga-option-MangaReadingMode.continuous');
      expect(
        t.widget<AppSwitch>(mangaKey('manga-double-page')).onChanged,
        isNull,
      );
      expect(f.local.library.preferences.doublePage, isTrue);
      await mangaTap(t, 'manga-option-MangaImageFit.width');
      await mangaTap(t, 'manga-option-MangaReadingMode.rightToLeft');
      expect(f.local.library.preferences.imageFit, MangaImageFit.width);
      expect(
        t
            .widget<TextButton>(mangaKey('manga-option-MangaImageFit.width'))
            .onPressed,
        isNull,
      );
    },
  );
  testWidgets(
    'manga chapters directory matches header rows and retains explicit pagination',
    (t) async {
      await mountChapters(t);
      expect(
        t.getRect(mangaKey('manga-sheet-surface')),
        const Rect.fromLTWH(0, 182, 390, 662),
      );
      expect(
        t.getRect(mangaKey('manga-chapter-manga-synthetic')),
        const Rect.fromLTWH(16, 324, 358, 64),
      );
      expect(mangaKey('manga-chapter-load'), findsOneWidget);
      expect(find.text('28 页 · 阅读至 12 / 28 页'), findsOneWidget);
      expect(find.text('16 页 · 已读完'), findsOneWidget);
      expect(t.takeException(), isNull);
    },
  );
  for (final scene in ['directory', 'next']) {
    for (final kind in ['account', 'user', 'remote', 'local', 'chapters']) {
      testWidgets(
        'manga chapters $scene old action rejects $kind scope synchronously',
        (t) async {
          final f = await mountChapters(t, scene: scene);
          final old = callback(
            t,
            scene == 'directory'
                ? 'manga-chapter-chapter-11'
                : 'manga-continue-next',
          );
          f.change(kind);
          old();
          await mangaPump(t);
          expect(
            f.router.routeInformationProvider.value.uri.path,
            '/artworks/manga-synthetic/read',
          );
          expect(mangaKey('manga-chapter-sheet'), findsNothing);
          expect(mangaKey('manga-completion-sheet'), findsNothing);
          expect(t.takeException(), isNull);
        },
      );
    }
  }
  testWidgets(
    'manga chapters stale row after sorting cannot open previous selection',
    (t) async {
      final f = await mountChapters(t);
      final old = callback(t, 'manga-chapter-chapter-11');
      await mangaTap(t, 'manga-chapter-sort');
      old();
      await mangaPump(t);
      expect(mangaKey('manga-chapter-sheet'), findsOneWidget);
      expect(
        f.router.routeInformationProvider.value.uri.path,
        '/artworks/manga-synthetic/read',
      );
    },
  );
  testWidgets(
    'manga chapters closed directory old callbacks cannot affect new modal',
    (t) async {
      final f = await mountChapters(t);
      final row = callback(t, 'manga-chapter-manga-synthetic'),
          sort = callback(t, 'manga-chapter-sort'),
          load = callback(t, 'manga-chapter-load');
      await mangaTap(t, 'manga-sheet-close');
      await mangaTap(t, 'manga-settings');
      final reads = (f.chapters as MangaContinuationRepository).reads;
      row();
      sort();
      load();
      await mangaPump(t);
      expect(mangaKey('manga-mode-title'), findsOneWidget);
      expect((f.chapters as MangaContinuationRepository).reads, reads);
      expect(t.takeException(), isNull);
    },
  );
  for (final disposition in ['closed', 'covered']) {
    testWidgets(
      'manga chapters $disposition completion ignores late preflight navigation',
      (t) async {
        final f = await mountChapters(t, scene: 'next');
        final next = mangaReaderDetail(id: 'chapter-next');
        final remote = ContinuationArtworkRepository([f.detail, next])
          ..gate = Completer();
        await mangaTap(t, 'manga-sheet-close');
        f.remote = remote;
        f.container.invalidate(artworkRepositoryProvider);
        await mangaPump(t);
        await showMangaControls(t);
        await mangaTap(t, 'manga-finish');
        final old = callback(t, 'manga-continue-next');
        old();
        old();
        await mangaPump(t);
        expect(remote.targetReads, 1);
        if (disposition == 'closed') {
          await mangaTap(t, 'manga-sheet-close');
          await mangaTap(t, 'manga-settings');
        } else {
          final nav = Navigator.of(
            t.element(mangaKey('manga-completion-sheet')),
          );
          unawaited(
            nav.push(
              MaterialPageRoute<void>(
                builder: (_) => const Scaffold(body: Text('synthetic cover')),
              ),
            ),
          );
          await mangaPump(t);
        }
        remote.gate!.complete(next);
        await mangaPump(t);
        expect(
          f.router.routeInformationProvider.value.uri.path,
          '/artworks/manga-synthetic/read',
        );
        expect(
          disposition == 'closed'
              ? mangaKey('manga-mode-title')
              : find.text('synthetic cover'),
          findsOneWidget,
        );
        expect(t.takeException(), isNull);
      },
    );
  }
  testWidgets(
    'manga chapters completion old next cannot survive refreshed directory',
    (t) async {
      final f = await mountChapters(t, scene: 'next');
      final old = callback(t, 'manga-continue-next');
      final repo = f.chapters as MangaContinuationRepository;
      repo.entries = [continuationChapter(f.detail)];
      await f.container
          .read(mangaSeriesProvider('synthetic-series').notifier)
          .refresh();
      await mangaPump(t);
      expect(mangaKey('manga-continue-next'), findsNothing);
      old();
      await mangaPump(t);
      expect(
        f.router.routeInformationProvider.value.uri.path,
        '/artworks/manga-synthetic/read',
      );
      expect(mangaKey('manga-completion-sheet'), findsOneWidget);
    },
  );
  testWidgets(
    'manga chapters completion duplicate directory result pops once',
    (t) async {
      await mountChapters(t, scene: 'latest');
      final old = callback(t, 'manga-finish-directory');
      old();
      old();
      await mangaPump(t);
      expect(mangaKey('manga-chapter-sheet'), findsOneWidget);
      expect(mangaKey('manga-completion-sheet'), findsNothing);
      expect(t.takeException(), isNull);
    },
  );
  testWidgets(
    'manga chapters completion info and next action preserve source until saved',
    (t) async {
      final f = await mountChapters(t, scene: 'next');
      expect(
        t.getRect(mangaKey('manga-completion-info')),
        const Rect.fromLTWH(16, 578, 358, 32),
      );
      expect(find.text('重新阅读'), findsOneWidget);
      f.local.writeGate = Completer<void>();
      await mangaTap(t, 'manga-continue-next');
      expect(
        f.router.routeInformationProvider.value.uri.path,
        '/artworks/manga-synthetic/read',
      );
      f.local.writeGate!.complete();
      await mangaPump(t);
      expect(
        f.router.routeInformationProvider.value.uri.queryParameters['page'],
        '0',
      );
    },
  );
  testWidgets(
    'manga chapters latest hint keeps correct footer and restart clears completion',
    (t) async {
      final f = await mountChapters(t, scene: 'latest');
      expect(
        t.getRect(mangaKey('manga-completion-info')),
        const Rect.fromLTWH(16, 627, 358, 32),
      );
      expect(mangaKey('manga-continue-next'), findsNothing);
      await mangaTap(t, 'manga-restart');
      expect(
        f.local.library.forArtwork(f.detail.artwork.id)!.completed,
        isFalse,
      );
    },
  );
  for (final scene in ['directory', 'next', 'latest']) {
    testWidgets('manga chapters large text $scene actions remain reachable', (
      t,
    ) async {
      await mountChapters(
        t,
        scene: scene,
        size: const Size(320, 568),
        scale: 2,
      );
      if (scene == 'directory') {
        await mangaTap(t, 'manga-chapter-manga-synthetic');
        expect(mangaKey('manga-chapter-sheet'), findsNothing);
      } else {
        await mangaTap(t, 'manga-restart');
        expect(mangaKey('manga-completion-sheet'), findsNothing);
      }
      expect(t.takeException(), isNull);
    });
  }
}

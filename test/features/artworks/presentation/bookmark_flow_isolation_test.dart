import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pixivo/core/network/cancellation_signal.dart';
import 'package:pixivo/features/artworks/application/bookmark_controller.dart';
import 'package:pixivo/features/artworks/domain/bookmark_detail.dart';
import 'package:pixivo/features/artworks/domain/bookmark_visibility.dart';
import 'package:pixivo/features/artworks/presentation/widgets/bookmark_edit_sheet.dart';
import 'package:pixivo/features/settings/application/app_preferences_provider.dart';
import 'package:pixivo/features/settings/application/bookmark_preferences.dart';
import 'package:pixivo/features/settings/application/interaction_preferences_provider.dart';
import 'package:pixivo/features/settings/domain/app_preferences.dart';
import 'package:pixivo/features/settings/domain/bookmark_preferences_repository.dart';
import 'package:pixivo/features/settings/domain/interaction_preferences.dart';
import 'package:pixivo/shared/widgets/app_notice.dart';

import '../../../support/detail_fakes.dart';
import '../../../support/viewer_fakes.dart';

class _Memory implements BookmarkPreferencesRepository {
  final writes = <BookmarkVisibility>[];
  Completer<void>? pending;
  bool fail = false;
  @override
  Future<BookmarkVisibility?> readVisibility(String accountScope) async => null;
  @override
  Future<void> writeVisibility(
    String accountScope,
    BookmarkVisibility value,
  ) async {
    writes.add(value);
    await pending?.future;
    if (fail) throw StateError('synthetic preference failure');
  }
}

class _Settings extends DetailPreferences {
  int writes = 0;
  Completer<void>? pending;
  @override
  Future<void> write(AppPreferences value) async {
    writes++;
    await pending?.future;
    await super.write(value);
  }
}

class _Reads extends DetailRepository {
  _Reads() : super(detailWork());
  int reads = 0;
  Completer<BookmarkDetail>? pending;
  @override
  Future<BookmarkDetail> getBookmarkDetail(
    String id, {
    CancellationSignal? cancellation,
  }) {
    reads++;
    return pending?.future ??
        super.getBookmarkDetail(id, cancellation: cancellation);
  }
}

void main() {
  late DetailFixture f;
  late _Memory memory;
  late _Settings settings;
  const id = '100000001';
  final sheet = detailKey('bookmark-editor-sheet');
  final error = detailKey('bookmark-behavior-save-error');
  final cover = find.text('synthetic cover');
  Future<void> mount(
    WidgetTester t, {
    bool behavior = false,
    DetailRepository? repository,
  }) async {
    memory = _Memory();
    settings = _Settings();
    f = DetailFixture(
      bookmarkPreferences: () => memory,
      appPreferences: () => settings,
    );
    if (repository != null) f.activeRepository = repository;
    t.view.devicePixelRatio = 1;
    t.view.physicalSize = const Size(390, 844);
    addTearDown(t.view.reset);
    addTearDown(() async {
      await t.pumpWidget(const SizedBox.shrink());
      await f.close(t);
    });
    await f.mount(t, route: behavior ? '/settings/bookmark-behavior' : null);
  }

  Future<void> open(WidgetTester t, {bool editing = false}) async {
    unawaited(
      showBookmarkEditor(
        t.element(detailKey('detail-main-image')),
        artwork: f.work.artwork,
        editing: editing,
        initialVisibility: BookmarkVisibility.public,
      ),
    );
    await settleViewer(t);
  }

  NavigatorState push(WidgetTester t, Finder source) {
    final n = Navigator.of(t.element(source), rootNavigator: true);
    unawaited(
      n.push(
        MaterialPageRoute<void>(
          builder: (_) => const Scaffold(body: Text('synthetic cover')),
        ),
      ),
    );
    return n;
  }

  Future<void> background(WidgetTester t) async {
    for (final state in [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]) {
      t.binding.handleAppLifecycleStateChanged(state);
    }
    await t.pump();
  }

  VoidCallback save(WidgetTester t) =>
      t.widget<FilledButton>(detailKey('bookmark-save')).onPressed!;
  VoidCallback range(WidgetTester t, String value) =>
      t.widget<InkWell>(detailKey('bookmark-behavior-$value')).onTap!;
  VoidCallback retry(WidgetTester t) => t.widget<AppNotice>(error).onAction!;

  for (final fail in [false, true]) {
    testWidgets(
      'I3 delayed preference (failure=$fail) leaves the covering page alone',
      (t) async {
        await mount(t);
        await open(t);
        memory.fail = fail;
        final wait = memory.pending = Completer<void>();
        final press = save(t);
        press();
        press();
        await t.pump();
        expect(memory.writes, [BookmarkVisibility.public]);
        final nav = push(t, sheet);
        wait.complete();
        await settleViewer(t);
        expect(cover, findsOneWidget);
        expect(find.text('收藏已保存，默认公开范围保存失败'), findsNothing);
        nav.pop();
        await settleViewer(t);
        expect(sheet, findsNothing);
        expect(f.repository.writes, 1);
      },
    );
  }
  testWidgets(
    'I3 covered write commits without stale preferences or feedback',
    (t) async {
      await mount(t);
      await open(t);
      final wait = f.repository.pendingWrite = Completer<void>();
      final press = save(t);
      press();
      final nav = push(t, sheet);
      wait.complete();
      await settleViewer(t);
      expect(cover, findsOneWidget);
      expect(
        f.container.read(bookmarkProvider(id)).confirmedBookmarked,
        isTrue,
      );
      expect(f.container.read(bookmarkFeedbackProvider), 0);
      expect(memory.writes, isEmpty);
      nav.pop();
      await settleViewer(t);
      press();
      expect(f.repository.writes, 1);
      expect(sheet, findsNothing);
    },
  );
  testWidgets('I3 old save and cancel cannot act on the next editor', (
    t,
  ) async {
    await mount(t);
    await open(t);
    final press = save(t),
        cancel = t.widget<TextButton>(detailKey('bookmark-cancel')).onPressed!;
    await background(t);
    await settleViewer(t);
    expect(sheet, findsNothing);
    await open(t);
    press();
    cancel();
    await settleViewer(t);
    expect(f.repository.writes, 0);
    expect(sheet, findsOneWidget);
    await detailTap(t, 'bookmark-save');
    expect(memory.writes, [BookmarkVisibility.public]);
    expect(f.container.read(bookmarkFeedbackProvider), 1);
  });
  testWidgets(
    'I3 background during a write invalidates the original addition notice',
    (t) async {
      await mount(t);
      await open(t);
      final wait = f.repository.pendingWrite = Completer<void>();
      save(t)();
      await background(t);
      wait.complete();
      await settleViewer(t);
      expect(f.container.read(bookmarkFeedbackProvider), 0);
      expect(sheet, findsNothing);
      expect(memory.writes, isEmpty);
    },
  );
  testWidgets(
    'I3 replacement of preference storage invalidates a pending close',
    (t) async {
      await mount(t);
      await open(t);
      final wait = memory.pending = Completer<void>();
      save(t)();
      await t.pump();
      expect(memory.writes, hasLength(1));
      memory = _Memory();
      f.container.invalidate(bookmarkPreferencesRepositoryProvider);
      await settleViewer(t);
      expect(sheet, findsNothing);
      await open(t);
      wait.complete();
      await settleViewer(t);
      expect(sheet, findsOneWidget);
      expect(memory.writes, isEmpty);
    },
  );
  testWidgets(
    'I3 read-only reconciliation cannot close a cover or save defaults',
    (t) async {
      final repo = _Reads()
        ..commitThenTimeout = true
        ..failReadBookmark = true;
      await mount(t, repository: repo);
      await open(t);
      final old = save(t);
      old();
      await settleViewer(t);
      expect(f.container.read(bookmarkProvider(id)).needsConfirmation, isTrue);
      final wait = repo.pending = Completer<BookmarkDetail>();
      old();
      final confirm = save(t);
      confirm();
      confirm();
      expect(repo.reads, 2);
      push(t, sheet);
      wait.complete(
        BookmarkDetail(
          isBookmarked: true,
          visibility: BookmarkVisibility.public,
        ),
      );
      await settleViewer(t);
      expect(cover, findsOneWidget);
      expect(repo.writes, 1);
      expect(memory.writes, isEmpty);
      expect(f.container.read(bookmarkFeedbackProvider), 0);
    },
  );
  testWidgets(
    'I3 retry and entry callbacks expire when their routes are covered',
    (t) async {
      final repo = _Reads()..failReadBookmark = true;
      await mount(t, repository: repo);
      final origin = t.element(detailKey('detail-main-image'));
      await open(t, editing: true);
      final reload = t
          .widget<TextButton>(find.widgetWithText(TextButton, '重试读取'))
          .onPressed!;
      push(t, find.text('重试读取'));
      reload();
      unawaited(
        showBookmarkEditor(origin, artwork: f.work.artwork, editing: true),
      );
      await settleViewer(t);
      expect(cover, findsOneWidget);
      expect(repo.reads, 1);
    },
  );
  testWidgets(
    'I3 changed bookmark operation keeps its latest visibility and tags',
    (t) async {
      await mount(t);
      await open(t);
      final wait = f.repository.pendingWrite = Completer<void>();
      save(t)();
      final next = f.container
          .read(bookmarkControllerProvider.notifier)
          .setBookmarked(
            id,
            true,
            visibility: BookmarkVisibility.private,
            tags: ['new'],
          );
      wait.complete();
      await next;
      await settleViewer(t);
      expect(sheet, findsOneWidget);
      expect(memory.writes, isEmpty);
      expect(
        f.container.read(bookmarkProvider(id)).visibility,
        BookmarkVisibility.private,
      );
      expect(save(t), isNotNull);
    },
  );
  for (final useCover in [true, false]) {
    testWidgets(
      'I6 late failure after interruption (cover=$useCover) cannot leak retry',
      (t) async {
        await mount(t, behavior: true);
        settings.fails = true;
        final wait = settings.pending = Completer<void>();
        final press = range(t, 'private');
        press();
        press();
        await t.pump();
        if (useCover) {
          final nav = push(t, detailKey('bookmark-behavior-intro'));
          await t.pumpAndSettle();
          nav.pop();
          await t.pumpAndSettle();
        } else {
          await background(t);
        }
        wait.complete();
        await settleViewer(t);
        expect(error, findsNothing);
        expect(settings.writes, 1);
        settings.fails = false;
        press();
        expect(settings.writes, 1);
        await detailTap(t, 'bookmark-behavior-private');
        expect(
          settings.value.interaction.bookmarkRange,
          DefaultBookmarkRange.private,
        );
      },
    );
  }
  testWidgets(
    'I6 stale retry never repeats a different failure or a new selection',
    (t) async {
      await mount(t, behavior: true);
      settings.fails = true;
      await detailTap(t, 'bookmark-behavior-private');
      final old = retry(t);
      await detailTap(t, 'bookmark-behavior-lastUsed');
      final latest = retry(t);
      settings.fails = false;
      old();
      expect(settings.writes, 2);
      latest();
      latest();
      await settleViewer(t);
      expect(settings.writes, 3);
      expect(
        settings.value.interaction.bookmarkRange,
        DefaultBookmarkRange.lastUsed,
      );
      old();
      expect(settings.writes, 3);
    },
  );
  testWidgets(
    'I6 covered back and selection do not dismiss or modify the new page',
    (t) async {
      await mount(t, behavior: true);
      final select = range(t, 'private');
      final back = t
          .widget<IconButton>(
            find
                .descendant(
                  of: find.byType(AppBar),
                  matching: find.byType(IconButton),
                )
                .first,
          )
          .onPressed!;
      final nav = push(t, detailKey('bookmark-behavior-intro'));
      select();
      back();
      await settleViewer(t);
      expect(cover, findsOneWidget);
      expect(settings.writes, 0);
      nav.pop();
      await settleViewer(t);
      back();
      await settleViewer(t);
      expect(detailKey('bookmark-behavior-intro'), findsOneWidget);
    },
  );
  testWidgets(
    'I6 repository replacement rejects a captured retry before rebuild',
    (t) async {
      await mount(t, behavior: true);
      settings.fails = true;
      await detailTap(t, 'bookmark-behavior-private');
      final old = retry(t);
      settings = _Settings();
      f.container.invalidate(appPreferencesRepositoryProvider);
      old();
      await settleViewer(t);
      expect(settings.writes, 0);
      expect(error, findsNothing);
    },
  );
  testWidgets(
    'I6 after resuming a failed page a new choice remains available',
    (t) async {
      await mount(t, behavior: true);
      settings.fails = true;
      await detailTap(t, 'bookmark-behavior-private');
      final old = retry(t);
      await background(t);
      await settleViewer(t);
      settings.fails = false;
      old();
      expect(error, findsNothing);
      expect(settings.writes, 1);
      await detailTap(t, 'bookmark-behavior-lastUsed');
      expect(settings.writes, 2);
    },
  );
}

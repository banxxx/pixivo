import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pixivo/features/artworks/application/artwork_account_scope.dart';
import 'package:pixivo/features/artworks/domain/bookmark_visibility.dart';
import 'package:pixivo/features/settings/application/bookmark_preferences.dart';
import 'package:pixivo/features/settings/data/shared_preferences_bookmark_preferences_repository.dart';
import 'package:pixivo/features/settings/domain/bookmark_preferences_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  ProviderContainer create([
    BookmarkPreferencesRepository? repository,
    String scope = 'synthetic-one',
  ]) {
    final container = ProviderContainer(
      overrides: [
        bookmarkPreferencesRepositoryProvider.overrideWithValue(repository),
        artworkAccountScopeProvider.overrideWithValue(
          ArtworkAccountScope(accountScope: scope, accountEpoch: 1),
        ),
      ],
    );
    addTearDown(container.dispose);
    container.read(bookmarkPreferencesProvider);
    return container;
  }

  test(
    'first use has no implicit visibility and memory choice stays in scope',
    () async {
      final container = create();
      expect(container.read(bookmarkPreferencesProvider).visibility, isNull);
      await container
          .read(bookmarkPreferencesProvider.notifier)
          .setVisibility(BookmarkVisibility.private);
      expect(
        container.read(bookmarkPreferencesProvider).visibility,
        BookmarkVisibility.private,
      );
      container.updateOverrides([
        bookmarkPreferencesRepositoryProvider.overrideWithValue(null),
        artworkAccountScopeProvider.overrideWithValue(
          const ArtworkAccountScope(
            accountScope: 'synthetic-two',
            accountEpoch: 2,
          ),
        ),
      ]);
      expect(container.read(bookmarkPreferencesProvider).visibility, isNull);
    },
  );

  test('a new choice takes priority over a late preference read', () async {
    final repository = _Repository();
    final container = create(repository);
    await _settle(container);
    final pending = container
        .read(bookmarkPreferencesProvider.notifier)
        .setVisibility(BookmarkVisibility.private);
    expect(repository.writes, isEmpty);
    repository.reads.single.complete(BookmarkVisibility.public);
    await _settle(container);
    expect(
      container.read(bookmarkPreferencesProvider).visibility,
      BookmarkVisibility.private,
    );
    expect(repository.writes.single.scope, 'synthetic-one');
    repository.writes.single.completion.complete();
    await pending;
    expect(container.read(bookmarkPreferencesProvider).isSaving, isFalse);
  });

  test(
    'pending selections serialize and ignore an older write failure',
    () async {
      final repository = _Repository();
      final container = create(repository);
      await _settle(container);
      repository.reads.single.complete(BookmarkVisibility.public);
      await _settle(container);
      final notifier = container.read(bookmarkPreferencesProvider.notifier);
      final first = notifier.setVisibility(BookmarkVisibility.private);
      final second = notifier.setVisibility(BookmarkVisibility.public);
      repository.writes.first.completion.completeError(
        StateError('synthetic failure'),
      );
      await _settle(container);
      expect(repository.writes, hasLength(2));
      expect(container.read(bookmarkPreferencesProvider).failure, isNull);
      repository.writes.last.completion.complete();
      await Future.wait([first, second]);
      expect(
        container.read(bookmarkPreferencesProvider).visibility,
        BookmarkVisibility.public,
      );
    },
  );

  test(
    'failed preference save restores prior value and permits retry',
    () async {
      final repository = _Repository();
      final container = create(repository);
      await _settle(container);
      repository.reads.single.complete(null);
      await _settle(container);
      final pending = container
          .read(bookmarkPreferencesProvider.notifier)
          .setVisibility(BookmarkVisibility.private);
      repository.writes.single.completion.completeError(
        StateError('synthetic failure'),
      );
      await pending;
      expect(container.read(bookmarkPreferencesProvider).visibility, isNull);
      expect(
        container.read(bookmarkPreferencesProvider).failure,
        BookmarkPreferencesFailure.save,
      );
      final retry = container
          .read(bookmarkPreferencesProvider.notifier)
          .setVisibility(BookmarkVisibility.private);
      repository.writes.last.completion.complete();
      await retry;
      expect(container.read(bookmarkPreferencesProvider).failure, isNull);
    },
  );

  test(
    'account switch releases pending writes and ignores old completion',
    () async {
      final repository = _Repository();
      final container = create(repository);
      await _settle(container);
      repository.reads.single.complete(null);
      await _settle(container);
      final pending = container
          .read(bookmarkPreferencesProvider.notifier)
          .setVisibility(BookmarkVisibility.private);
      container.updateOverrides([
        bookmarkPreferencesRepositoryProvider.overrideWithValue(repository),
        artworkAccountScopeProvider.overrideWithValue(
          const ArtworkAccountScope(
            accountScope: 'synthetic-two',
            accountEpoch: 2,
          ),
        ),
      ]);
      container.read(bookmarkPreferencesProvider);
      await _settle(container);
      await pending;
      repository.reads.last.complete(BookmarkVisibility.public);
      repository.writes.single.completion.complete();
      await _settle(container);
      expect(
        container.read(bookmarkPreferencesProvider).visibility,
        BookmarkVisibility.public,
      );
      expect(repository.writes.single.scope, 'synthetic-one');
    },
  );

  test('restore failure allows explicit local selection to be saved', () async {
    final repository = _Repository();
    final container = create(repository);
    await _settle(container);
    repository.reads.single.completeError(StateError('synthetic read failure'));
    await _settle(container);
    expect(
      container.read(bookmarkPreferencesProvider).failure,
      BookmarkPreferencesFailure.restore,
    );
    final pending = container
        .read(bookmarkPreferencesProvider.notifier)
        .setVisibility(BookmarkVisibility.public);
    repository.writes.single.completion.complete();
    await pending;
    expect(
      container.read(bookmarkPreferencesProvider).visibility,
      BookmarkVisibility.public,
    );
  });

  test('persistent adapter reads and writes only scoped declared keys', () async {
    final preferences = _SyntheticPreferences();
    final repository = SharedPreferencesBookmarkPreferencesRepository(
      preferences: preferences,
    );
    await repository.writeVisibility(
      'synthetic-one',
      BookmarkVisibility.private,
    );
    await repository.writeVisibility(
      'synthetic-two',
      BookmarkVisibility.public,
    );
    expect(
      await repository.readVisibility('synthetic-one'),
      BookmarkVisibility.private,
    );
    expect(
      await repository.readVisibility('synthetic-two'),
      BookmarkVisibility.public,
    );
    expect(preferences.values.keys, [
      SharedPreferencesBookmarkPreferencesRepository.visibilityKey(
        'synthetic-one',
      ),
      SharedPreferencesBookmarkPreferencesRepository.visibilityKey(
        'synthetic-two',
      ),
    ]);
    final recreated = SharedPreferencesBookmarkPreferencesRepository(
      preferences: preferences,
    );
    expect(
      await recreated.readVisibility('synthetic-one'),
      BookmarkVisibility.private,
    );
    for (final value in [null, 1, 'unknown']) {
      preferences
              .values[SharedPreferencesBookmarkPreferencesRepository.visibilityKey(
            'synthetic-one',
          )] =
          value;
      expect(await repository.readVisibility('synthetic-one'), isNull);
    }
  });
}

Future<void> _settle(ProviderContainer container) async {
  await container.pump();
  await Future<void>.delayed(Duration.zero);
  await container.pump();
}

final class _Repository implements BookmarkPreferencesRepository {
  final reads = <Completer<BookmarkVisibility?>>[];
  final writes = <_Write>[];
  @override
  Future<BookmarkVisibility?> readVisibility(String accountScope) {
    final read = Completer<BookmarkVisibility?>();
    reads.add(read);
    return read.future;
  }

  @override
  Future<void> writeVisibility(
    String accountScope,
    BookmarkVisibility visibility,
  ) {
    final write = _Write(accountScope, visibility);
    writes.add(write);
    return write.completion.future;
  }
}

final class _Write {
  _Write(this.scope, this.visibility);
  final String scope;
  final BookmarkVisibility visibility;
  final completion = Completer<void>();
}

final class _SyntheticPreferences implements SharedPreferencesAsync {
  final values = <String, Object?>{};
  @override
  Future<String?> getString(String key) async => values[key] as String?;
  @override
  Future<void> setString(String key, String value) async {
    values[key] = value;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnsupportedError('Unexpected synthetic preference operation.');
}

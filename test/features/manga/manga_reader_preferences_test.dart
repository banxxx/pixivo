import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:pixivo/core/storage/local_data_store.dart';
import 'package:pixivo/core/storage/local_storage_service.dart';
import 'package:pixivo/core/storage/memory_local_data_store.dart';
import 'package:pixivo/features/manga/data/stored_manga_reading_repository.dart';
import 'package:pixivo/features/manga/domain/manga_reading.dart';

void main() {
  late LocalStorageService storage;
  late StoredMangaReadingRepository repository;
  late LocalStorageSession session;
  setUp(() {
    storage = LocalStorageService(MemoryLocalDataStore());
    session = storage.openSession('synthetic');
    repository = StoredMangaReadingRepository(session);
  });
  tearDown(() async {
    await storage.close();
  });
  Future<void> write(Map<String, Object?> values) => session.writeReadingState(
    StoredReadingState(
      key: 'preferences',
      payload: jsonEncode(values),
      updatedAt: DateTime.utc(2026),
    ),
  );
  test('S3 legacy v1 preferences receive safe optional defaults', () async {
    await write({'version': 1, 'mode': 'leftToRight', 'doublePage': true});
    final p = (await repository.read()).preferences;
    expect(p.mode, MangaReadingMode.leftToRight);
    expect(p.doublePage, true);
    expect(p.imageFit, MangaImageFit.screen);
    expect(p.showPageNumber, false);
    expect(p.rememberPosition, true);
  });
  test(
    'S3 extended preferences roundtrip and copy retain independent fields',
    () async {
      const p = MangaReadingPreferences(
        imageFit: MangaImageFit.width,
        showPageNumber: true,
        rememberPosition: false,
      );
      await repository.savePreferences(
        p.copyWith(mode: MangaReadingMode.continuous),
      );
      final actual = (await repository.read()).preferences;
      expect(actual.mode, MangaReadingMode.continuous);
      expect(actual.imageFit, MangaImageFit.width);
      expect(actual.showPageNumber, true);
      expect(actual.rememberPosition, false);
    },
  );
  for (final entry in {
    'imageFit': 'future-fit',
    'showPageNumber': 'yes',
    'rememberPosition': null,
  }.entries) {
    test(
      'S3 malformed ${entry.key} is rejected without rewriting data',
      () async {
        final raw = {
          'version': 1,
          'mode': 'rightToLeft',
          'doublePage': false,
          entry.key: entry.value,
        };
        await write(raw);
        await expectLater(repository.read(), throwsA(isA<Exception>()));
        final rows = await session.readReadingStates();
        expect(jsonDecode(rows.single.payload), raw);
      },
    );
  }
}

import 'dart:convert';

import '../../../core/errors/app_failure.dart';
import '../../../core/storage/local_data_store.dart';
import '../../../core/storage/local_storage_service.dart';
import '../../artworks/data/artwork_snapshot_codec.dart';
import '../domain/manga_reading.dart';

final class StoredMangaReadingRepository implements MangaReadingRepository {
  StoredMangaReadingRepository(this.storage, {ArtworkSnapshotCodec? codec})
    : codec = codec ?? ArtworkSnapshotCodec();
  final LocalStorageSession storage;
  final ArtworkSnapshotCodec codec;

  @override
  Future<MangaReadingLibrary> read() async {
    final rows = await storage.readReadingStates();
    try {
      var preferences = const MangaReadingPreferences();
      final entries = <MangaReadingProgress>[];
      for (final row in rows) {
        if (row.key.startsWith('novel:') || row.key == 'novel-preferences') {
          continue;
        }
        final raw = jsonDecode(row.payload);
        if (raw is! Map<String, dynamic> || raw['version'] != 1) {
          throw const FormatException();
        }
        if (row.key == 'preferences') {
          final mode = MangaReadingMode.values
              .where((mode) => mode.name == raw['mode'])
              .firstOrNull;
          if (mode == null || raw['doublePage'] is! bool) {
            throw const FormatException();
          }
          final fit = raw['imageFit'] == null
              ? MangaImageFit.screen
              : MangaImageFit.values
                    .where((fit) => fit.name == raw['imageFit'])
                    .firstOrNull;
          if (fit == null ||
              (raw.containsKey('showPageNumber') &&
                  raw['showPageNumber'] is! bool) ||
              (raw.containsKey('rememberPosition') &&
                  raw['rememberPosition'] is! bool)) {
            throw const FormatException();
          }
          preferences = MangaReadingPreferences(
            mode: mode,
            doublePage: raw['doublePage'] as bool,
            imageFit: fit,
            showPageNumber: raw['showPageNumber'] as bool? ?? false,
            rememberPosition: raw['rememberPosition'] as bool? ?? true,
          );
        } else {
          final artwork = codec.decodeArtwork(raw['artwork'] as String);
          if (row.key != 'artwork:${artwork.id}' || raw['completed'] is! bool) {
            throw const FormatException();
          }
          entries.add(
            MangaReadingProgress(
              artwork: artwork,
              pageIndex: raw['pageIndex'] as int,
              pageCount: raw['pageCount'] as int?,
              completed: raw['completed'] as bool,
              updatedAt: row.updatedAt,
            ),
          );
        }
      }
      entries.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
      return MangaReadingLibrary(preferences: preferences, entries: entries);
    } catch (_) {
      // Unknown or damaged state is never silently replaced by an empty library.
      throw const AppFailure(AppFailureKind.invalidData);
    }
  }

  @override
  Future<void> savePreferences(MangaReadingPreferences value) =>
      storage.writeReadingState(
        StoredReadingState(
          key: 'preferences',
          payload: jsonEncode({
            'version': 1,
            'mode': value.mode.name,
            'doublePage': value.doublePage,
            'imageFit': value.imageFit.name,
            'showPageNumber': value.showPageNumber,
            'rememberPosition': value.rememberPosition,
          }),
          updatedAt: DateTime.now().toUtc(),
        ),
      );

  @override
  Future<void> saveProgress(MangaReadingProgress value) =>
      storage.writeReadingState(
        StoredReadingState(
          key: 'artwork:${value.artwork.id}',
          payload: jsonEncode({
            'version': 1,
            'artwork': codec.encodeArtwork(value.artwork),
            'pageIndex': value.pageIndex,
            'pageCount': value.pageCount,
            'completed': value.completed,
          }),
          updatedAt: value.updatedAt.toUtc(),
        ),
      );

  @override
  Future<void> removeProgress(String artworkId) =>
      storage.removeReadingState('artwork:$artworkId');
}

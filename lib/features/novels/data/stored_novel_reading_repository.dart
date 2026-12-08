import 'dart:convert';

import '../../../core/errors/app_failure.dart';
import '../../../core/storage/local_data_store.dart';
import '../../../core/storage/local_storage_service.dart';
import '../domain/novel.dart';
import '../domain/novel_reading.dart';

final class StoredNovelReadingRepository implements NovelReadingRepository {
  StoredNovelReadingRepository(this.storage);
  final LocalStorageSession storage;
  @override
  Future<NovelLibrary> read() async {
    final rows = await storage.readReadingStates();
    try {
      var preferences = const NovelReadingPreferences();
      final entries = <NovelProgress>[];
      for (final row in rows.where(
        (row) => row.key.startsWith('novel:') || row.key == 'novel-preferences',
      )) {
        final raw = jsonDecode(row.payload);
        if (raw is! Map<String, dynamic> || raw['version'] != 1) {
          throw const FormatException();
        }
        if (row.key == 'novel-preferences') {
          final font = (raw['fontSize'] as num).toDouble();
          final theme = NovelTheme.values.firstWhere(
            (theme) => theme.name == raw['theme'],
          );
          final lineHeight = (raw['lineHeight'] as num?)?.toDouble() ?? 1.9;
          if (!font.isFinite ||
              font < 14 ||
              font > 32 ||
              !lineHeight.isFinite ||
              lineHeight < 1.6 ||
              lineHeight > 2.2) {
            throw const FormatException();
          }
          preferences = NovelReadingPreferences(
            fontSize: font,
            theme: theme,
            lineHeight: lineHeight,
          );
        } else {
          final id = raw['id'] as String;
          final offset = raw['offset'] as int;
          final fingerprint = raw['fingerprint'] as String;
          if (row.key != 'novel:$id' ||
              offset < 0 ||
              offset > 1000000 ||
              !RegExp(r'^[a-f0-9]{64}$').hasMatch(fingerprint)) {
            throw const FormatException();
          }
          entries.add(
            NovelProgress(
              novel: Novel(
                id: id,
                title: raw['title'] as String,
                seriesId: raw['seriesId'] as String?,
              ),
              offset: offset,
              fingerprint: fingerprint,
              updatedAt: row.updatedAt,
              completed: raw['completed'] as bool,
            ),
          );
        }
      }
      entries.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
      return NovelLibrary(preferences: preferences, entries: entries);
    } catch (_) {
      throw const AppFailure(AppFailureKind.invalidData);
    }
  }

  @override
  Future<void> savePreferences(NovelReadingPreferences value) {
    if (!value.fontSize.isFinite ||
        value.fontSize < 14 ||
        value.fontSize > 32 ||
        !value.lineHeight.isFinite ||
        value.lineHeight < 1.6 ||
        value.lineHeight > 2.2) {
      throw const AppFailure(AppFailureKind.invalidData);
    }
    return storage.writeReadingState(
      StoredReadingState(
        key: 'novel-preferences',
        payload: jsonEncode({
          'version': 1,
          'fontSize': value.fontSize,
          'theme': value.theme.name,
          'lineHeight': value.lineHeight,
        }),
        updatedAt: DateTime.now().toUtc(),
      ),
    );
  }

  @override
  Future<void> saveProgress(NovelProgress value) {
    if (value.offset < 0 ||
        value.offset > 1000000 ||
        !RegExp(r'^[a-f0-9]{64}$').hasMatch(value.fingerprint)) {
      throw const AppFailure(AppFailureKind.invalidData);
    }
    return storage.writeReadingState(
      StoredReadingState(
        key: 'novel:${value.novel.id}',
        payload: jsonEncode({
          'version': 1,
          'id': value.novel.id,
          'title': value.novel.title,
          'seriesId': value.novel.seriesId,
          'offset': value.offset,
          'fingerprint': value.fingerprint,
          'completed': value.completed,
        }),
        updatedAt: value.updatedAt,
      ),
    );
  }

  @override
  Future<void> removeProgress(String id) =>
      storage.removeReadingState('novel:$id');
}

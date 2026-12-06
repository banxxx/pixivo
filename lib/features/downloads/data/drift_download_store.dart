import 'package:drift/drift.dart';

import '../../../core/storage/app_database.dart' hide DownloadPreferences;
import '../domain/download_models.dart';
import 'download_codec.dart';

final class DriftDownloadStore implements DownloadStore {
  DriftDownloadStore(this.database, {DownloadCodec? codec})
    : _codec = codec ?? DownloadCodec();

  final AppDatabase database;
  final DownloadCodec _codec;

  Future<T> _run<T>(Future<T> Function() action) async {
    try {
      return await action();
    } on DownloadFailure {
      rethrow;
    } catch (_) {
      throw const DownloadFailure(DownloadFailureKind.storage);
    }
  }

  @override
  Future<List<DownloadJob>> readJobs(String scope) => _run(() async {
    _codec.validateScope(scope);
    final rows =
        await (database.select(database.downloadJobs)
              ..where((row) => row.accountScope.equals(scope))
              ..orderBy([
                (row) => OrderingTerm.desc(row.updatedAt),
                (row) => OrderingTerm.asc(row.jobId),
              ]))
            .get();
    final jobs = <DownloadJob>[];
    for (final row in rows) {
      final job = _codec.decode(row.payload);
      if (job.id != row.jobId ||
          job.updatedAt.microsecondsSinceEpoch != row.updatedAt) {
        throw const DownloadFailure(DownloadFailureKind.invalidFile);
      }
      _codec.validateJobScope(scope, job);
      jobs.add(job);
    }
    return List.unmodifiable(jobs);
  });

  @override
  Future<void> saveJob(String scope, DownloadJob job) => _run(() async {
    _codec.validateJobScope(scope, job);
    final payload = _codec.encode(job);
    await database.transaction(() async {
      final previous =
          await (database.select(database.downloadJobs)..where(
                (row) =>
                    row.accountScope.equals(scope) & row.jobId.equals(job.id),
              ))
              .getSingleOrNull();
      final timestamp = job.updatedAt.microsecondsSinceEpoch;
      if (previous != null && previous.updatedAt > timestamp) return;
      if (previous != null) _codec.decode(previous.payload);
      await database
          .into(database.downloadJobs)
          .insertOnConflictUpdate(
            DownloadJobsCompanion.insert(
              accountScope: scope,
              jobId: job.id,
              payload: payload,
              updatedAt: timestamp,
            ),
          );
    });
  });

  @override
  Future<void> deleteJob(String scope, String jobId) => _run(() async {
    _codec.validateScope(scope);
    await (database.delete(database.downloadJobs)..where(
          (row) => row.accountScope.equals(scope) & row.jobId.equals(jobId),
        ))
        .go();
  });

  @override
  Future<DownloadPreferences> readPreferences(String scope) => _run(() async {
    _codec.validateScope(scope);
    final row = await (database.select(
      database.downloadPreferences,
    )..where((row) => row.accountScope.equals(scope))).getSingleOrNull();
    if (row == null) return const DownloadPreferences();
    if (row.maxConcurrent < 1 || row.maxConcurrent > 4) {
      throw const DownloadFailure(DownloadFailureKind.invalidFile);
    }
    return DownloadPreferences(
      wifiOnly: row.wifiOnly,
      maxConcurrent: row.maxConcurrent,
      quality: _codec.decodeQuality(row.quality),
    );
  });

  @override
  Future<void> writePreferences(
    String scope,
    DownloadPreferences preferences,
  ) => _run(() async {
    _codec.validateScope(scope);
    _codec.validatePreferences(preferences);
    await database
        .into(database.downloadPreferences)
        .insertOnConflictUpdate(
          DownloadPreferencesCompanion.insert(
            accountScope: scope,
            wifiOnly: Value(preferences.wifiOnly),
            maxConcurrent: Value(preferences.maxConcurrent),
            quality: Value(preferences.quality.name),
          ),
        );
  });
}

import 'package:drift/drift.dart';

part 'app_database.g.dart';

@DataClassName('LocalPreferencesRow')
class LocalPreferences extends Table {
  TextColumn get accountScope => text()();
  BoolColumn get browsingEnabled =>
      boolean().withDefault(const Constant(true))();
  BoolColumn get searchEnabled => boolean().withDefault(const Constant(true))();

  @override
  Set<Column> get primaryKey => {accountScope};
}

@DataClassName('BrowsingVisitRow')
class BrowsingVisits extends Table {
  TextColumn get accountScope => text()();
  TextColumn get artworkId => text()();
  TextColumn get payload => text()();
  IntColumn get visitedAt => integer()();

  @override
  Set<Column> get primaryKey => {accountScope, artworkId};
}

@DataClassName('SearchEntryRow')
class SearchEntries extends Table {
  TextColumn get accountScope => text()();
  TextColumn get word => text()();
  TextColumn get kind => text()();
  IntColumn get searchedAt => integer()();

  @override
  Set<Column> get primaryKey => {accountScope, word, kind};
}

@DataClassName('MetadataSnapshotRow')
class MetadataSnapshots extends Table {
  TextColumn get accountScope => text()();
  TextColumn get snapshotKey => text()();
  TextColumn get kind => text()();
  TextColumn get payload => text()();
  IntColumn get savedAt => integer()();

  @override
  Set<Column> get primaryKey => {accountScope, snapshotKey};
}

@DataClassName('DownloadJobRow')
class DownloadJobs extends Table {
  TextColumn get accountScope => text()();
  TextColumn get jobId => text()();
  TextColumn get payload => text()();
  IntColumn get updatedAt => integer()();

  @override
  Set<Column> get primaryKey => {accountScope, jobId};
}

@DataClassName('DownloadPreferencesRow')
class DownloadPreferences extends Table {
  TextColumn get accountScope => text()();
  BoolColumn get wifiOnly => boolean().withDefault(const Constant(false))();
  IntColumn get maxConcurrent => integer().withDefault(const Constant(2))();
  TextColumn get quality => text().withDefault(const Constant('original'))();

  @override
  Set<Column> get primaryKey => {accountScope};
}

@DataClassName('ContentControlsRow')
class ContentControls extends Table {
  TextColumn get accountScope => text()();
  TextColumn get payload => text()();

  @override
  Set<Column> get primaryKey => {accountScope};
}

@DriftDatabase(
  tables: [
    LocalPreferences,
    BrowsingVisits,
    SearchEntries,
    MetadataSnapshots,
    DownloadJobs,
    DownloadPreferences,
    ContentControls,
    ReadingStates,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase(super.executor);

  @override
  int get schemaVersion => 5;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (migrator) async {
      await transaction(() async {
        await migrator.createAll();
        await _createIndexes();
      });
    },
    onUpgrade: (migrator, from, to) async {
      await transaction(() async {
        if (from < 2) {
          await migrator.createTable(metadataSnapshots);
        }
        if (from < 3) {
          await migrator.createTable(downloadJobs);
          await migrator.createTable(downloadPreferences);
        }
        if (from < 4) {
          await migrator.createTable(contentControls);
        }
        if (from < 5) {
          await migrator.createTable(readingStates);
        }
        await _createIndexes();
      });
    },
  );

  Future<void> _createIndexes() async {
    await customStatement(
      'CREATE INDEX IF NOT EXISTS browsing_visits_recent '
      'ON browsing_visits (account_scope, visited_at DESC, artwork_id)',
    );
    await customStatement(
      'CREATE INDEX IF NOT EXISTS search_entries_recent '
      'ON search_entries (account_scope, searched_at DESC, word, kind)',
    );
    await customStatement(
      'CREATE INDEX IF NOT EXISTS metadata_snapshots_recent '
      'ON metadata_snapshots (account_scope, kind, saved_at DESC, snapshot_key)',
    );
    await customStatement(
      'CREATE INDEX IF NOT EXISTS download_jobs_recent '
      'ON download_jobs (account_scope, updated_at DESC, job_id)',
    );
  }
}

@DataClassName('ReadingStateRow')
class ReadingStates extends Table {
  TextColumn get accountScope => text()();
  TextColumn get entryKey => text()();
  TextColumn get payload => text()();
  IntColumn get updatedAt => integer()();
  @override
  Set<Column> get primaryKey => {accountScope, entryKey};
}

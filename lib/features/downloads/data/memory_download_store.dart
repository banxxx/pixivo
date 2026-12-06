import '../domain/download_models.dart';
import 'download_codec.dart';

final class MemoryDownloadStore implements DownloadStore {
  MemoryDownloadStore({DownloadCodec? codec})
    : _codec = codec ?? DownloadCodec();

  final DownloadCodec _codec;
  final _jobs = <String, Map<String, String>>{};
  final _preferences = <String, DownloadPreferences>{};

  @override
  Future<List<DownloadJob>> readJobs(String scope) async {
    _codec.validateScope(scope);
    final jobs = [
      for (final value in _jobs[scope]?.values ?? const <String>[])
        _codec.decode(value),
    ];
    jobs.sort((left, right) {
      final order = right.updatedAt.compareTo(left.updatedAt);
      return order == 0 ? left.id.compareTo(right.id) : order;
    });
    return List.unmodifiable(jobs);
  }

  @override
  Future<void> saveJob(String scope, DownloadJob job) async {
    _codec.validateJobScope(scope, job);
    final payload = _codec.encode(job);
    final jobs = _jobs.putIfAbsent(scope, () => {});
    final previous = jobs[job.id];
    if (previous != null &&
        _codec.decode(previous).updatedAt.isAfter(job.updatedAt)) {
      return;
    }
    jobs[job.id] = payload;
  }

  @override
  Future<void> deleteJob(String scope, String jobId) async {
    _codec.validateScope(scope);
    _jobs[scope]?.remove(jobId);
  }

  @override
  Future<DownloadPreferences> readPreferences(String scope) async {
    _codec.validateScope(scope);
    return _preferences[scope] ?? const DownloadPreferences();
  }

  @override
  Future<void> writePreferences(
    String scope,
    DownloadPreferences preferences,
  ) async {
    _codec.validateScope(scope);
    _codec.validatePreferences(preferences);
    _preferences[scope] = preferences;
  }
}

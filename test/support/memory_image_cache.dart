import 'package:file/file.dart' as file;
import 'package:file/memory.dart';
import 'package:flutter_cache_manager/flutter_cache_manager.dart';

/// Test metadata held entirely in memory, without a platform database.
class MemoryImageCacheRepository implements CacheInfoRepository {
  final Map<int, CacheObject> _objects = {};
  int _nextId = 1;
  bool isClosed = false;

  List<CacheObject> get objects => List.unmodifiable(_objects.values);

  @override
  Future<bool> exists() async => _objects.isNotEmpty;

  @override
  Future<bool> open() async {
    isClosed = false;
    return true;
  }

  @override
  Future<CacheObject> updateOrInsert(CacheObject object) async {
    final existing = await get(object.key);
    if (existing == null) return insert(object);
    final updated = object.copyWith(id: existing.id);
    await update(updated);
    return _objects[existing.id]!;
  }

  @override
  Future<CacheObject> insert(
    CacheObject object, {
    bool setTouchedToNow = true,
  }) async {
    final stored = _copy(object, _nextId++, setTouchedToNow);
    _objects[stored.id!] = stored;
    return stored;
  }

  @override
  Future<CacheObject?> get(String key) async {
    for (final object in _objects.values) {
      if (object.key == key) return object;
    }
    return null;
  }

  @override
  Future<int> delete(int id) async => _objects.remove(id) == null ? 0 : 1;

  @override
  Future<int> deleteAll(Iterable<int> ids) async {
    var deleted = 0;
    for (final id in ids.toList()) {
      if (_objects.remove(id) != null) deleted++;
    }
    return deleted;
  }

  @override
  Future<int> update(CacheObject object, {bool setTouchedToNow = true}) async {
    final id = object.id;
    if (id == null || !_objects.containsKey(id)) return 0;
    _objects[id] = _copy(object, id, setTouchedToNow);
    return 1;
  }

  @override
  Future<List<CacheObject>> getAllObjects() async => objects;

  @override
  Future<List<CacheObject>> getObjectsOverCapacity(int capacity) async {
    final ordered = _objects.values.toList()
      ..sort(
        (first, second) =>
            (first.touched ?? DateTime.fromMillisecondsSinceEpoch(0)).compareTo(
              second.touched ?? DateTime.fromMillisecondsSinceEpoch(0),
            ),
      );
    final count = ordered.length - capacity;
    return count > 0 ? ordered.take(count).toList() : [];
  }

  @override
  Future<List<CacheObject>> getOldObjects(Duration maxAge) async {
    final cutoff = DateTime.now().subtract(maxAge);
    return _objects.values
        .where(
          (object) => (object.touched ?? DateTime.fromMillisecondsSinceEpoch(0))
              .isBefore(cutoff),
        )
        .toList();
  }

  @override
  Future<bool> close() async {
    isClosed = true;
    return true;
  }

  @override
  Future<void> deleteDataFile() async => _objects.clear();

  CacheObject _copy(CacheObject object, int id, bool touch) => CacheObject(
    object.url,
    key: object.key,
    id: id,
    relativePath: object.relativePath,
    validTill: object.validTill,
    eTag: object.eTag,
    length: object.length,
    touched: touch ? DateTime.now() : object.touched,
  );
}

/// File operations use package:file's in-memory implementation exclusively.
class MemoryImageFileSystem implements FileSystem {
  MemoryImageFileSystem() {
    storage.directory('/cache').createSync(recursive: true);
  }

  final MemoryFileSystem storage = MemoryFileSystem();

  @override
  Future<file.File> createFile(String name) async =>
      storage.file('/cache/$name');
}
